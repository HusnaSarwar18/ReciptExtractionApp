@echo off
cd /d "%~dp0"
call .venv\Scripts\activate.bat
echo Testing backend...
python -c "from app.main import app; print('Import OK')" 2>&1
if errorlevel 1 (
    echo ERROR: Import failed
    pause
    exit /b 1
)
echo Starting server...
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000
pause

