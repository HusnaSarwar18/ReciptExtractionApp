@echo off
REM Start full production stack: Backend + Celery Worker + Redis (if local)

echo ========================================
echo Starting Full Production Stack
echo ========================================
echo.

cd /d "%~dp0"

REM Check if Docker is available
docker --version >nul 2>&1
if %errorlevel% == 0 (
    echo [DOCKER] Starting services with Docker Compose...
    docker-compose up -d
    echo.
    echo Services started:
    echo   - Backend API: http://localhost:8000
    echo   - Redis: localhost:6379
    echo   - Celery Worker: Running in container
    echo.
    echo To view logs: docker-compose logs -f
    echo To stop: docker-compose down
    pause
    exit /b 0
)

echo [INFO] Docker not available, starting services manually...
echo.

REM Start Redis (if not running)
tasklist /FI "IMAGENAME eq redis-server.exe" 2>nul | find /I /N "redis-server.exe">nul
if errorlevel 1 (
    echo [INFO] Redis not running. Please start Redis manually or use Docker.
    echo.
) else (
    echo [OK] Redis is running
)

REM Start Celery Worker in new window
echo [INFO] Starting Celery worker...
start "Celery Worker" cmd /k "start-celery-worker.bat"

REM Wait a moment
timeout /t 2 /nobreak >nul

REM Start Backend
echo [INFO] Starting Backend API...
start-production.bat

echo.
echo ========================================
echo Production stack started!
echo ========================================
echo   - Backend API: http://localhost:8000
echo   - Celery Worker: Running in separate window
echo   - Redis: Make sure it's running on localhost:6379
echo.
pause

