# Windows Setup Notes

## ⚠️ Important: Gunicorn on Windows

**Gunicorn does NOT work on Windows** because it requires Unix-specific modules (`fcntl`).

### Solution for Windows:

Use **uvicorn** directly instead of Gunicorn:

```cmd
uvicorn app.main:app --host 0.0.0.0 --port 8000
```

### For Production on Windows:

If you need multiple workers on Windows, you have these options:

1. **Use uvicorn with multiple workers** (limited support):
   ```cmd
   uvicorn app.main:app --host 0.0.0.0 --port 8000 --workers 4
   ```

2. **Use Waitress** (Windows-compatible WSGI server):
   ```cmd
   pip install waitress
   waitress-serve --host=0.0.0.0 --port=8000 app.main:app
   ```

3. **Use Docker** (recommended for production):
   - Docker runs Linux containers, so Gunicorn works
   - Use the provided Dockerfile

4. **Deploy to Linux server** (best for production):
   - Use Gunicorn on Linux/Mac servers
   - Use the provided `start-production.sh` script

### Quick Start Commands:

**Windows (Development/Testing):**
```cmd
cd D:\Husna
.venv\Scripts\activate
uvicorn app.main:app --host 0.0.0.0 --port 8000
```

**Windows (Production with Waitress):**
```cmd
cd D:\Husna
.venv\Scripts\activate
pip install waitress
waitress-serve --host=0.0.0.0 --port=8000 --threads=4 app.main:app
```

**Linux/Mac (Production with Gunicorn):**
```bash
cd /path/to/Husna
source .venv/bin/activate
gunicorn -c gunicorn_config.py app.main:app
```

