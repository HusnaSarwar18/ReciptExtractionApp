"""
Celery tasks for background receipt processing
"""
import os
import json
from pathlib import Path
from datetime import datetime
from typing import Dict, List, Optional
import traceback

from docling.document_converter import DocumentConverter
from .celery_app import celery_app
from .parsers import parse_structured

# Global converter instance (shared across workers)
DOC_CONVERTER = None

def get_converter():
    """Lazy-load DocumentConverter (thread-safe)"""
    global DOC_CONVERTER
    if DOC_CONVERTER is None:
        DOC_CONVERTER = DocumentConverter()
    return DOC_CONVERTER

def _process_receipt_impl(
    file_path: str,
    filename: str,
    user_id: int,
    user_email: str,
    user_name: Optional[str] = None,
    preferred_currency: Optional[str] = None,
    task_self=None,  # Optional task instance for progress updates
) -> Dict:
    """
    Process a single receipt file in the background
    
    Args:
        file_path: Path to the uploaded file
        filename: Original filename
        user_id: User ID from database
        user_email: User email
        user_name: User display name (optional)
    
    Returns:
        Dict with processing results
    """
    try:
        # Update task state if task_self provided
        if task_self:
            task_self.update_state(
                state="PROCESSING",
                meta={"status": "Processing receipt", "progress": 10}
            )
        
        # Get converter
        converter = get_converter()
        
        # Update progress
        if task_self:
            task_self.update_state(
                state="PROCESSING",
                meta={"status": "Extracting text with OCR", "progress": 30}
            )
        
        # Convert with Docling
        try:
            conv = converter.convert(file_path)
            full_text = conv.document.export_to_markdown()
        except Exception as e:
            error_msg = f"OCR extraction failed: {str(e)}"
            print(f"[OCR] {error_msg}")
            full_text = f"⚠️ {error_msg}"
        
        # Update progress
        if task_self:
            task_self.update_state(
                state="PROCESSING",
                meta={"status": "Parsing structured data", "progress": 60}
            )
        
        # Parse structured fields with user's preferred currency
        meta = parse_structured(full_text, preferred_currency=preferred_currency)
        
        # Convert OCR JSON to string for storage
        ocr_json_str = json.dumps(meta.get("ocr_json", {}), indent=2, ensure_ascii=False)
        
        # Update progress
        if task_self:
            task_self.update_state(
                state="PROCESSING",
                meta={"status": "Saving to database", "progress": 80}
            )
        
        # Import here to avoid circular imports
        from .main import _insert_receipt, ReceiptItem, _init_db, DB_ENGINE
        
        # Ensure database is initialized
        if DB_ENGINE is None:
            try:
                _init_db()
            except Exception as e:
                print(f"[DB] Failed to initialize database: {e}")
                traceback.print_exc()
        
        # Create receipt item with JSON text
        receipt_item = ReceiptItem(
            file=Path(filename).name,
            text=ocr_json_str,  # Store JSON instead of raw text
            date=meta["date"],
            merchant=meta["merchant"],
            total_amount=meta["total_amount"],
            currency=meta["currency"],
            category=meta["category"],
        )
        
        # Save to database (sync - Celery workers use sync DB)
        try:
            receipt_id = _insert_receipt(user_id, receipt_item)
            receipt_item.id = receipt_id
        except Exception as e:
            print(f"[DB] Insert receipt failed: {e}")
            traceback.print_exc()
        
        # Clean up temp file
        try:
            Path(file_path).unlink(missing_ok=True)
        except Exception:
            pass
        
        # Return result
        result = {
            "status": "SUCCESS",
            "receipt": receipt_item.model_dump(),
            "progress": 100,
        }
        
        return result
        
    except Exception as e:
        error_msg = f"Error processing receipt: {str(e)}"
        print(f"[ERROR] {error_msg}")
        traceback.print_exc()
        
        # Clean up temp file
        try:
            Path(file_path).unlink(missing_ok=True)
        except Exception:
            pass
        
        # Return error result
        return {
            "status": "FAILED",
            "error": error_msg,
            "file": filename,
            "progress": 0,
        }

@celery_app.task(bind=True, name="app.celery_tasks.process_receipt")
def process_receipt(
    self,
    file_path: str,
    filename: str,
    user_id: int,
    user_email: str,
    user_name: Optional[str] = None,
    preferred_currency: Optional[str] = None,
) -> Dict:
    """Celery task wrapper for process_receipt_impl"""
    return _process_receipt_impl(
        file_path=file_path,
        filename=filename,
        user_id=user_id,
        user_email=user_email,
        user_name=user_name,
        preferred_currency=preferred_currency,
        task_self=self,
    )

@celery_app.task(bind=True, name="app.celery_tasks.process_receipt_batch")
def process_receipt_batch(
    self,
    file_paths: List[str],
    filenames: List[str],
    user_id: int,
    user_email: str,
    user_name: Optional[str] = None,
    preferred_currency: Optional[str] = None,
) -> Dict:
    """
    Process multiple receipt files in batch
    
    Args:
        file_paths: List of paths to uploaded files
        filenames: List of original filenames
        user_id: User ID from database
        user_email: User email
        user_name: User display name (optional)
    
    Returns:
        Dict with batch processing results
    """
    results = []
    total = len(file_paths)
    
    for idx, (file_path, filename) in enumerate(zip(file_paths, filenames)):
        try:
            # Update progress
            progress = int((idx / total) * 100)
            self.update_state(
                state="PROCESSING",
                meta={
                    "status": f"Processing {idx + 1} of {total}",
                    "progress": progress,
                    "current": idx + 1,
                    "total": total,
                }
            )
            
            # Process single receipt (call the implementation directly)
            result = _process_receipt_impl(
                file_path=file_path,
                filename=filename,
                user_id=user_id,
                user_email=user_email,
                user_name=user_name,
                preferred_currency=preferred_currency,
                task_self=self,  # Pass self for progress updates
            )
            
            results.append(result)
            
        except Exception as e:
            error_msg = f"Error processing {filename}: {str(e)}"
            print(f"[ERROR] {error_msg}")
            results.append({
                "status": "FAILED",
                "error": error_msg,
                "file": filename,
            })
    
    return {
        "status": "COMPLETED",
        "count": len(results),
        "results": results,
        "progress": 100,
    }

