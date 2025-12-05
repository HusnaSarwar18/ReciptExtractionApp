@echo off
REM Start Celery worker for background receipt processing

echo Starting Celery Worker...
echo.

cd /d "%~dp0"

REM Check for virtual environment
if exist ".venv\Scripts\activate.bat" (
    call .venv\Scripts\activate.bat
) else if exist "venv\Scripts\activate.bat" (
    call venv\Scripts\activate.bat
)

REM Check if Celery is installed
python -c "import celery" 2>nul
if errorlevel 1 (
    echo [ERROR] Celery not installed. Installing dependencies...
    pip install -r requirements.txt
)

REM Check Redis connection
python -c "import redis; r=redis.Redis.from_url('redis://localhost:6379/0'); r.ping()" 2>nul
if errorlevel 1 (
    echo [WARNING] Redis not available at localhost:6379
    echo [WARNING] Make sure Redis is running or update REDIS_URL environment variable
    echo.
)

REM Start Celery worker
echo Starting Celery worker with 4 concurrent tasks...
echo Press Ctrl+C to stop
echo.

celery -A app.celery_app worker --loglevel=info --concurrency=4

pause

