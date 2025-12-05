# 🚀 Building and Running on Physical Device

## ✅ What We've Done

1. ✅ Fixed the compilation error
2. ✅ Updated API base URL to your PC's IP: `192.168.1.2:8000`
3. ✅ All dependencies installed (cloud_firestore, etc.)

## 📱 Next Steps for Physical Device

### Option A: Build and Run on Connected Device

**1. Connect Your Android Phone:**
- Enable Developer Options on your phone
- Enable USB Debugging
- Connect via USB cable
- Accept the "Allow USB Debugging" prompt on your phone

**2. Start the Backend Server:**
In a separate terminal, navigate to the project root and run:
```bash
cd ..
python -m app.main
```
Or use your start script.

**3. Build and Install on Device:**
```bash
flutter run
```
This will automatically detect your connected device and install the app.

---

### Option B: Build Release APK

**1. Build the APK:**
```bash
flutter build apk --release
```

**2. The APK will be created at:**
```
build\app\outputs\flutter-apk\app-release.apk
```

**3. Transfer and Install:**
- Copy `app-release.apk` to your phone
- Enable "Install from Unknown Sources" in phone settings
- Tap the APK file to install
- Make sure your phone and PC are on the same WiFi network
- Start the backend server on your PC

---

### ⚠️ Important Notes

**Firebase Setup Required:**
1. Make sure Firebase is configured for Android
2. Ensure `google-services.json` is in `android/app/`
3. Set up Firestore database in Firebase Console
4. Add Firestore security rules (see FEATURE_UPDATES.md)

**Network Configuration:**
- Phone and PC must be on the **same WiFi network**
- Backend server must be running on port 8000
- Firewall should allow incoming connections on port 8000

**Testing on Emulator:**
If you want to test on the emulator first (which is currently connected):
```bash
flutter run
```
The API config is currently set to `192.168.1.2:8000` which will work for physical devices.
For emulator, you might want to change it back to `10.0.2.2:8000` temporarily.

---

## 🔥 Quick Start Commands

**Start Backend:**
```bash
cd ..
python -m app.main
```

**Run on Device:**
```bash
flutter run
```

**Build APK:**
```bash
flutter build apk --release
```

---

## 🐛 Troubleshooting

**"No devices found":**
- Enable USB debugging
- Try: `flutter doctor` to diagnose issues
- Install Android Studio platform tools

**"Connection refused":**
- Make sure backend is running
- Check if phone and PC are on same network
- Verify IP address is correct (192.168.1.2)

**"Firebase not initialized":**
- Check google-services.json is in android/app/
- Run: `flutter clean && flutter pub get`
- Rebuild the app
