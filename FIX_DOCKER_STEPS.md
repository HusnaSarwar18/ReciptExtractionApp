# Fix Docker Build - Step by Step Guide

## Current Issue
Docker build is failing due to pip hash verification errors.

## Solution Steps

### Step 1: Free Port 8000 (if needed)
```cmd
check-port.bat
```

### Step 2: Clean Docker (if previous build failed)
```cmd
docker compose down
docker system prune -f
```

### Step 3: Rebuild and Start
```cmd
docker-start.bat
```

## Alternative: Manual Docker Commands

If the batch file doesn't work, try manually:

```cmd
# 1. Build the image
docker compose build --no-cache

# 2. Start the container
docker compose up
```

## If Still Failing

### Option A: Check Docker Logs
```cmd
docker compose logs
```

### Option B: Build with Verbose Output
```cmd
docker compose build --progress=plain
```

### Option C: Test Docker Installation
```cmd
docker run hello-world
```

If this fails, Docker Desktop might not be running properly.

## Success Indicators

When it works, you should see:
- ✅ `Successfully built` message
- ✅ `Starting Receipt Extraction API with X workers`
- ✅ Server accessible at `http://localhost:8000`

