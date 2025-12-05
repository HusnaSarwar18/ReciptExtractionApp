# Gunicorn on Windows using WSL (Windows Subsystem for Linux)

## Prerequisites

1. **Install WSL 2** (if not already installed):
   ```powershell
   wsl --install
   ```
   Or update existing WSL:
   ```powershell
   wsl --update
   ```

2. **Install Ubuntu** (or your preferred Linux distribution):
   ```powershell
   wsl --install -d Ubuntu
   ```

3. **Restart your computer** after WSL installation

## Setup Steps

### 1. Open WSL Terminal

Open Ubuntu (or your Linux distro) from Start Menu or run:
```powershell
wsl
```

### 2. Navigate to Your Project

In WSL, your Windows drives are mounted at `/mnt/`:
```bash
cd /mnt/d/Husna
```

### 3. Install Python and Dependencies

```bash
# Update package list
sudo apt update

# Install Python 3.11 and pip
sudo apt install -y python3.11 python3.11-venv python3-pip

# Create virtual environment
python3.11 -m venv .venv

# Activate virtual environment
source .venv/bin/activate

# Install dependencies
pip install --upgrade pip
pip install -r requirements.txt
```

### 4. Create .env File

```bash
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
```

**Note:** If PostgreSQL is running on Windows, use `host.docker.internal` or your Windows IP address instead of `localhost`.

### 5. Start Backend with Gunicorn

```bash
# Make sure you're in the project directory
cd /mnt/d/Husna

# Activate virtual environment
source .venv/bin/activate

# Start with Gunicorn
gunicorn -c gunicorn_config.py app.main:app
```

Or use the provided script:
```bash
chmod +x start-production.sh
./start-production.sh
```

## Access from Windows

The server running in WSL will be accessible from Windows at:
- `http://localhost:8000`
- `http://localhost:8000/docs`

## PostgreSQL Connection from WSL

If PostgreSQL is running on Windows:

1. **Find Windows IP address:**
   ```bash
   # In WSL, get Windows host IP
   cat /etc/resolv.conf | grep nameserver | awk '{print $2}'
   ```

2. **Update .env file:**
   ```bash
   # Replace localhost with Windows IP
   # Example: PGHOST=172.20.10.2
   ```

Or use `host.docker.internal` if available.

## Quick Start Script for WSL

Create `start-wsl.sh`:
```bash
#!/bin/bash
cd /mnt/d/Husna
source .venv/bin/activate
gunicorn -c gunicorn_config.py app.main:app
```

Make it executable:
```bash
chmod +x start-wsl.sh
./start-wsl.sh
```

