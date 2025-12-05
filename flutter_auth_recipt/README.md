# 🧾 Flutter Receipt Extractor with Docling OCR

A Flutter mobile application with Firebase authentication that extracts structured receipt data using Docling OCR technology.

## ✨ Features

- 🔐 **Firebase Authentication** - Email/password and Google Sign In
- 📸 **Image Capture** - Take photos or select from gallery
- 🤖 **OCR Processing** - Advanced text extraction using Docling
- 📊 **Structured Data** - Automatically extracts merchant, date, total, and category
- 💻 **Flutter Native** - Beautiful, responsive mobile UI
- 🚀 **Node.js Server** - Fast and efficient backend

## 🚀 Setup Instructions

### 1. Install Node.js Dependencies

```bash
npm install
```

### 2. Install Python Dependencies

```bash
# Create a virtual environment (recommended)
python -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate

# Install Python dependencies
pip install -r requirements.txt
```

### 3. Install Flutter Dependencies

```bash
flutter pub get
```

### 4. Configure Firebase

1. Create a Firebase project at https://console.firebase.google.com
2. Add your Android app to the project
3. Download `google-services.json` and place it in `android/app/`
4. Enable Firebase Authentication (Email/Password and Google Sign In)

### 5. Run the Application

**Terminal 1 - Start Node.js Server:**
```bash
npm start
# or for development with auto-reload:
npm run dev
```

The server will start on `http://localhost:5000`

**Terminal 2 - Run Flutter App:**
```bash
flutter run
```

## 📋 How to Use

1. **Login/Signup** - Create an account or sign in with Google
2. **Upload Image** - Tap "Upload Image" from the home screen
3. **Select Photo** - Choose from camera or gallery
4. **Extract Data** - Tap "Extract Receipt Data" button
5. **View Results** - See extracted merchant, date, total, and full text

## 🛠️ Technical Stack

### Frontend (Flutter)
- Firebase Auth for authentication
- Image Picker for camera/gallery access
- HTTP for API communication

### Backend (Node.js + Python)
- Express.js REST API
- Docling OCR (Python) for text extraction
- Base64 image decoding
- Regex pattern matching for structured data extraction

## 📁 Project Structure

```
├── lib/
│   ├── main.dart                 # App entry point
│   ├── pages/
│   │   ├── login_page.dart      # Login/Signup UI
│   │   └── receipt_page.dart    # Receipt extraction UI
│   └── widgets/
│       └── auth_text_field.dart # Reusable text field
├── server.js                     # Node.js Express server
├── package.json                  # Node.js dependencies
├── requirements.txt              # Python dependencies
├── docling code/                 # Docling extractor
│   ├── receipt_extractor.py
│   └── process_image.py         # Standalone processor
└── pubspec.yaml                  # Flutter dependencies
```

## 🔧 API Endpoints

### `POST /extract`
Extract receipt data from uploaded image

**Request:**
```json
{
  "image": "base64_encoded_image_string"
}
```

**Response:**
```json
{
  "success": true,
  "merchant": "Starbucks",
  "date": "2024-01-15",
  "total": "$12.45",
  "category": "General",
  "text_preview": "Full extracted text..."
}
```

## 🐛 Troubleshooting

### "Connection refused" error
- Make sure Node.js server is running on `localhost:5000`
- For Android emulator, use `10.0.2.2:5000` instead of `localhost:5000`
- For physical device, use your computer's local IP address

### OCR extraction fails
- Ensure Python is installed and accessible in PATH
- Check that docling is properly installed: `pip install docling`
- Verify the image format is supported (JPG, PNG, etc.)
- Check Python script permissions: `chmod +x docling\ code/process_image.py`

### Firebase authentication issues
- Verify `google-services.json` is in the correct location
- Check that Firebase Authentication is enabled
- Ensure SHA-1 fingerprint is added in Firebase Console

### Node.js errors
- Make sure all dependencies are installed: `npm install`
- Check that Python is in your system PATH
- Verify Node.js version is v14 or higher

## 📝 Notes

- The app uses **localhost** for the Node.js server, which works for emulators
- For physical devices, replace `localhost` with your computer's IP address
- Docling provides high-quality OCR for multilingual text extraction
- The Node.js server acts as a bridge to the Python Docling processor

## 🤝 Contributing

Feel free to submit issues or pull requests!

## 📄 License

MIT License
