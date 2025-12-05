#!/bin/bash
# Production server startup script with Gunicorn

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "Starting Receipt Extraction API Server (Production Mode)..."
echo ""
echo "Server will be available at:"
echo "  - API Docs:   http://localhost:8000/docs"
echo "  - Health:     http://localhost:8000/health"
echo ""
echo "Using Gunicorn with multiple workers for high concurrency"
echo ""

# Prefer venv Python if present
if [ -f ".venv/bin/python" ]; then
    PY=".venv/bin/python"
elif [ -f ".venv/Scripts/python.exe" ]; then
    PY=".venv/Scripts/python.exe"
else
    echo "[i] Virtualenv not found, using system Python..."
    PY="python3"
fi

# Ensure data directory exists
mkdir -p data
export DATA_DIR="$SCRIPT_DIR/data"

# Check if gunicorn is installed
if ! "$PY" -c "import gunicorn" 2>/dev/null; then
    echo "[i] Installing requirements..."
    "$PY" -m pip install --upgrade pip
    if [ -f "requirements.txt" ]; then
        "$PY" -m pip install -r requirements.txt
    else
        "$PY" -m pip install gunicorn uvicorn[standard] fastapi python-multipart docling[vision] pandas openpyxl tqdm dateparser python-dotenv slowapi asyncpg
    fi
fi

# Launch server with Gunicorn
echo "[*] Launching: gunicorn -c gunicorn_config.py app.main:app"
echo "[*] Workers: Auto-detected based on CPU cores"
echo "[*] Press Ctrl+C to stop the server"
echo ""

"$PY" -m gunicorn -c gunicorn_config.py app.main:app

