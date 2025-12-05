#!/bin/bash
# Start full production stack: Backend + Celery Worker + Redis

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "========================================"
echo "Starting Full Production Stack"
echo "========================================"
echo ""

# Check if Docker is available
if command -v docker &> /dev/null && command -v docker-compose &> /dev/null; then
    echo "[DOCKER] Starting services with Docker Compose..."
    docker-compose up -d
    echo ""
    echo "Services started:"
    echo "  - Backend API: http://localhost:8000"
    echo "  - Redis: localhost:6379"
    echo "  - Celery Worker: Running in container"
    echo ""
    echo "To view logs: docker-compose logs -f"
    echo "To stop: docker-compose down"
    exit 0
fi

echo "[INFO] Docker not available, starting services manually..."
echo ""

# Check if Redis is running
if command -v redis-cli &> /dev/null; then
    if redis-cli ping > /dev/null 2>&1; then
        echo "[OK] Redis is running"
    else
        echo "[WARNING] Redis not responding. Please start Redis manually."
    fi
else
    echo "[INFO] Redis CLI not found. Make sure Redis is running on localhost:6379"
fi

# Start Celery Worker in background
echo "[INFO] Starting Celery worker..."
nohup bash start-celery-worker.sh > celery-worker.log 2>&1 &
CELERY_PID=$!
echo "[OK] Celery worker started (PID: $CELERY_PID)"

# Wait a moment
sleep 2

# Start Backend
echo "[INFO] Starting Backend API..."
bash start-production.sh &
BACKEND_PID=$!
echo "[OK] Backend started (PID: $BACKEND_PID)"

echo ""
echo "========================================"
echo "Production stack started!"
echo "========================================"
echo "  - Backend API: http://localhost:8000"
echo "  - Celery Worker: PID $CELERY_PID"
echo "  - Redis: Make sure it's running on localhost:6379"
echo ""
echo "To stop: kill $CELERY_PID $BACKEND_PID"
echo ""

