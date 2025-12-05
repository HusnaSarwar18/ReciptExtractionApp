# Build Instructions

## Quick Build

The asset folder error has been fixed! Now you can build:

```bash
flutter build apk --release
```

## What Was Fixed

The error occurred because `pubspec.yaml` referenced asset folders that didn't exist:
- `assets/animations/`
- `assets/images/`

### Solution Applied:
1. ✅ Created the asset folders
2. ✅ Added `.gitkeep` files so folders aren't empty
3. ✅ Commented out asset references in pubspec.yaml (since we're not using assets yet)

## Build Commands

### Release APK (Recommended)
```bash
flutter build apk --release
```
Output: `build/app/outputs/flutter-apk/app-release.apk`

### Debug APK (For Testing)
```bash
flutter build apk --debug
```

### Split APKs by Architecture (Smaller Size)
```bash
flutter build apk --split-per-abi
```
Creates separate APKs for:
- arm64-v8a (64-bit ARM)
- armeabi-v7a (32-bit ARM)
- x86_64 (64-bit Intel)

### Run on Connected Device
```bash
flutter run --release
```

## Build Optimization

### Reduce APK Size:
```bash
flutter build apk --release --split-per-abi --target-platform android-arm64
```

### Enable Proguard (Shrinks Code):
Add to `android/app/build.gradle`:
```gradle
buildTypes {
    release {
        minifyEnabled true
        shrinkResources true
        proguardFiles getDefaultProguardFile('proguard-android.txt'), 'proguard-rules.pro'
    }
}
```

## Troubleshooting

### Error: "Gradle build failed"
```bash
cd android
./gradlew clean
cd ..
flutter clean
flutter pub get
flutter build apk --release
```

### Error: "Asset not found"
Make sure these folders exist:
- `assets/animations/`
- `assets/images/`

Or comment out in `pubspec.yaml`:
```yaml
# assets:
#   - assets/animations/
#   - assets/images/
```

### Error: "Firebase not configured"
1. Make sure `google-services.json` exists in `android/app/`
2. Check Firebase is initialized in `lib/main.dart`

### Error: "SDK version mismatch"
Update `android/app/build.gradle`:
```gradle
android {
    compileSdkVersion 34
    defaultConfig {
        minSdkVersion 21
        targetSdkVersion 34
    }
}
```

## After Building

### Find Your APK:
```
build/app/outputs/flutter-apk/app-release.apk
```

### Install on Device:
```bash
adb install build/app/outputs/flutter-apk/app-release.apk
```

### Check APK Size:
```bash
ls -lh build/app/outputs/flutter-apk/
```

## Expected Build Output

```
✓ Built build/app/outputs/flutter-apk/app-release.apk (XX.X MB)
```

Typical size: 15-25 MB (depending on dependencies)

## Using Assets in Future

When you want to add Lottie animations or images:

1. Uncomment in `pubspec.yaml`:
```yaml
assets:
  - assets/animations/
  - assets/images/
```

2. Add your files:
```
assets/
  animations/
    loading.json
    success.json
  images/
    logo.png
    onboarding_1.png
```

3. Use in code:
```dart
// Lottie animation
Lottie.asset('assets/animations/loading.json')

// Image
Image.asset('assets/images/logo.png')
```

4. Rebuild:
```bash
flutter pub get
flutter build apk --release
```

## Build for Production

Before releasing to users:

1. **Update Version** in `pubspec.yaml`:
```yaml
version: 1.0.1+2  # version+buildNumber
```

2. **Sign the APK** (for Play Store):
Create `android/key.properties`:
```
storePassword=<password>
keyPassword=<password>
keyAlias=upload
storeFile=<path-to-keystore>
```

Update `android/app/build.gradle`:
```gradle
signingConfigs {
    release {
        keyAlias keystoreProperties['keyAlias']
        keyPassword keystoreProperties['keyPassword']
        storeFile file(keystoreProperties['storeFile'])
        storePassword keystoreProperties['storePassword']
    }
}
buildTypes {
    release {
        signingConfig signingConfigs.release
    }
}
```

3. **Build Release APK**:
```bash
flutter build apk --release
```

4. **Test on Device**:
```bash
flutter install
```

5. **Upload to Play Store**

## Success!

Your app is now ready to build! 🎉

```bash
flutter build apk --release
```

Should complete without errors.
