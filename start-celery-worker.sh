#!/bin/bash
# Start Celery worker for background receipt processing

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "Starting Celery Worker..."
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

# Check if Celery is installed
if ! "$PY" -c "import celery" 2>/dev/null; then
    echo "[i] Installing requirements..."
    "$PY" -m pip install --upgrade pip
    if [ -f "requirements.txt" ]; then
        "$PY" -m pip install -r requirements.txt
    fi
fi

# Check Redis connection
if ! "$PY" -c "import redis; r=redis.Redis.from_url('redis://localhost:6379/0'); r.ping()" 2>/dev/null; then
    echo "[WARNING] Redis not available at localhost:6379"
    echo "[WARNING] Make sure Redis is running or update REDIS_URL environment variable"
    echo ""
fi

# Start Celery worker
echo "Starting Celery worker with 4 concurrent tasks..."
echo "Press Ctrl+C to stop"
echo ""

"$PY" -m celery -A app.celery_app worker --loglevel=info --concurrency=4

