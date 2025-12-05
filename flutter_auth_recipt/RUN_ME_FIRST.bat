@echo off
echo ========================================
echo Receipt Parser App - Setup Script
echo ========================================
echo.

echo [1/4] Cleaning previous builds...
call flutter clean
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Flutter clean failed!
    pause
    exit /b 1
)
echo ✓ Clean complete
echo.

echo [2/4] Getting dependencies...
call flutter pub get
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Flutter pub get failed!
    echo.
    echo Try running: flutter pub upgrade
    pause
    exit /b 1
)
echo ✓ Dependencies installed
echo.

echo [3/4] Checking for compilation errors...
call flutter analyze --no-fatal-infos
echo ✓ Analysis complete
echo.

echo [4/4] Building app...
echo.
echo Choose an option:
echo 1. Run on connected device
echo 2. Build APK (Android)
echo 3. Just setup (no build)
echo.
set /p choice="Enter choice (1-3): "

if "%choice%"=="1" (
    echo.
    echo Running app on connected device...
    call flutter run
) else if "%choice%"=="2" (
    echo.
    echo Building APK...
    call flutter build apk --release
    if %ERRORLEVEL% EQ 0 (
        echo.
        echo ✓ APK built successfully!
        echo Location: build\app\outputs\flutter-apk\app-release.apk
    )
) else (
    echo.
    echo ✓ Setup complete! You can now run:
    echo   flutter run     - To run on device
    echo   flutter build apk   - To build APK
)

echo.
echo ========================================
echo Setup Complete!
echo ========================================
echo.
echo Next steps:
echo 1. Read QUICK_START_GUIDE.md
echo 2. Read CHANGES_SUMMARY.md
echo 3. Use TESTING_CHECKLIST.md to verify features
echo.
echo New features added:
echo ✓ Settings Page (with theme, preferences)
echo ✓ Analytics Page (with charts and insights)
echo ✓ Onboarding (3-step tutorial)
echo ✓ Forgot Password functionality
echo ✓ 4-tab navigation
echo ✓ Personalized greetings
echo.
pause
