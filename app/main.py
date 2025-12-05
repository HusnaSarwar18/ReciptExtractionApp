import os
import json
from pathlib import Path
from datetime import datetime
from typing import List, Optional
import asyncio

from fastapi import FastAPI, UploadFile, File, HTTPException, Form, Query, BackgroundTasks, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse, JSONResponse
from pydantic import BaseModel

from docling.document_converter import DocumentConverter
import pandas as pd

from .parsers import parse_structured

# Load .env for local development
from dotenv import load_dotenv
# Load env from .env first; if missing, fall back to env.example to ease setup
loaded = load_dotenv(dotenv_path=Path(__file__).resolve().parents[1] / ".env", override=True)
if not loaded:
    load_dotenv(dotenv_path=Path(__file__).resolve().parents[1] / "env.example", override=False)

# ---------- Database (PostgreSQL via SQLAlchemy - Async Support) ----------
from sqlalchemy import (
    Column,
    String,
    Integer,
    Float,
    Date,
    DateTime,
    Text,
    ForeignKey,
    select,
    func,
    and_,
    MetaData,
    Table,
    create_engine,
)
from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession, async_sessionmaker
from sqlalchemy.engine import Engine
from sqlalchemy.exc import SQLAlchemyError

# Rate limiting
from slowapi import Limiter, _rate_limit_exceeded_handler
from slowapi.util import get_remote_address
from slowapi.errors import RateLimitExceeded

# Firebase Admin (optional but recommended to trust identity)
try:
    import firebase_admin
    from firebase_admin import auth as fb_auth, credentials as fb_credentials
except Exception:
    firebase_admin = None
    fb_auth = None
    fb_credentials = None

def get_user_id_for_rate_limit(request: Request) -> str:
    """Get user identifier for rate limiting (prefer user ID over IP)"""
    # Try to get user ID from Firebase token in form data
    try:
        form_data = request.form()
        if hasattr(form_data, 'get'):
            id_token = form_data.get('id_token')
            if id_token and fb_auth:
                try:
                    decoded = fb_auth.verify_id_token(id_token)
                    return f"user:{decoded.get('uid', 'unknown')}"
                except Exception:
                    pass
    except Exception:
        pass
    
    # Fallback to IP address
    return get_remote_address(request)

# ---------- Config ----------
DATA_DIR = Path(os.getenv("DATA_DIR", "data"))
EXPORT_DIR = DATA_DIR / "exports"
DATA_DIR.mkdir(exist_ok=True, parents=True)
EXPORT_DIR.mkdir(exist_ok=True, parents=True)

ALLOWED_EXT = {".jpg", ".jpeg", ".png", ".bmp", ".tif", ".tiff", ".pdf"}

# Max concurrent file processing per request
MAX_CONCURRENT_FILES = int(os.getenv("MAX_CONCURRENT_FILES", "5"))

# Celery queue support
USE_CELERY_QUEUE = os.getenv("USE_CELERY_QUEUE", "false").lower() in ("true", "1", "yes")
CELERY_APP = None
if USE_CELERY_QUEUE:
    try:
        from .celery_app import celery_app
        CELERY_APP = celery_app
        print("[CELERY] Background queue processing enabled", flush=True)
    except Exception as e:
        print(f"[CELERY] Failed to initialize Celery: {e}. Falling back to sync processing.", flush=True)
        USE_CELERY_QUEUE = False

# ---------- App ----------
app = FastAPI(title="Receipt Extraction API", version="2.0.0")

# Rate limiting setup
# Use user-based rate limiting when possible, fallback to IP
limiter = Limiter(key_func=get_user_id_for_rate_limit)
app.state.limiter = limiter
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)

# CORS for Flutter (adjust origins for your domains)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],   # or ["http://localhost:8080", "https://yourapp.com"]
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Single Docling instance (lazy-load, thread-safe)
DOC_CONVERTER = None
DOC_CONVERTER_LOCK = asyncio.Lock()

# Database engines - support both sync and async
DB_ENGINE: Optional[Engine] = None
DB_ENGINE_ASYNC = None
ASYNC_SESSION_MAKER = None
DB_META = MetaData()

# Tables
users_table = Table(
    "users",
    DB_META,
    Column("id", Integer, primary_key=True, autoincrement=True),
    Column("firebase_uid", String(128), unique=True, nullable=True, index=True),
    Column("email", String(255), unique=True, nullable=False, index=True),
    Column("name", String(255), nullable=True),
    Column("preferred_currency", String(16), nullable=True, default="PKR"),
    Column("last_login_at", DateTime(timezone=False), nullable=True),
    Column("created_at", DateTime(timezone=False), nullable=False, default=datetime.utcnow),
    Column("firebase_created_at", DateTime(timezone=False), nullable=True),
)

