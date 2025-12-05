# Fix Google Sign-In Error (Error Code 8)

## Problem
Google Sign-In is failing with error code 8 (DEVELOPER_ERROR) because it's not properly configured in Firebase Console.

## Solution - Configure Google Sign-In in Firebase

### Step 1: Get Your SHA-1 Fingerprint
Your debug SHA-1 fingerprint is:
```
7B:A8:31:D8:96:8A:79:F3:71:7B:93:41:C9:FE:E3:E2:7E:EE:5A:90
```

### Step 2: Add SHA-1 to Firebase Console

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project: **recipt-f75e7**
3. Click on the ⚙️ **Settings** icon → **Project settings**
4. Scroll down to **Your apps** section
5. Find your Android app: `com.example.flutter_auth_recipt`
6. Click **Add fingerprint**
7. Paste your SHA-1: `7B:A8:31:D8:96:8A:79:F3:71:7B:93:41:C9:FE:E3:E2:7E:EE:5A:90`
8. Click **Save**

### Step 3: Enable Google Sign-In in Authentication

1. In Firebase Console, go to **Authentication** → **Sign-in method**
2. Find **Google** in the list
3. Click on it
4. Toggle **Enable** to ON
5. Enter your **Support email** (your email address)
6. Click **Save**

### Step 4: Download Updated google-services.json

1. Still in **Project settings** → **Your apps**
2. Find your Android app
3. Click **Download google-services.json**
4. Replace the existing file at:
   ```
   android/app/google-services.json
   ```

### Step 5: Rebuild the App

```bash
flutter clean
flutter pub get
flutter run
```

## Alternative: Use Email/Password Authentication

If you don't want to configure Google Sign-In right now, you can simply use the email/password authentication, which should work without any additional configuration.

## Verify Google Sign-In is Configured

After updating `google-services.json`, open it and check that the `oauth_client` array is no longer empty:

```json
"oauth_client": [
  {
    "client_id": "YOUR_CLIENT_ID.apps.googleusercontent.com",
    ...
  }
]
```

## Troubleshooting

### Still getting error code 8?
- Make sure you **saved** the SHA-1 fingerprint in Firebase Console
- Wait a few minutes after adding SHA-1 (Firebase needs time to propagate)
- Make sure you downloaded the **new** google-services.json after adding SHA-1
- Try `flutter clean` and rebuild

### Need Release SHA-1?
For production builds, you'll also need to add your release keystore SHA-1:
```bash
keytool -list -v -keystore YOUR_RELEASE_KEYSTORE.jks -alias YOUR_ALIAS
```

