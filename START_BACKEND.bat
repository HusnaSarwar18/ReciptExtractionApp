@echo off
REM Quick Backend Start Script
cd /d "%~dp0"

REM Activate virtual environment if exists
if exist ".venv\Scripts\activate.bat" (
    call .venv\Scripts\activate.bat
)

REM Start backend with uvicorn (Gunicorn doesn't work on Windows)
echo Starting Backend Server...
echo Backend URL: http://localhost:8000
echo API Docs: http://localhost:8000/docs
echo.
echo Note: Using uvicorn (Gunicorn not available on Windows)
echo For production on Linux/Mac, use: gunicorn -c gunicorn_config.py app.main:app
echo.
uvicorn app.main:app --host 0.0.0.0 --port 8000

pause

