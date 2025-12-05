# Flutter + FastAPI Integration Guide

## 🚀 Quick Setup

### 1. Install Dependencies
```bash
cd flutter_auth_recipt
flutter pub get
```

### 2. Configure API URL
Edit `lib/config/api_config.dart`:

```dart
class ApiConfig {
  // Choose based on your setup:
  static const String baseUrl = 'http://10.0.2.2:8000';  // Android Emulator
  // static const String baseUrl = 'http://localhost:8000';  // iOS Simulator
  // static const String baseUrl = 'http://192.168.1.100:8000';  // Physical Device
}
```

### 3. Start FastAPI Server
```bash
# In the main project directory (E:\Husna)
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```

### 4. Run Flutter App
```bash
cd flutter_auth_recipt
flutter run
```

## 📱 Features

### ✅ What's Working
- **Image Upload**: Single or multiple receipt images
- **OCR Processing**: Powered by docling
- **Smart Parsing**: Date, merchant, amount, currency, category
- **Excel Export**: Download parsed data as Excel
- **Progress Tracking**: Upload progress indicator
- **Error Handling**: Clear error messages
- **Image Compression**: Automatic compression for faster uploads

### 🎯 API Integration
- **Endpoint**: `POST /api/receipts/extract?make_excel=true`
- **Response**: Structured JSON with parsed data
- **File Support**: JPG, PNG, PDF, TIFF, BMP
- **CORS**: Enabled for all origins

## 🔧 Configuration

### API URLs by Platform
| Platform | URL |
|----------|-----|
| Android Emulator | `http://10.0.2.2:8000` |
| iOS Simulator | `http://localhost:8000` |
| Physical Device | `http://YOUR_PC_IP:8000` |
| Production | `https://yourdomain.com` |

### Image Compression Settings
```dart
// In lib/config/api_config.dart
static const int imageQuality = 85;    // 0-100
static const int minWidth = 1024;      // pixels
static const int minHeight = 1024;     // pixels
```

## 🧪 Testing

### 1. Test with Italian Receipt
The app now correctly parses:
- **Amount**: 65.00 EUR (was 991)
- **Date**: 2024-11-05
- **Merchant**: Cassa Ravenna
- **Category**: other

### 2. Test Flow
1. Open app → Receipt Parser
2. Tap "Upload 1 Image" or "Upload Multiple"
3. Select receipt image(s)
4. Wait for processing
5. View parsed results
6. Tap result for details
7. Tap "Download Excel" for export

## 🐛 Troubleshooting

### Common Issues

**1. Connection Refused**
```
Error: Connection refused
```
- **Fix**: Ensure FastAPI server is running on port 8000
- **Check**: `http://localhost:8000/health` in browser

**2. Android Emulator Can't Connect**
```
Error: Failed to connect to 10.0.2.2:8000
```
- **Fix**: Use `http://10.0.2.2:8000` in `api_config.dart`
- **Alternative**: Use physical device with PC's IP

**3. iOS Simulator Issues**
```
Error: Failed to connect to localhost:8000
```
- **Fix**: Use `http://localhost:8000` in `api_config.dart`
- **Check**: Server is running on `0.0.0.0:8000`

**4. Large Image Upload Fails**
```
Error: Request timeout
```
- **Fix**: Images are auto-compressed, but check network
- **Adjust**: Reduce `imageQuality` in config

**5. Parsing Returns Wrong Amount**
- **Status**: ✅ Fixed! Now correctly extracts 65.00 EUR
- **Note**: Uses scoring system to prioritize correct amounts

## 📊 Response Format

```json
{
  "count": 1,
  "results": [
    {
      "file": "receipt.jpg",
      "text": "Full OCR text...",
      "date": "2024-11-05",
      "merchant": "Cassa Ravenna",
      "total_amount": 65.0,
      "currency": "EUR",
      "category": "other"
    }
  ],
  "excel_url": "/api/download/receipts_parsed_20251027_074501.xlsx"
}
```

## 🔐 Authentication (Optional)

To add JWT authentication:

1. **Update ReceiptService**:
```dart
headers: {
  'Authorization': 'Bearer $token',
},
```

2. **Get token from Firebase Auth**:
```dart
final user = FirebaseAuth.instance.currentUser;
final token = await user?.getIdToken();
```

## 🚀 Production Deployment

### 1. Update API URL
```dart
static const String baseUrl = 'https://yourdomain.com';
```

### 2. Enable HTTPS
- Update FastAPI CORS settings
- Use SSL certificates
- Update Android network security config

### 3. Optimize Images
- Adjust compression settings
- Consider cloud storage for large files
- Implement retry logic for failed uploads

## 📝 File Structure

```
lib/
├── config/
│   └── api_config.dart          # API configuration
├── models/
│   └── receipt_models.dart      # Data models
├── services/
│   └── receipt_service.dart     # API service
└── pages/
    └── receipt_page.dart        # Main UI
```

## 🎉 Success!

Your Flutter app is now integrated with the FastAPI receipt parser! The app will:

1. ✅ Upload receipt images
2. ✅ Extract text with OCR
3. ✅ Parse structured data (date, merchant, amount, currency, category)
4. ✅ Display results in a clean UI
5. ✅ Export to Excel
6. ✅ Handle errors gracefully

**Next Steps**: Test with different receipt types and adjust parsing rules in `app/parsers.py` if needed.
