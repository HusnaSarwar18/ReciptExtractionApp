# Running Gunicorn on Windows - Complete Guide

## ⚠️ Important: Gunicorn doesn't work natively on Windows

Gunicorn requires Unix-specific modules (`fcntl`) that don't exist on Windows. However, you have **two reliable options** to run Gunicorn on Windows:

---

## Option 1: Docker (Recommended - Easiest) 🐳

Docker runs Linux containers on Windows, allowing Gunicorn to work perfectly.

### Prerequisites:
1. **Install Docker Desktop**: https://www.docker.com/products/docker-desktop
2. **Start Docker Desktop** (make sure it's running)

### Quick Start:

```cmd
# Build and start the container
docker-start.bat
```

### Manual Steps:

```cmd
# Build the image
docker compose build

# Start the server
docker compose up

# Stop the server
docker compose down
```

### What happens:
- Docker builds a Linux container with your app
- Gunicorn runs inside the Linux container
- Port 8000 is exposed to Windows
- Access at: `http://localhost:8000`

### Database Connection:
The Docker container connects to PostgreSQL on Windows using `host.docker.internal`:
- `PGHOST=host.docker.internal` (instead of `localhost`)
- This allows the Linux container to access Windows services

---

## Option 2: WSL (Windows Subsystem for Linux) 🐧

WSL provides a Linux environment on Windows.

### Prerequisites:
1. **Install WSL 2**:
   ```powershell
   wsl --install
   ```

2. **Install Ubuntu**:
   ```powershell
   wsl --install -d Ubuntu
   ```

3. **Restart your computer**

### Quick Start:

1. **Open Ubuntu** from Start Menu

2. **Navigate to your project**:
   ```bash
   cd /mnt/d/Husna
   ```

3. **Setup Python environment**:
   ```bash
   # Install Python 3.11
   sudo apt update
   sudo apt install -y python3.11 python3.11-venv python3-pip
   
   # Create virtual environment
   python3.11 -m venv .venv
   source .venv/bin/activate
   
   # Install dependencies
   pip install --upgrade pip
   pip install -r requirements.txt
   ```

4. **Create .env file**:
   ```bash
   cat > .env << EOF
   DATA_DIR=data
   PGHOST=localhost
   PGPORT=5433
   PGDATABASE=ReciptsDataBase
   PGUSER=postgres
   PGPASSWORD=admin
   DATABASE_URL=postgresql+psycopg://postgres:admin@localhost:5433/ReciptsDataBase
   EOF
   ```

5. **Start with Gunicorn**:
   ```bash
   gunicorn -c gunicorn_config.py app.main:app
   ```

### Access from Windows:
- Server running in WSL is accessible at: `http://localhost:8000`
- Works seamlessly with Windows applications

---

## Comparison

| Feature | Docker | WSL |
|---------|--------|-----|
| **Setup Complexity** | Easy | Medium |
| **Isolation** | Complete | Shared filesystem |
| **Performance** | Good | Excellent |
| **Resource Usage** | Higher | Lower |
| **Best For** | Production-like environment | Development |

---

## Quick Commands Reference

### Docker:
```cmd
# Start
docker-start.bat

# Stop
docker-stop.bat

# View logs
docker compose logs -f

# Rebuild
docker compose build --no-cache
```

### WSL:
```bash
# Start
cd /mnt/d/Husna
source .venv/bin/activate
gunicorn -c gunicorn_config.py app.main:app

# Or use script
./start-production.sh
```

---

## Troubleshooting

### Docker Issues:

**Docker not starting:**
- Make sure Docker Desktop is running
- Check Windows features: WSL 2 and Virtual Machine Platform enabled

**Port already in use:**
```cmd
# Find process using port 8000
netstat -ano | findstr :8000

# Kill the process (replace PID)
taskkill /PID <PID> /F
```

**Database connection error:**
- Use `host.docker.internal` instead of `localhost` in Docker
- Make sure PostgreSQL allows connections from Docker

### WSL Issues:

**PostgreSQL not accessible:**
- If PostgreSQL is on Windows, use Windows IP address
- Get Windows IP: `cat /etc/resolv.conf | grep nameserver | awk '{print $2}'`

**Permission errors:**
- Files in `/mnt/d/` may have permission issues
- Consider copying project to WSL filesystem: `/home/username/Husna`

---

## Recommendation

**For Development:** Use WSL (faster, better integration)

**For Production/Testing:** Use Docker (isolated, production-like)

Both options give you **true Gunicorn** with multiple workers and all production features!