receipts_table = Table(
    "receipts",
    DB_META,
    Column("id", Integer, primary_key=True, autoincrement=True),
    Column("user_id", Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True),
    Column("uploaded_at", DateTime(timezone=False), nullable=False, default=datetime.utcnow, index=True),
    Column("date", Date, nullable=True, index=True),
    Column("merchant", String(512), nullable=True, index=True),
    Column("total_amount", Float, nullable=True),
    Column("amount_pkr", Float, nullable=True),
    Column("currency", String(16), nullable=True),
    Column("category", String(64), nullable=True),
    Column("raw_text", Text, nullable=True),
)

# --- Currency conversion to PKR ---
DEFAULT_PKR_RATES = {
    "PKR": 1.0,
    "USD": float(os.getenv("RATE_USD_PKR", "278")),
    "EUR": float(os.getenv("RATE_EUR_PKR", "295")),
    "GBP": float(os.getenv("RATE_GBP_PKR", "345")),
    "AED": float(os.getenv("RATE_AED_PKR", "76")),
    "SAR": float(os.getenv("RATE_SAR_PKR", "74")),
    "INR": float(os.getenv("RATE_INR_PKR", "3.3")),
}

def to_pkr(amount: float | None, currency: str | None) -> float | None:
    if amount is None:
        return None
    cur = (currency or "PKR").upper()
    rate = DEFAULT_PKR_RATES.get(cur)
    if not rate or rate <= 0:
        return None
    return float(amount) * rate

def _init_db():
    """Initialize both sync and async database engines with connection pooling"""
    global DB_ENGINE, DB_ENGINE_ASYNC, ASYNC_SESSION_MAKER
    
    # Get database configuration
    db_url = os.getenv("DATABASE_URL")
    if not db_url:
        host = os.getenv("PGHOST", "localhost")
        port = os.getenv("PGPORT", "5432")
        dbname = os.getenv("PGDATABASE", "reciptdetail")
        user = os.getenv("PGUSER", "postgres")
        pwd = os.getenv("PGPASSWORD", "postgres")
        db_url = f"postgresql+psycopg://{user}:{pwd}@{host}:{port}/{dbname}"
        print(f"[DB] Attempting to connect to database at {host}:{port}/{dbname}", flush=True)
    else:
        # Extract connection info from DATABASE_URL for logging
        try:
            from urllib.parse import urlparse
            parsed = urlparse(db_url)
            host = parsed.hostname or os.getenv("PGHOST", "localhost")
            port = parsed.port or int(os.getenv("PGPORT", "5432"))
            dbname = parsed.path.lstrip('/') or os.getenv("PGDATABASE", "reciptdetail")
            print(f"[DB] Attempting to connect to database at {host}:{port}/{dbname} (from DATABASE_URL)", flush=True)
        except Exception:
            print(f"[DB] Attempting to connect to database using DATABASE_URL", flush=True)
    
    # Convert to async URL (postgresql+asyncpg)
    # Handle both postgresql+psycopg:// and postgresql:// formats
    if "postgresql+psycopg://" in db_url:
        async_db_url = db_url.replace("postgresql+psycopg://", "postgresql+asyncpg://")
    elif "postgresql://" in db_url:
        async_db_url = db_url.replace("postgresql://", "postgresql+asyncpg://")
    else:
        async_db_url = db_url
    
    # Sync engine with connection pooling
    # Optimized for high load: more connections per worker
    pool_size = int(os.getenv("DB_POOL_SIZE", "50"))  # Increased from 20 to 50 for high load
    max_overflow = int(os.getenv("DB_MAX_OVERFLOW", "20"))  # Increased from 10 to 20
    pool_recycle = int(os.getenv("DB_POOL_RECYCLE", "3600"))
    
    # Add connection timeout for sync engine (psycopg supports this)
    sync_connect_args = {
        "connect_timeout": 10,  # 10 second connection timeout
    }
    
    DB_ENGINE = create_engine(
        db_url,
        pool_pre_ping=True,
        pool_size=pool_size,
        max_overflow=max_overflow,
        pool_recycle=pool_recycle,
        echo=False,
        connect_args=sync_connect_args,
    )
    
    # Test connection with retry
    import time
    max_retries = 3
    retry_delay = 2
    for attempt in range(max_retries):
        try:
            with DB_ENGINE.connect() as conn:
                conn.execute(select(1))
            print(f"[DB] Database connection test successful!", flush=True)
            break
        except Exception as e:
            if attempt < max_retries - 1:
                print(f"[DB] Connection attempt {attempt + 1} failed: {e}. Retrying in {retry_delay}s...", flush=True)
                time.sleep(retry_delay)
            else:
                print(f"[DB] All connection attempts failed. Last error: {e}", flush=True)
                raise
    
    # Async engine with connection pooling
    # Note: asyncpg uses different connection parameters - don't use connect_timeout here
    DB_ENGINE_ASYNC = create_async_engine(
        async_db_url,
        pool_pre_ping=True,
        pool_size=pool_size,
        max_overflow=max_overflow,
        pool_recycle=pool_recycle,
        echo=False,
        # asyncpg doesn't support connect_timeout in connect_args
    )
    
    # Create async session maker
    ASYNC_SESSION_MAKER = async_sessionmaker(
        DB_ENGINE_ASYNC,
        class_=AsyncSession,
        expire_on_commit=False,
    )
    
    # Create tables using sync engine (for migrations)
    DB_META.create_all(DB_ENGINE)
    
    # Lightweight migrations to keep existing DB in sync
    with DB_ENGINE.begin() as conn:
        # Drop receipts.file_name if present
        try:
            conn.exec_driver_sql("ALTER TABLE receipts DROP COLUMN IF EXISTS file_name;")
        except Exception:
            pass
        # Add columns to users if missing
        try:
            conn.exec_driver_sql("ALTER TABLE users ADD COLUMN IF NOT EXISTS firebase_uid VARCHAR(128);")
            conn.exec_driver_sql("CREATE UNIQUE INDEX IF NOT EXISTS ux_users_firebase_uid ON users(firebase_uid);")
        except Exception:
            pass
        try:
            conn.exec_driver_sql("ALTER TABLE users ADD COLUMN IF NOT EXISTS firebase_created_at TIMESTAMP NULL;")
        except Exception:
            pass
        # Add amount_pkr column if missing
        try:
            conn.exec_driver_sql("ALTER TABLE receipts ADD COLUMN IF NOT EXISTS amount_pkr DOUBLE PRECISION NULL;")
        except Exception:
            pass
        # Add preferred_currency column to users if missing
        try:
            conn.exec_driver_sql("ALTER TABLE users ADD COLUMN IF NOT EXISTS preferred_currency VARCHAR(16) DEFAULT 'PKR';")
        except Exception:
            pass

    # Initialize Firebase Admin if service account provided
    try:
        if firebase_admin and not firebase_admin._apps:
            sa_path = os.getenv("FIREBASE_SERVICE_ACCOUNT_JSON")
            if sa_path and Path(sa_path).exists():
                cred = fb_credentials.Certificate(sa_path)
                firebase_admin.initialize_app(cred)
            else:
                # Try default credentials; for local dev this may still work
                firebase_admin.initialize_app()
    except Exception as e:
        print(f"[Firebase] Admin init skipped: {e}")

