# Quick Start Guide

## Your Receipt Extraction API is Running! 🎉

### Server Status
✅ Running on: `http://localhost:8000`
✅ Health check: Working
✅ API ready to process receipts

---

## How to Use

### Option 1: Interactive API Explorer (Easiest! 🚀)

**Open in your browser:**
```
http://localhost:8000/docs
```

**Then:**
1. Click on `POST /api/receipts/extract`
2. Click "Try it out"
3. Click "Choose Files" and select your receipt image
4. Click "Execute"
5. See the parsed results! ✨

### Option 2: Test Script (PowerShell)

```powershell
.\test-upload.ps1 -ImagePath "C:\path\to\your\receipt.jpg"
```

### Option 3: Browser Test

Visit these URLs:
- **API Docs**: http://localhost:8000/docs
- **Health Check**: http://localhost:8000/health
- **ReDoc**: http://localhost:8000/redoc

---

## What You'll Get

When you upload a receipt, the API extracts:
- 📅 **Date** - Transaction date
- 🏪 **Merchant** - Store/business name
- 💰 **Total Amount** - Cost amount
- 💵 **Currency** - PKR, USD, EUR, etc.
- 📦 **Category** - grocery, restaurant, fuel, etc.

Example response:
```json
{
  "count": 1,
  "results": [{
    "file": "receipt.jpg",
    "text": "Full extracted text...",
    "date": "2024-01-15",
    "merchant": "ABC Superstore",
    "total_amount": 1250.75,
    "currency": "PKR",
    "category": "grocery"
  }]
}
```

---

## Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| `GET` | `/health` | Check server status |
| `POST` | `/api/receipts/extract` | Upload and parse receipts |
| `GET` | `/api/download/{filename}` | Download Excel file |
| `GET` | `/docs` | Interactive API docs |
| `GET` | `/redoc` | Alternative API docs |

---

## Supported File Types

- ✅ JPG/JPEG
- ✅ PNG
- ✅ BMP
- ✅ TIFF
- ✅ PDF

---

## Flutter Integration

See `README.md` for complete Flutter integration example.

The server is CORS-enabled and ready to accept requests from any origin.

---

## Tips

1. **Best Results**: Use clear, well-lit photos of receipts
2. **Format**: JPG or PNG works best
3. **Size**: Large images are OK, they'll be processed
4. **Excel Export**: Add `?make_excel=true` to get downloadable Excel

---

**Happy extracting! 📄➡️📊**

