# 📱 APK Installation & Setup Guide

## ✅ Current Status

- ✅ APK built successfully (46MB)
- ✅ Network security config added
- ✅ API configured for physical device (192.168.1.2:8000)
- ✅ Backend configured to accept LAN connections

## 📍 APK Location

Your APK file is here:
```
E:\Husna\flutter_auth_recipt\build\app\outputs\flutter-apk\app-release.apk
```

## 🚀 Installation Steps

### 1. Transfer APK to Phone

**Option A - USB Cable:**
- Connect phone to PC via USB
- Copy `app-release.apk` to phone's Download folder
- Disconnect and open file manager on phone

**Option B - Email/Cloud:**
- Email the APK to yourself
- Open email on phone and download
- Or upload to Google Drive and download on phone

### 2. Enable Unknown Sources (Android 8+)

**On your phone:**
1. Go to Settings → Apps & notifications → Special app access
2. Tap "Install unknown apps"
3. Select your file manager (Files, Downloads, etc.)
4. Enable "Allow from this source"

**For older Android:**
Settings → Security → Unknown sources → Enable

### 3. Install the APK

1. Open file manager on phone
2. Navigate to where you saved the APK
3. Tap `app-release.apk`
4. Tap "Install"
5. Wait for installation to complete
6. Tap "Open" to launch the app

## ⚠️ Before Running the App

### Critical: Start Backend Server

**On your PC (keep this running):**

Open a new terminal/PowerShell and run:
```bash
cd E:\Husna
run.bat
```

You should see:
```
INFO:     Uvicorn running on http://0.0.0.0:8000 (Press CTRL+C to quit)
```

**Important:** Keep this terminal open while using the app!

### Network Requirements

- ✅ Phone and PC must be on same WiFi network (192.168.1.x)
- ✅ Backend running on port 8000
- ✅ Windows Firewall allows connections on port 8000

### Configure Firewall (if needed)

If you get connection errors, allow Windows Firewall:

1. Open Windows Defender Firewall
2. Click "Advanced settings"
3. Click "Inbound Rules" → "New Rule"
4. Select "Port" → Next
5. Select "TCP" and enter "8000"
6. Select "Allow the connection"
7. Click Next → Select all profiles → Finish

## 🧪 Test the App

1. **Open the app** on your phone
2. **Login/Signup** using Firebase authentication
3. **Tap "Add Receipt"** button
4. **Choose camera or gallery**
5. **Upload a receipt image**
6. Wait for processing (you'll see the professional loading indicator)
7. **Edit any incorrect data** using the ✏️ edit button
8. **Save to database** 
9. **View saved receipts** by tapping the history icon (🕒) in the app bar

## 🐛 Troubleshooting

### "Connection refused" error
- ✅ Backend running? Check terminal
- ✅ Phone and PC on same WiFi?
- ✅ Firewall allowing port 8000?

### "Network security config" error
- The file already exists at: `android/app/src/main/res/xml/network_security_config.xml`
- If error persists, rebuild: `flutter clean && flutter build apk --release`

### Firebase errors
- Make sure `google-services.json` is in `android/app/`
- Configure Firebase console
- Enable Authentication and Firestore

### App crashes on camera/gallery
- Grant permissions when prompted
- Check camera and storage permissions in phone settings

## 📝 Quick Reference

**Start backend:**
```bash
cd E:\Husna
run.bat
```

**Rebuild APK if needed:**
```bash
cd E:\Husna\flutter_auth_recipt
flutter clean
flutter build apk --release
```

**View APK:**
```
E:\Husna\flutter_auth_recipt\build\app\outputs\apk\release\app-release.apk
```

## 🎉 You're All Set!

Your receipt scanner app is ready to use on your physical Android device with:
- ✅ Camera & gallery upload
- ✅ Professional loading states
- ✅ Edit & save functionality
- ✅ Saved receipts history
- ✅ Beautiful category-based UI

Enjoy using your app! 🚀