# Async database operations
async def _upsert_user_async(
    email: str,
    name: Optional[str],
    *,
    firebase_uid: Optional[str] = None,
    firebase_created_at: Optional[datetime] = None,
    preferred_currency: Optional[str] = None
) -> int:
    """Async version of user upsert"""
    # Retry database initialization if it failed at startup
    if ASYNC_SESSION_MAKER is None:
        print("[DB] Database not initialized, attempting to initialize now...", flush=True)
        try:
            _init_db()
            if ASYNC_SESSION_MAKER is None:
                raise HTTPException(
                    status_code=503, 
                    detail="Database connection failed. Please check PostgreSQL is running and connection settings are correct."
                )
        except Exception as e:
            print(f"[DB] Failed to initialize database on request: {e}", flush=True)
            raise HTTPException(
                status_code=503,
                detail=f"Database connection failed: {str(e)}. Please check PostgreSQL is running on {os.getenv('PGHOST', 'localhost')}:{os.getenv('PGPORT', '5432')}"
            )
    
    async with ASYNC_SESSION_MAKER() as session:
        try:
            existing = None
            if firebase_uid:
                result = await session.execute(
                    select(users_table.c.id).where(users_table.c.firebase_uid == firebase_uid)
                )
                existing = result.scalar_one_or_none()
            if existing is None:
                result = await session.execute(
                    select(users_table.c.id).where(users_table.c.email == email)
                )
                existing = result.scalar_one_or_none()
            
            now = datetime.utcnow()
            if existing is None:
                stmt = users_table.insert().values(
                    email=email,
                    name=name,
                    last_login_at=now,
                    created_at=firebase_created_at or now,
                    firebase_uid=firebase_uid,
                    firebase_created_at=firebase_created_at,
                    preferred_currency=preferred_currency or "PKR",
                )
                result = await session.execute(stmt)
                await session.commit()
                return int(result.inserted_primary_key[0])
            else:
                update_values = {
                    "name": name,
                    "last_login_at": now,
                    "email": email,
                }
                if firebase_uid:
                    update_values["firebase_uid"] = firebase_uid
                if firebase_created_at:
                    update_values["firebase_created_at"] = firebase_created_at
                if preferred_currency:
                    update_values["preferred_currency"] = preferred_currency
                stmt = users_table.update().where(users_table.c.id == existing).values(**update_values)
                await session.execute(stmt)
                await session.commit()
                return int(existing)
        except Exception as e:
            await session.rollback()
            raise HTTPException(status_code=500, detail=f"Database error (user): {e}")

