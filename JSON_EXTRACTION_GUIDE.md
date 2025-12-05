# JSON Extraction Guide - How to Extract Important Information

## 📋 Overview

The OCR text is now stored as a complete JSON structure. This guide shows you how to extract all important information using the built-in hints and helper functions.

## 🗂️ JSON Structure

```json
{
  "raw_text": "Complete raw OCR text...",
  "lines": ["Line 1", "Line 2", ...],
  "line_count": 45,
  "amounts": [...],
  "date_candidates": [...],
  "merchant_candidates": [...],
  "metadata": {...},
  "extraction_hints": {...},
  "quick_access": {...}
}
```

## 🎯 Quick Access Fields

The JSON includes a `quick_access` object for immediate access to best candidates:

```json
{
  "quick_access": {
    "best_date": "2024-01-15",
    "best_merchant": "ABC Superstore",
    "best_amount": {
      "amount": 1250.75,
      "currency": "PKR",
      "line": "Total Amount: PKR 1,250.75",
      "line_number": 12,
      "raw_text": "1,250.75"
    },
    "most_common_currency": "PKR"
  }
}
```

## 📖 Extraction Hints

The JSON includes comprehensive `extraction_hints` that guide you on how to extract each field:

### 1. Date Extraction

**Location**: `date_candidates` array

**Hints**:
- ✅ Look in `date_candidates` array - contains all date patterns found
- ✅ Check top 30 lines first (most receipts have date at top)
- ✅ Check last 15 lines as fallback
- ✅ Common patterns: DD/MM/YYYY, YYYY-MM-DD, Month DD YYYY
- ✅ Best candidate: First valid date in reasonable range

**Example Code**:
```python
# Get best date
date = ocr_json["date_candidates"][0]["date"] if ocr_json["date_candidates"] else None

# Get all date candidates with context
for date_candidate in ocr_json["date_candidates"]:
    print(f"Date: {date_candidate['date']}")
    print(f"Found in line {date_candidate['line_number']}: {date_candidate['line']}")
```

### 2. Merchant Extraction

**Location**: `merchant_candidates` array

**Hints**:
- ✅ Highest priority: Lines with "Welcome to..." patterns (score 50+)
- ✅ Second priority: Top 3 lines of receipt (score 20+)
- ✅ Third priority: "Thank you..." patterns (score 12-15)
- ✅ Check `line_number` - lower numbers (0-5) are more likely
- ✅ Merchant usually appears at the very top of receipt

**Example Code**:
```python
# Get merchant from top of receipt (most reliable)
merchant_candidates = ocr_json["merchant_candidates"]
top_merchants = [m for m in merchant_candidates if m["line_number"] < 6]

if top_merchants:
    merchant = top_merchants[0]["merchant"]
else:
    merchant = merchant_candidates[0]["merchant"] if merchant_candidates else None
```

### 3. Amount Extraction

**Location**: `amounts` array

**Hints**:
- ✅ Highest priority: Amounts near "total" keywords (score 35+)
- ✅ Check `line` field for context - look for "Total", "Grand Total", "Amount Due"
- ✅ Best amount usually has:
  - Currency indicator (PKR, USD, $, etc.)
  - Decimal places (.00, .50, etc.)
  - Reasonable range (0.01 to 10,000,000)
  - Near "total" keyword in same line

**Example Code**:
```python
# Find best amount (near "total" keywords)
amounts = ocr_json["amounts"]
lines = ocr_json["lines"]
total_keywords = ["total", "grand total", "amount due"]

best_amount = None
for amt_data in amounts:
    line_num = amt_data["line_number"]
    if line_num < len(lines):
        line_text = lines[line_num].lower()
        if any(kw in line_text for kw in total_keywords):
            best_amount = amt_data
            break

if best_amount:
    total = best_amount["amount"]
    currency = best_amount["currency"]
```

### 4. Currency Extraction

**Location**: `amounts` array or `quick_access.most_common_currency`

**Hints**:
- ✅ Check `amounts` array - each amount has `currency` field
- ✅ Look for currency symbols: PKR, USD, $, €, £, ₨, ₹, etc.
- ✅ Use user's preferred currency if provided (100% accuracy)
- ✅ Otherwise, use most common currency from amounts

