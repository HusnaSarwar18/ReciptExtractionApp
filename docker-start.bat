@echo off
echo ========================================
echo   Receipt API - Docker Setup (Gunicorn)
echo ========================================
echo.

REM Check if Docker is installed
docker --version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Docker is not installed or not running!
    echo.
    echo Please install Docker Desktop from:
    echo https://www.docker.com/products/docker-desktop
    echo.
    echo After installing, make sure Docker Desktop is running.
    pause
    exit /b 1
)

echo [OK] Docker is installed and running
echo.

REM Check if docker-compose is available
docker compose version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Docker Compose is not available!
    echo Please ensure Docker Desktop includes Docker Compose.
    pause
    exit /b 1
)

echo [OK] Docker Compose is available
echo.

REM Build and start the container
echo [INFO] Building Docker image...
docker compose build

if errorlevel 1 (
    echo [ERROR] Failed to build Docker image!
    pause
    exit /b 1
)

echo.
echo [INFO] Starting backend server with Gunicorn...
echo.
echo Backend will be available at:
echo   - API Docs:   http://localhost:8000/docs
echo   - Health:     http://localhost:8000/health
echo.
echo Press Ctrl+C to stop the server
echo.

REM Start the container
docker compose up

pause