async def _insert_receipt_async(user_id: int, r: "ReceiptItem") -> int:
    """Async version of receipt insert"""
    # Retry database initialization if it failed at startup
    if ASYNC_SESSION_MAKER is None:
        print("[DB] Database not initialized, attempting to initialize now...", flush=True)
        try:
            _init_db()
            if ASYNC_SESSION_MAKER is None:
                raise HTTPException(
                    status_code=503, 
                    detail="Database connection failed. Please check PostgreSQL is running and connection settings are correct."
                )
        except Exception as e:
            print(f"[DB] Failed to initialize database on request: {e}", flush=True)
            raise HTTPException(
                status_code=503,
                detail=f"Database connection failed: {str(e)}. Please check PostgreSQL is running on {os.getenv('PGHOST', 'localhost')}:{os.getenv('PGPORT', '5432')}"
            )
    
    async with ASYNC_SESSION_MAKER() as session:
        try:
            stmt = receipts_table.insert().values(
                user_id=user_id,
                uploaded_at=datetime.utcnow(),
                date=datetime.fromisoformat(r.date).date() if r.date else None,
                merchant=r.merchant,
                total_amount=r.total_amount,
                amount_pkr=to_pkr(r.total_amount, r.currency),
                currency=r.currency,
                category=r.category,
                raw_text=r.text,
            )
            result = await session.execute(stmt)
            await session.commit()
            return int(result.inserted_primary_key[0])
        except Exception as e:
            await session.rollback()
            raise HTTPException(status_code=500, detail=f"Database error (receipt): {e}")

# Sync database operations (for backward compatibility with admin endpoints)
def _upsert_user(email: str, name: Optional[str], *, firebase_uid: Optional[str] = None, firebase_created_at: Optional[datetime] = None, preferred_currency: Optional[str] = None) -> int:
    assert DB_ENGINE is not None
    with DB_ENGINE.begin() as conn:
        existing = None
        if firebase_uid:
            existing = conn.execute(select(users_table.c.id).where(users_table.c.firebase_uid == firebase_uid)).scalar()
        if existing is None:
            existing = conn.execute(select(users_table.c.id).where(users_table.c.email == email)).scalar()
        now = datetime.utcnow()
        if existing is None:
            res = conn.execute(
                users_table.insert().values(
                    email=email,
                    name=name,
                    last_login_at=now,
                    created_at=firebase_created_at or now,
                    firebase_uid=firebase_uid,
                    firebase_created_at=firebase_created_at,
                    preferred_currency=preferred_currency or "PKR",
                )
            )
            return int(res.inserted_primary_key[0])
        else:
            update_values = {
                "name": name,
                "last_login_at": now,
                "email": email,
            }
            if firebase_uid:
                update_values["firebase_uid"] = firebase_uid
            if firebase_created_at:
                update_values["firebase_created_at"] = firebase_created_at
            if preferred_currency:
                update_values["preferred_currency"] = preferred_currency
            conn.execute(
                users_table.update().where(users_table.c.id == existing).values(**update_values)
            )
            return int(existing)

def _insert_receipt(user_id: int, r: "ReceiptItem") -> int:
    assert DB_ENGINE is not None
    with DB_ENGINE.begin() as conn:
        res = conn.execute(
            receipts_table.insert().values(
                user_id=user_id,
                uploaded_at=datetime.utcnow(),
                date=datetime.fromisoformat(r.date).date() if r.date else None,
                merchant=r.merchant,
                total_amount=r.total_amount,
                amount_pkr=to_pkr(r.total_amount, r.currency),
                currency=r.currency,
                category=r.category,
                raw_text=r.text,
            )
        )
        return int(res.inserted_primary_key[0])

def get_converter():
    """Lazy-load DocumentConverter to avoid slow startup (thread-safe)"""
    global DOC_CONVERTER
    if DOC_CONVERTER is None:
        DOC_CONVERTER = DocumentConverter()
    return DOC_CONVERTER