**Example Code**:
```python
# Get most common currency
currency = ocr_json["quick_access"]["most_common_currency"]

# Or count manually
from collections import Counter
currencies = [a["currency"] for a in ocr_json["amounts"] if a.get("currency")]
if currencies:
    currency = Counter(currencies).most_common(1)[0][0]
```

### 5. Category Classification

**Location**: Use `extract_from_json()` helper or analyze `merchant` + `raw_text`

**Hints**:
- ✅ Analyze merchant name and full text for keywords
- ✅ Merchant name matches get 3x weight (more important)
- ✅ Full text matches get 1x weight
- ✅ Context patterns add bonus points

**Example Code**:
```python
from app.parsers import _classify_category

merchant = ocr_json["quick_access"]["best_merchant"]
raw_text = ocr_json["raw_text"]
category = _classify_category(merchant, raw_text)
```

## 🛠️ Helper Function

Use the built-in `extract_from_json()` function for automatic extraction:

```python
from app.parsers import extract_from_json, ocr_text_to_json

# Convert OCR text to JSON
ocr_json = ocr_text_to_json(raw_ocr_text)

# Extract all fields using hints
result = extract_from_json(ocr_json, preferred_currency="PKR")

print(result["date"])        # "2024-01-15"
print(result["merchant"])    # "ABC Superstore"
print(result["total_amount"]) # 1250.75
print(result["currency"])    # "PKR"
print(result["category"])    # "grocery"
```

## 📝 Complete Example

```python
import json
from app.parsers import ocr_text_to_json, extract_from_json

# Assume you have OCR text
raw_ocr_text = """
ABC SUPERSTORE
Welcome to ABC Superstore
Date: 15/01/2024
Total Amount: PKR 1,250.75
Thank you for shopping!
"""

# Convert to JSON
ocr_json = ocr_text_to_json(raw_ocr_text)

# Method 1: Use quick access (fastest)
quick = ocr_json["quick_access"]
print(f"Date: {quick['best_date']}")
print(f"Merchant: {quick['best_merchant']}")
print(f"Amount: {quick['best_amount']['amount']} {quick['best_amount']['currency']}")

# Method 2: Use helper function (most reliable)
result = extract_from_json(ocr_json, preferred_currency="PKR")
print(f"Date: {result['date']}")
print(f"Merchant: {result['merchant']}")
print(f"Amount: {result['total_amount']} {result['currency']}")
print(f"Category: {result['category']}")

# Method 3: Manual extraction using hints
hints = ocr_json["extraction_hints"]
print("Date hints:", hints["date"]["hints"])
print("Merchant hints:", hints["merchant"]["hints"])
print("Amount hints:", hints["amount"]["hints"])

# Access extraction notes
print("Extraction notes:", result["extraction_notes"])
```

## 🎓 Best Practices

1. **Always check `quick_access` first** - it provides the best candidates immediately
2. **Use `extract_from_json()` for production** - it implements all hints and best practices
3. **Check `extraction_hints` for guidance** - understand why certain fields were chosen
4. **Verify with `extraction_notes`** - see which source was used for each field
5. **Use `line_number` for context** - find the full line in `lines` array
6. **Check `raw_text` for original format** - useful for debugging

## 🔍 Field Priority Summary

| Field | Priority Order | Best Location |
|-------|---------------|---------------|
| **Date** | 1. Top 30 lines<br>2. Last 15 lines | `date_candidates[0]` |
| **Merchant** | 1. "Welcome to..."<br>2. Top 3 lines<br>3. "Thank you..." | `merchant_candidates[0]` (if line_number < 6) |
| **Amount** | 1. Near "total"<br>2. With currency<br>3. With decimals | Filter `amounts` by "total" keyword |
| **Currency** | 1. User preference<br>2. From best amount<br>3. Most common | `quick_access.most_common_currency` |
| **Category** | 1. Merchant name (3x)<br>2. Full text (1x)<br>3. Context patterns | Use `_classify_category()` |

## ✅ Result

With these hints and helper functions, you can:
- ✅ Extract date accurately from JSON
- ✅ Extract merchant from "welcome to" or top of receipt
- ✅ Extract amount with currency and context
- ✅ Determine currency (user preference or detected)
- ✅ Classify category with weighted scoring
- ✅ Access all extraction hints programmatically

The JSON structure makes it easy to extract any field with full context and guidance!

