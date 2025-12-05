#!/bin/bash

echo "========================================"
echo "  Receipt App - Quick Start Script"
echo "========================================"
echo ""

# Check if .env exists
if [ ! -f ".env" ]; then
    echo "[ERROR] .env file not found!"
    echo ""
    echo "Creating .env file with default values..."
    cat > .env << EOF
DATA_DIR=data

# PostgreSQL connection
PGHOST=localhost
PGPORT=5433
PGDATABASE=ReciptsDataBase
PGUSER=postgres
PGPASSWORD=admin

# Single URL form
DATABASE_URL=postgresql+psycopg://postgres:admin@localhost:5433/ReciptsDataBase
EOF
    echo "[OK] .env file created. Please verify the database credentials."
    echo ""
fi

# Check if virtual environment exists
if [ ! -d ".venv" ]; then
    echo "[INFO] Creating virtual environment..."
    python3 -m venv .venv
    if [ $? -ne 0 ]; then
        echo "[ERROR] Failed to create virtual environment!"
        exit 1
    fi
fi

# Activate virtual environment
echo "[INFO] Activating virtual environment..."
source .venv/bin/activate

# Install/upgrade dependencies
echo "[INFO] Installing dependencies..."
pip install --upgrade pip
pip install -r requirements.txt
if [ $? -ne 0 ]; then
    echo "[ERROR] Failed to install dependencies!"
    exit 1
fi

# Create data directory
mkdir -p data/exports

echo ""
echo "========================================"
echo "  Backend Setup Complete!"
echo "========================================"
echo ""
echo "Starting backend server..."
echo ""
echo "Backend will be available at:"
echo "  - API Docs:   http://localhost:8000/docs"
echo "  - Health:     http://localhost:8000/health"
echo ""
echo "Press Ctrl+C to stop the server"
echo ""

# Start backend
gunicorn -c gunicorn_config.py app.main:app