async def process_single_file(
    file: UploadFile,
    user_id: int,
    converter: DocumentConverter,
    preferred_currency: Optional[str] = None
) -> "ReceiptItem":
    """Process a single receipt file asynchronously"""
    try:
        ext = Path(file.filename).suffix.lower()
        if ext not in ALLOWED_EXT:
            raise HTTPException(status_code=400, detail=f"Unsupported file type: {ext}")

        # Save to temp path
        tmp_path = DATA_DIR / f"{datetime.utcnow().timestamp()}_{Path(file.filename).name}"
        
        # Read file content asynchronously
        content = await file.read()
        tmp_path.write_bytes(content)

        # Convert with Docling (CPU-bound, run in thread pool)
        try:
            loop = asyncio.get_event_loop()
            conv = await loop.run_in_executor(None, converter.convert, str(tmp_path))
            full_text = conv.document.export_to_markdown()
        except Exception as e:
            print(f"[OCR] Extraction failed for {file.filename}: {e}")
            full_text = f"⚠️ OCR extraction failed: {e}"

        # Parse structured fields with user's preferred currency
        meta = parse_structured(full_text, preferred_currency=preferred_currency)

        # Store OCR JSON as string in text field (or we can add a new field)
        ocr_json_str = json.dumps(meta.get("ocr_json", {}), indent=2, ensure_ascii=False)
        
        receipt_item = ReceiptItem(
            file=Path(file.filename).name,
            text=ocr_json_str,  # Store JSON instead of raw text
            date=meta["date"],
            merchant=meta["merchant"],
            total_amount=meta["total_amount"],
            currency=meta["currency"],
            category=meta["category"],
        )

        # Persist to DB asynchronously
        try:
            new_id = await _insert_receipt_async(user_id, receipt_item)
            receipt_item.id = new_id
        except Exception as e:
            print(f"[DB] Insert receipt failed for {file.filename}: {e}")

        # Clean temp file
        try:
            tmp_path.unlink(missing_ok=True)
        except Exception:
            pass

        return receipt_item
    except HTTPException:
        raise
    except Exception as e:
        print(f"[ERROR] Processing file {file.filename} failed: {e}")
        import traceback
        traceback.print_exc()
        raise HTTPException(status_code=500, detail=f"Error processing {file.filename}: {str(e)}")

class ReceiptItem(BaseModel):
    id: int | None = None
    file: str
    text: str
    date: str | None
    merchant: str | None
    total_amount: float | None
    currency: str | None
    category: str

class ExtractResponse(BaseModel):
    count: int
    results: List[ReceiptItem]
    excel_url: str | None = None

@app.get("/")
def root():
    # Helpful landing response instead of 404 at /
    return {
        "name": "Receipt Extraction API",
        "status": "ok",
        "endpoints": {
            "health": "/health",
            "upload": "POST /api/receipts/extract",
            "admin_users": "GET /api/admin/users",
            "admin_receipts": "GET /api/admin/receipts",
        },
        "docs": "/docs",
    }

@app.get("/health")
def health():
    return {"status": "ok", "time": datetime.utcnow().isoformat() + "Z"}

@app.on_event("startup")
def on_startup():
    # Initialize DB on startup so tables exist
    import sys
    try:
        print("[STARTUP] Initializing database connection...", flush=True)
        _init_db()
        # Log the effective DB target (mask password)
        try:
            if DB_ENGINE is not None:
                url = DB_ENGINE.url
                safe_url = str(url).replace(url.password or "", "***")
                print(f"[DB] Connected URL: {safe_url}", flush=True)
                print(f"[DB] Pool size: {DB_ENGINE.pool.size()}, Max overflow: {DB_ENGINE.pool._max_overflow}", flush=True)
                print("[STARTUP] Database initialization successful!", flush=True)
        except Exception as e:
            print(f"[DB] Warning: Could not log connection details: {e}", flush=True)
    except Exception as e:
        # Surface clear error for troubleshooting
        print(f"[DB] ERROR: Startup initialization failed: {e}", flush=True)
        import traceback
        traceback.print_exc(file=sys.stderr)
        # Don't exit - allow the app to start even if DB is temporarily unavailable
        # The app will retry on first request
        print("[DB] WARNING: Continuing without database. Some features may not work.", flush=True)

@app.on_event("shutdown")
async def on_shutdown():
    """Clean up async database connections"""
    if DB_ENGINE_ASYNC:
        await DB_ENGINE_ASYNC.dispose()

