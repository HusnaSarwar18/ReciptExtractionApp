@echo off
echo ========================================
echo   Testing Docker Backend Setup
echo ========================================
echo.

REM Check if Docker is running
docker --version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Docker is not installed or not running!
    echo Please install Docker Desktop and make sure it's running.
    pause
    exit /b 1
)

echo [OK] Docker is installed
echo.

REM Check if container is running
docker ps --filter "name=receipt_api_backend" --format "{{.Names}}" | findstr /C:"receipt_api_backend" >nul
if errorlevel 1 (
    echo [WARNING] Container is not running. Starting it...
    call docker-start.bat
    if errorlevel 1 (
        echo [ERROR] Failed to start container
        pause
        exit /b 1
    )
    echo.
    echo [INFO] Waiting for container to be ready...
    timeout /t 10 /nobreak >nul
) else (
    echo [OK] Container is running
)

echo.
echo [INFO] Testing health endpoint...
curl -f http://localhost:8000/health >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Health check failed! The backend might not be ready yet.
    echo.
    echo Checking container logs...
    docker logs receipt_api_backend --tail 50
    pause
    exit /b 1
) else (
    echo [OK] Health check passed!
)

echo.
echo [INFO] Testing API docs endpoint...
curl -f http://localhost:8000/docs >nul 2>&1
if errorlevel 1 (
    echo [WARNING] API docs endpoint not accessible
) else (
    echo [OK] API docs accessible at http://localhost:8000/docs
)

echo.
echo ========================================
echo   All tests passed!
echo ========================================
echo.
echo Backend is running and accessible at:
echo   - Health:     http://localhost:8000/health
echo   - API Docs:   http://localhost:8000/docs
echo   - API:        http://localhost:8000/api/receipts/extract
echo.
echo For Flutter app:
echo   - Android Emulator: http://10.0.2.2:8000
echo   - Physical Device: http://192.168.1.18:8000 (update IP if different)
echo.
pause

