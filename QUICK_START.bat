@echo off
echo ========================================
echo   Receipt App - Quick Start Script
echo ========================================
echo.

REM Check if .env exists
if not exist ".env" (
    echo [ERROR] .env file not found!
    echo.
    echo Creating .env file with default values...
    (
        echo DATA_DIR=data
        echo.
        echo # PostgreSQL connection
        echo PGHOST=localhost
        echo PGPORT=5433
        echo PGDATABASE=ReciptsDataBase
        echo PGUSER=postgres
        echo PGPASSWORD=admin
        echo.
        echo # Single URL form
        echo DATABASE_URL=postgresql+psycopg://postgres:admin@localhost:5433/ReciptsDataBase
    ) > .env
    echo [OK] .env file created. Please verify the database credentials.
    echo.
)

REM Check if virtual environment exists
if not exist ".venv" (
    echo [INFO] Creating virtual environment...
    python -m venv .venv
    if errorlevel 1 (
        echo [ERROR] Failed to create virtual environment!
        pause
        exit /b 1
    )
)

REM Activate virtual environment
echo [INFO] Activating virtual environment...
call .venv\Scripts\activate.bat

REM Install/upgrade dependencies
echo [INFO] Installing dependencies...
python -m pip install --upgrade pip
pip install -r requirements.txt
if errorlevel 1 (
    echo [ERROR] Failed to install dependencies!
    pause
    exit /b 1
)

REM Create data directory
if not exist "data" mkdir data
if not exist "data\exports" mkdir data\exports

echo.
echo ========================================
echo   Backend Setup Complete!
echo ========================================
echo.
echo Starting backend server...
echo.
echo Backend will be available at:
echo   - API Docs:   http://localhost:8000/docs
echo   - Health:     http://localhost:8000/health
echo.
echo Press Ctrl+C to stop the server
echo.

REM Start backend with uvicorn (Gunicorn doesn't work on Windows)
REM Note: Gunicorn requires Unix and doesn't work on Windows
echo [*] Using uvicorn (Gunicorn not available on Windows)
echo [*] For production on Linux/Mac, use: gunicorn -c gunicorn_config.py app.main:app
echo.
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000

pause