@app.post("/api/receipts/extract", response_model=ExtractResponse)
@limiter.limit("50/minute")  # Rate limit: 50 requests per minute per user/IP (reduced for high load)
async def extract_receipts(
    request: Request,
    files: List[UploadFile] = File(...),
    make_excel: bool = False,
    user_email: Optional[str] = Form(None, description="Logged-in user email"),
    user_name: Optional[str] = Form(None, description="Logged-in user display name"),
    id_token: Optional[str] = Form(None, description="Firebase ID token for verification"),
    preferred_currency: Optional[str] = Form(None, description="User's preferred currency (PKR, USD, EUR, etc.)"),
    use_queue: Optional[bool] = Form(None, description="Use background queue (if available)"),
):
    try:
        if not files:
            raise HTTPException(status_code=400, detail="No files uploaded.")

        # Upsert user and get id (fallback to guest)
        email_eff = (user_email or "guest@example.com").strip().lower()
        name_eff = (user_name or "").strip()
        firebase_uid = None
        firebase_created_at = None

        # Verify Firebase token if provided and admin SDK available
        if id_token and fb_auth:
            try:
                decoded = fb_auth.verify_id_token(id_token)
                firebase_uid = decoded.get("uid")
                email_eff = decoded.get("email") or email_eff
                name_eff = decoded.get("name") or name_eff
                # Fetch creation time from user record
                try:
                    ur = fb_auth.get_user(firebase_uid)
                    if ur.user_metadata and ur.user_metadata.creation_timestamp:
                        firebase_created_at = datetime.utcfromtimestamp(ur.user_metadata.creation_timestamp / 1000)
                except Exception:
                    pass
            except Exception as e:
                print(f"[Firebase] Token verify failed: {e}")

        # Get user ID asynchronously (with preferred currency if provided)
        try:
            user_id = await _upsert_user_async(
                email_eff,
                name_eff or None,
                firebase_uid=firebase_uid,
                firebase_created_at=firebase_created_at,
                preferred_currency=preferred_currency
            )
        except HTTPException:
            raise
        except Exception as e:
            print(f"[DB] User upsert error: {e}")
            raise HTTPException(status_code=500, detail=f"Database error (user): {e}")

        # Get user's preferred currency from database (use provided or fetch from DB)
        user_preferred_currency = None
        try:
            if DB_ENGINE:
                with DB_ENGINE.begin() as conn:
                    result = conn.execute(
                        select(users_table.c.preferred_currency).where(users_table.c.id == user_id)
                    ).first()
                    if result:
                        user_preferred_currency = result.preferred_currency or "PKR"
        except Exception as e:
            print(f"[DB] Failed to get preferred currency: {e}")
            user_preferred_currency = preferred_currency or "PKR"
        
        # Use provided currency preference or database value
        if preferred_currency:
            user_preferred_currency = preferred_currency.upper().strip()
        elif not user_preferred_currency:
            user_preferred_currency = "PKR"  # Default fallback

        # Check if we should use Celery queue
        should_use_queue = (use_queue is True) or (use_queue is None and USE_CELERY_QUEUE and CELERY_APP is not None)
        
        if should_use_queue and CELERY_APP:
            # Background queue processing mode
            from .celery_tasks import process_receipt_batch
            
            # Save files temporarily
            file_paths = []
            filenames = []
            for file in files:
                ext = Path(file.filename).suffix.lower()
                if ext not in ALLOWED_EXT:
                    continue
                
                tmp_path = DATA_DIR / f"{datetime.utcnow().timestamp()}_{Path(file.filename).name}"
                content = await file.read()
                tmp_path.write_bytes(content)
                file_paths.append(str(tmp_path))
                filenames.append(file.filename)
            
            if not file_paths:
                raise HTTPException(status_code=400, detail="No valid files to process.")
            
            # Submit to Celery queue
            task = process_receipt_batch.delay(
                file_paths=file_paths,
                filenames=filenames,
                user_id=user_id,
                user_email=email_eff,
                user_name=name_eff,
                preferred_currency=user_preferred_currency,
            )
            
            # Return job ID immediately
            return JSONResponse(
                status_code=202,  # Accepted
                content={
                    "status": "queued",
                    "job_id": task.id,
                    "message": "Receipts queued for processing",
                    "check_status": f"/api/jobs/{task.id}",
                    "count": len(file_paths),
                }
            )
        
        # Synchronous processing mode (original behavior)
        # Get converter instance
        converter = get_converter()

        # Process files in parallel with semaphore to limit concurrency
        semaphore = asyncio.Semaphore(MAX_CONCURRENT_FILES)
        
        async def process_with_semaphore(file: UploadFile):
            async with semaphore:
                return await process_single_file(file, user_id, converter, user_preferred_currency)

        # Process all files concurrently
        tasks = [process_with_semaphore(f) for f in files]
        results = await asyncio.gather(*tasks, return_exceptions=True)

        # Handle exceptions and collect valid results
        valid_results: List[ReceiptItem] = []
        for i, result in enumerate(results):
            if isinstance(result, Exception):
                print(f"[ERROR] File {files[i].filename} processing failed: {result}")
                # Create error receipt item
                valid_results.append(ReceiptItem(
                    file=Path(files[i].filename).name,
                    text=f"⚠️ Processing failed: {str(result)}",
                    date=None,
                    merchant=None,
                    total_amount=None,
                    currency=None,
                    category="other",
                ))
            else:
                valid_results.append(result)

        # Generate Excel if requested
        excel_url = None
        if make_excel and valid_results:
            try:
                ts = datetime.utcnow().strftime("%Y%m%d_%H%M%S")
                xlsx_path = EXPORT_DIR / f"receipts_parsed_{ts}.xlsx"
                df = pd.DataFrame([r.model_dump() for r in valid_results])
                # Run Excel generation in thread pool (CPU-bound)
                loop = asyncio.get_event_loop()
                await loop.run_in_executor(None, df.to_excel, xlsx_path, False)
                excel_url = f"/api/download/{xlsx_path.name}"
            except Exception as e:
                print(f"[ERROR] Excel generation failed: {e}")

        return ExtractResponse(count=len(valid_results), results=valid_results, excel_url=excel_url)

    except HTTPException:
        raise
    except Exception as e:
        print(f"[ERROR] Unexpected error in extract_receipts: {e}")
        import traceback
        traceback.print_exc()
        raise HTTPException(status_code=500, detail=f"Server error: {str(e)}")

