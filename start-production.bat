@echo off
setlocal ENABLEDELAYEDEXPANSION

REM === Production server startup script with Gunicorn ===
set "SCRIPT_DIR=%~dp0"
pushd "%SCRIPT_DIR%"

echo Starting Receipt Extraction API Server (Production Mode)...
echo.
echo Server will be available at:
echo   - API Docs:   http://localhost:8000/docs
echo   - Health:     http://localhost:8000/health
echo.
echo Using Gunicorn with multiple workers for high concurrency
echo.

REM === Prefer venv Python if present ===
set "PY=%SCRIPT_DIR%.venv\Scripts\python.exe"
if not exist "%PY%" (
  echo [i] Virtualenv not found at .venv\Scripts\python.exe
  echo     Falling back to system Python on PATH...
  set "PY=python"
)

REM === Ensure UTF-8 and data directory ===
set "PYTHONUTF8=1"
if not exist "data" mkdir "data"
set "DATA_DIR=%SCRIPT_DIR%data"

REM === Check that 'gunicorn' is available; if not, install deps ===
"%PY%" - <<EOF 1>nul 2>nul
import sys
import importlib
sys.exit(0 if importlib.util.find_spec("gunicorn") else 1)
EOF
if errorlevel 1 (
  echo [i] Installing requirements into the current interpreter...
  "%PY%" -m pip install --upgrade pip
  if exist "requirements.txt" (
    "%PY%" -m pip install -r requirements.txt
  ) else (
    "%PY%" -m pip install gunicorn uvicorn[standard] fastapi python-multipart docling[vision] pandas openpyxl tqdm dateparser python-dotenv slowapi asyncpg
  )
)

REM === Launch server ===
REM Note: Gunicorn doesn't work on Windows, so we use uvicorn instead
REM For production on Linux/Mac, use: gunicorn -c gunicorn_config.py app.main:app
echo [*] Launching: uvicorn app.main:app --host 0.0.0.0 --port 8000
echo [*] Note: Using uvicorn (Gunicorn not available on Windows)
echo [*] Press Ctrl+C to stop the server
echo.

"%PY%" -m uvicorn app.main:app --host 0.0.0.0 --port 8000

popd
echo.
pause
endlocal

