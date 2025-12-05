@echo off
REM Quick Frontend Start Script
cd /d "%~dp0\flutter_auth_recipt"

echo Starting Flutter App...
echo.
flutter pub get
echo.
echo Available devices:
flutter devices
echo.
echo Starting app...
flutter run

pause