@app.get("/api/download/{filename}")
def download_file(filename: str):
    path = EXPORT_DIR / filename
    if not path.exists():
        raise HTTPException(status_code=404, detail="File not found.")
    return FileResponse(path, media_type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", filename=filename)

# ---------- Job Status Endpoints (Celery Queue) ----------

@app.get("/api/jobs/{job_id}")
async def get_job_status(job_id: str):
    """
    Get the status of a background job
    """
    if not CELERY_APP:
        raise HTTPException(status_code=503, detail="Background queue not available")
    
    try:
        task = CELERY_APP.AsyncResult(job_id)
        
        if task.state == "PENDING":
            response = {
                "job_id": job_id,
                "status": "pending",
                "message": "Job is waiting to be processed",
            }
        elif task.state == "PROCESSING":
            meta = task.info or {}
            response = {
                "job_id": job_id,
                "status": "processing",
                "message": meta.get("status", "Processing..."),
                "progress": meta.get("progress", 0),
                "current": meta.get("current"),
                "total": meta.get("total"),
            }
        elif task.state == "SUCCESS":
            result = task.result
            if isinstance(result, dict) and result.get("status") == "COMPLETED":
                # Batch processing result
                response = {
                    "job_id": job_id,
                    "status": "completed",
                    "message": "All receipts processed successfully",
                    "count": result.get("count", 0),
                    "results": result.get("results", []),
                }
            else:
                # Single receipt result
                response = {
                    "job_id": job_id,
                    "status": "completed",
                    "message": "Receipt processed successfully",
                    "result": result,
                }
        elif task.state == "FAILURE":
            response = {
                "job_id": job_id,
                "status": "failed",
                "message": str(task.info) if task.info else "Job failed",
                "error": str(task.info) if task.info else "Unknown error",
            }
        else:
            response = {
                "job_id": job_id,
                "status": task.state.lower(),
                "message": f"Job state: {task.state}",
            }
        
        return response
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error checking job status: {str(e)}")

@app.get("/api/jobs/{job_id}/result")
async def get_job_result(job_id: str):
    """
    Get the final result of a completed job
    """
    if not CELERY_APP:
        raise HTTPException(status_code=503, detail="Background queue not available")
    
    try:
        task = CELERY_APP.AsyncResult(job_id)
        
        if task.state != "SUCCESS":
            raise HTTPException(
                status_code=400,
                detail=f"Job is not completed yet. Current status: {task.state}"
            )
        
        result = task.result
        
        # Format response similar to ExtractResponse
        if isinstance(result, dict) and result.get("status") == "COMPLETED":
            # Batch processing
            results = result.get("results", [])
            valid_results = [
                ReceiptItem(**r.get("receipt", {})) 
                for r in results 
                if r.get("status") == "SUCCESS" and r.get("receipt")
            ]
            
            return ExtractResponse(
                count=len(valid_results),
                results=valid_results,
                excel_url=None,  # Excel generation not supported in queue mode yet
            )
        else:
            # Single receipt
            if isinstance(result, dict) and result.get("receipt"):
                receipt = ReceiptItem(**result["receipt"])
                return ExtractResponse(
                    count=1,
                    results=[receipt],
                    excel_url=None,
                )
            else:
                raise HTTPException(status_code=500, detail="Invalid result format")
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error getting job result: {str(e)}")


# ---------- Admin/Search Endpoints ----------

class ReceiptSearchResponse(BaseModel):
    count: int
    total_spent: float
    results: list[dict]

class ReceiptUpdateRequest(BaseModel):
    date: str | None = None
    merchant: str | None = None
    total_amount: float | None = None
    currency: str | None = None
    category: str | None = None
    text: str | None = None

@app.get("/debug/db")
def debug_db():
    if DB_ENGINE is None:
        raise HTTPException(status_code=500, detail="DB not initialized")
    url = DB_ENGINE.url
    return {
        "drivername": url.drivername,
        "host": url.host,
        "port": url.port,
        "database": url.database,
        "username": url.username,
        "pool_size": DB_ENGINE.pool.size(),
        "checked_in": DB_ENGINE.pool.checkedin(),
        "checked_out": DB_ENGINE.pool.checkedout(),
    }

@app.get("/api/admin/users")
def list_users(q: str | None = Query(None, description="Search by email or name")):
    assert DB_ENGINE is not None
    with DB_ENGINE.begin() as conn:
        stmt = select(
            users_table.c.id,
            users_table.c.email,
            users_table.c.name,
            users_table.c.last_login_at,
            users_table.c.created_at,
            func.count(receipts_table.c.id).label("receipt_count"),
            func.coalesce(func.sum(receipts_table.c.total_amount), 0.0).label("total_spent"),
        ).join(receipts_table, receipts_table.c.user_id == users_table.c.id, isouter=True).group_by(
            users_table.c.id
        )
        if q:
            ilike = f"%{q.lower()}%"
            stmt = stmt.where(
                func.lower(users_table.c.email).like(ilike) | func.lower(users_table.c.name).like(ilike)
            )
        rows = [dict(r._mapping) for r in conn.execute(stmt).fetchall()]
        return {"count": len(rows), "results": rows}

@app.get("/api/admin/receipts", response_model=ReceiptSearchResponse)
def search_receipts(
    email: str | None = Query(None),
    name: str | None = Query(None),
    date_from: str | None = Query(None, description="YYYY-MM-DD"),
    date_to: str | None = Query(None, description="YYYY-MM-DD"),
    q: str | None = Query(None, description="Search merchant/file/currency/category"),
    limit: int = 100,
    offset: int = 0,
):
    assert DB_ENGINE is not None
    with DB_ENGINE.begin() as conn:
        stmt = select(
            receipts_table.c.id,
            receipts_table.c.uploaded_at,
            receipts_table.c.date,
            receipts_table.c.merchant,
            receipts_table.c.total_amount,
            receipts_table.c.amount_pkr,
            receipts_table.c.currency,
            receipts_table.c.category,
            users_table.c.email,
            users_table.c.name,
        ).join(users_table, users_table.c.id == receipts_table.c.user_id)

        conditions = []
        if email:
            conditions.append(func.lower(users_table.c.email) == email.lower())
        if name:
            conditions.append(func.lower(users_table.c.name) == (name or "").lower())
        if date_from:
            try:
                df = datetime.fromisoformat(date_from).date()
                conditions.append(receipts_table.c.date >= df)
            except ValueError:
                raise HTTPException(400, detail="Invalid date_from. Use YYYY-MM-DD")
        if date_to:
            try:
                dt_ = datetime.fromisoformat(date_to).date()
                conditions.append(receipts_table.c.date <= dt_)
            except ValueError:
                raise HTTPException(400, detail="Invalid date_to. Use YYYY-MM-DD")
        if q:
            ilike = f"%{q.lower()}%"
            conditions.append(
                func.lower(receipts_table.c.merchant).like(ilike)
                | func.lower(receipts_table.c.currency).like(ilike)
                | func.lower(receipts_table.c.category).like(ilike)
            )
        if conditions:
            stmt = stmt.where(and_(*conditions))

        # Count and sum
        agg_stmt = select(
            func.count(), func.coalesce(func.sum(receipts_table.c.amount_pkr), 0.0)
        ).select_from(receipts_table.join(users_table, users_table.c.id == receipts_table.c.user_id))
        if conditions:
            agg_stmt = agg_stmt.where(and_(*conditions))

        total_count, total_spent = conn.execute(agg_stmt).one()

        stmt = stmt.order_by(receipts_table.c.date.desc().nullslast(), receipts_table.c.uploaded_at.desc()).offset(offset).limit(limit)
        rows = [dict(r._mapping) for r in conn.execute(stmt).fetchall()]

        return ReceiptSearchResponse(count=total_count, total_spent=float(total_spent or 0.0), results=rows)


@app.put("/api/receipts/{receipt_id}")
def update_receipt(receipt_id: int, body: ReceiptUpdateRequest):
    assert DB_ENGINE is not None
    updates = {}
    if body.date is not None:
        try:
            updates[receipts_table.c.date] = datetime.fromisoformat(body.date).date()
        except Exception:
            raise HTTPException(400, detail="Invalid date format; use YYYY-MM-DD")
    if body.merchant is not None:
        updates[receipts_table.c.merchant] = body.merchant
    if body.total_amount is not None:
        updates[receipts_table.c.total_amount] = body.total_amount
    if body.currency is not None:
        updates[receipts_table.c.currency] = body.currency
    if body.category is not None:
        updates[receipts_table.c.category] = body.category
    if body.text is not None:
        updates[receipts_table.c.raw_text] = body.text

    # Recompute amount_pkr when amount/currency provided
    if body.total_amount is not None or body.currency is not None:
        amt = body.total_amount
        cur = body.currency
        # If only one provided, fetch the other from DB
        with DB_ENGINE.begin() as conn:
            if amt is None or cur is None:
                row = conn.execute(select(receipts_table.c.total_amount, receipts_table.c.currency).where(receipts_table.c.id == receipt_id)).first()
                if row:
                    amt = amt if amt is not None else row.total_amount
                    cur = cur if cur is not None else row.currency
        updates[receipts_table.c.amount_pkr] = to_pkr(amt, cur)

    if not updates:
        return {"updated": False}

    with DB_ENGINE.begin() as conn:
        res = conn.execute(
            receipts_table.update().where(receipts_table.c.id == receipt_id).values(**{c.key: v for c, v in updates.items()})
        )
    return {"updated": res.rowcount > 0}
