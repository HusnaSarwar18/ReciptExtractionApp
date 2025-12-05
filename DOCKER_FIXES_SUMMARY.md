# Docker + Gunicorn Fixes Summary

## 🔧 Issues Fixed

### 1. **Gunicorn Configuration**
   - **Problem**: `preload_app=True` can cause issues with FastAPI's async startup events
   - **Fix**: Changed `preload_app = False` in `gunicorn_config.py` to ensure startup events run properly in each worker

### 2. **Dockerfile Improvements**
   - Added `curl` for better health checks
   - Added `PYTHONUNBUFFERED=1` environment variable for better logging
   - Improved health check command to use `curl` instead of Python urllib

### 3. **Database Connection Handling**
   - Added connection timeout (10 seconds)
   - Added retry logic (3 attempts with 2-second delays)
   - Improved error logging with flush statements for Docker logs
   - App now continues to start even if database is temporarily unavailable

### 4. **Startup Event Improvements**
   - Added better logging with `flush=True` to ensure logs appear in Docker
   - Added detailed error messages and traceback printing
   - App won't crash if database connection fails initially

### 5. **Docker Compose**
   - Added `extra_hosts` to ensure `host.docker.internal` works on all platforms
   - Added `PYTHONUNBUFFERED=1` for better log visibility

### 6. **Flutter Configuration**
   - Updated default IP address to `192.168.1.18` (your current IP from ipconfig)
   - Added comments explaining how to update for different network configurations

## 🚀 How to Use

### Start the Backend with Docker:

```cmd
docker-start.bat
```

Or manually:
```cmd
docker compose build
docker compose up
```

### Test the Setup:

```cmd
test-docker.bat
```

This will:
- Check if Docker is running
- Start the container if needed
- Test the health endpoint
- Verify API docs are accessible

### Access the Backend:

- **Health Check**: http://localhost:8000/health
- **API Documentation**: http://localhost:8000/docs
- **API Endpoint**: http://localhost:8000/api/receipts/extract

### For Flutter App:

- **Android Emulator**: `http://10.0.2.2:8000` (auto-detected)
- **iOS Simulator**: `http://localhost:8000` (auto-detected)
- **Physical Device**: `http://192.168.1.18:8000` (update IP if your PC's IP changes)

## 📋 Key Changes Made

### Files Modified:

1. **Dockerfile**
   - Added `curl` package
   - Added `PYTHONUNBUFFERED=1`
   - Improved health check

2. **gunicorn_config.py**
   - Changed `preload_app = False` for better FastAPI compatibility

3. **app/main.py**
   - Enhanced `_init_db()` with retry logic and better error handling
   - Improved startup event logging
   - Added connection timeout

4. **docker-compose.yml**
   - Added `extra_hosts` for cross-platform compatibility
   - Added `PYTHONUNBUFFERED=1`

5. **flutter_auth_recipt/lib/config/api_config.dart**
   - Updated default IP to `192.168.1.18`

### Files Created:

- **test-docker.bat**: Automated testing script for Docker setup

## 🔍 Troubleshooting

### Container won't start:
```cmd
docker compose logs
```
Check the logs for database connection errors or other issues.

### Database connection fails:
- Ensure PostgreSQL is running on your Windows machine
- Verify the port is `5433` (as configured in docker-compose.yml)
- Check that `host.docker.internal` resolves correctly
- Try accessing from container: `docker exec -it receipt_api_backend ping host.docker.internal`

### Health check fails:
```cmd
docker exec -it receipt_api_backend curl http://localhost:8000/health
```

### View real-time logs:
```cmd
docker compose logs -f
```

## ✅ Verification Checklist

- [ ] Docker Desktop is running
- [ ] PostgreSQL is running on port 5433
- [ ] Database `ReciptsDataBase` exists
- [ ] Container builds successfully: `docker compose build`
- [ ] Container starts: `docker compose up`
- [ ] Health endpoint works: `curl http://localhost:8000/health`
- [ ] API docs accessible: http://localhost:8000/docs
- [ ] Flutter app can connect (test with physical device or emulator)

## 🎯 Next Steps

1. **Start the backend**:
   ```cmd
   docker-start.bat
   ```

2. **Verify it's working**:
   ```cmd
   test-docker.bat
   ```

3. **Run your Flutter app** and test the connection

4. **Monitor logs** if issues occur:
   ```cmd
   docker compose logs -f
   ```

## 📝 Notes

- The backend uses **Gunicorn with 4 workers** by default (configurable via `GUNICORN_WORKERS` env var)
- Database connection has **automatic retry** (3 attempts)
- The app will **start even if database is temporarily unavailable** (will retry on first request)
- All logs are **unbuffered** for better visibility in Docker

