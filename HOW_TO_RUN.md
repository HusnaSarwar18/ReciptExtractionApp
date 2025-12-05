# 🚀 How to Run the Project

Complete guide to run the Receipt Extraction application (FastAPI Backend + Flutter Mobile App).

## 📋 Prerequisites

- **Python 3.9+** (for backend)
- **PostgreSQL** (database)
- **Redis** (for Celery queue - optional)
- **Flutter SDK** (for mobile app)
- **Firebase Account** (for authentication)
- **Node.js** (if using Node.js server - optional)

---

## 🔧 Backend Setup (FastAPI)

### Option 1: Quick Start with Docker (Recommended)

1. **Start all services with Docker Compose:**
   ```bash
   docker-compose up -d
   ```
   
   This starts:
   - PostgreSQL database
   - Redis (for Celery)
   - FastAPI backend
   - Celery worker

2. **Check if services are running:**
   ```bash
   docker-compose ps
   ```

3. **View logs:**
   ```bash
   docker-compose logs -f backend
   ```

4. **Stop services:**
   ```bash
   docker-compose down
   ```

### Option 2: Manual Setup (Local Development)

#### Step 1: Install Python Dependencies

```bash
# Create virtual environment
python -m venv .venv

# Activate virtual environment
# On Windows:
.venv\Scripts\activate
# On Linux/Mac:
source .venv/bin/activate

# Install dependencies
pip install -r requirements.txt
```

#### Step 2: Setup PostgreSQL Database

1. **Install PostgreSQL** (if not installed)
   - Windows: Download from https://www.postgresql.org/download/windows/
   - Linux: `sudo apt-get install postgresql postgresql-contrib`
   - Mac: `brew install postgresql`

2. **Create database:**
   ```sql
   CREATE DATABASE reciptdetail;
   ```

3. **Create user (optional):**
   ```sql
   CREATE USER receiptuser WITH PASSWORD 'yourpassword';
   GRANT ALL PRIVILEGES ON DATABASE reciptdetail TO receiptuser;
   ```

#### Step 3: Setup Redis (Optional - for Celery)

1. **Install Redis:**
   - Windows: Download from https://github.com/microsoftarchive/redis/releases
   - Linux: `sudo apt-get install redis-server`
   - Mac: `brew install redis`

2. **Start Redis:**
   ```bash
   # Windows
   redis-server

   # Linux/Mac
   redis-server
   ```

#### Step 4: Configure Environment Variables

Create a `.env` file in the project root:

```env
# Database
DATABASE_URL=postgresql+psycopg://postgres:yourpassword@localhost:5432/reciptdetail

# Data directory for temporary files
DATA_DIR=./data

# Firebase Admin (for user verification)
FIREBASE_PROJECT_ID=your-firebase-project-id
FIREBASE_PRIVATE_KEY_ID=your-private-key-id
FIREBASE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n"
FIREBASE_CLIENT_EMAIL=your-service-account@your-project.iam.gserviceaccount.com
FIREBASE_CLIENT_ID=your-client-id
FIREBASE_AUTH_URI=https://accounts.google.com/o/oauth2/auth
FIREBASE_TOKEN_URI=https://oauth2.googleapis.com/token

# Optional: Celery/Redis (for background processing)
REDIS_URL=redis://localhost:6379/0
USE_CELERY_QUEUE=false

# Optional: Gunicorn settings
GUNICORN_WORKERS=4
GUNICORN_WORKER_CONNECTIONS=1000
DB_POOL_SIZE=20
DB_MAX_OVERFLOW=10
MAX_CONCURRENT_FILES=3
```

#### Step 5: Run the Backend

**Option A: Development Mode (with auto-reload):**
```bash
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

**Option B: Production Mode (with Gunicorn):**
```bash
# Windows
gunicorn app.main:app -c gunicorn_config.py

# Linux/Mac
gunicorn app.main:app -c gunicorn_config.py
```

**Option C: Full Production Stack (with Celery):**
```bash
# Terminal 1: Start Redis
redis-server

# Terminal 2: Start Celery Worker
# Windows:
start-celery-worker.bat
# Linux/Mac:
./start-celery-worker.sh

# Terminal 3: Start Backend
# Windows:
start-production-full.bat
# Linux/Mac:
./start-production-full.sh
```

#### Step 6: Verify Backend is Running

Open browser: http://localhost:8000/docs

You should see the FastAPI Swagger documentation.

---

## 📱 Flutter App Setup

### Step 1: Install Flutter Dependencies

```bash
cd flutter_auth_recipt
flutter pub get
```

### Step 2: Configure Firebase

1. **Create Firebase Project:**
   - Go to https://console.firebase.google.com
   - Create a new project
   - Enable Authentication (Email/Password and Google Sign In)

2. **Add Android App:**
   - Click "Add app" → Android
   - Package name: Check `android/app/build.gradle` for `applicationId`
   - Download `google-services.json`
   - Place it in `android/app/`

3. **Add iOS App (if needed):**
   - Click "Add app" → iOS
   - Download `GoogleService-Info.plist`
   - Place it in `ios/Runner/`

### Step 3: Configure API Endpoint

The app needs to know where your backend is running:

1. **For Android Emulator:**
   - Default: `http://10.0.2.2:8000`
   - Set in Settings → Server URL

2. **For Physical Device:**
   - Use your computer's IP address: `http://192.168.x.x:8000`
   - Find your IP:
     - Windows: `ipconfig` (look for IPv4)
     - Linux/Mac: `ifconfig` or `ip addr`

3. **Update in App:**
   - Open app → Settings → Server URL
   - Enter your backend URL

### Step 4: Run Flutter App

```bash
# List available devices
flutter devices

# Run on connected device/emulator
flutter run

# Run in release mode
flutter run --release

# Run on specific device
flutter run -d <device-id>
```

---

## 🔄 Complete Startup Sequence

### For Development:

**Terminal 1 - Backend:**
```bash
# Activate virtual environment
.venv\Scripts\activate  # Windows
source .venv/bin/activate  # Linux/Mac

# Start backend
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

**Terminal 2 - Redis (if using Celery):**
```bash
redis-server
```

**Terminal 3 - Celery Worker (if using Celery):**
```bash
celery -A app.celery_app worker --loglevel=info
```

**Terminal 4 - Flutter App:**
```bash
cd flutter_auth_recipt
flutter run
```

### For Production:

**Using Docker Compose:**
```bash
docker-compose up -d
```

**Or using scripts:**
```bash
# Windows
start-production-full.bat

# Linux/Mac
./start-production-full.sh
```

---

## 🧪 Testing the Setup

### 1. Test Backend API

```bash
# Health check
curl http://localhost:8000/health

# Should return:
# {"status":"ok","time":"2024-..."}
```

### 2. Test Flutter App

1. Launch the app
2. Sign up or sign in
3. Go to Settings → Server URL
4. Verify the URL is correct
5. Try uploading a receipt image

---

## 🐛 Troubleshooting

### Backend Issues

**Database Connection Error:**
- Check PostgreSQL is running: `pg_isready`
- Verify `DATABASE_URL` in `.env`
- Check database exists: `psql -l`

**Port Already in Use:**
- Change port: `uvicorn app.main:app --port 8001`
- Or kill process using port 8000

**Redis Connection Error:**
- Check Redis is running: `redis-cli ping`
- Should return: `PONG`

**Celery Worker Not Starting:**
- Check Redis is running
- Verify `REDIS_URL` in `.env`
- Check Celery logs

### Flutter Issues

**Build Errors:**
```bash
flutter clean
flutter pub get
flutter run
```

**Firebase Not Working:**
- Verify `google-services.json` is in `android/app/`
- Check Firebase project settings
- Rebuild app: `flutter run`

**Can't Connect to Backend:**
- Check backend is running: http://localhost:8000/health
- Verify Server URL in app settings
- For physical device, use computer's IP, not `localhost`
- Check firewall settings

**Image Upload Fails:**
- Check backend logs
- Verify file size limits
- Check network connection

---

## 📊 Monitoring

### Backend Logs

```bash
# Docker
docker-compose logs -f backend

# Manual
# Logs appear in terminal where uvicorn/gunicorn is running
```

### Database

```bash
# Connect to PostgreSQL
psql -U postgres -d reciptdetail

# View tables
\dt

# View receipts
SELECT * FROM receipts LIMIT 10;
```

### Redis

```bash
# Connect to Redis
redis-cli

# Check keys
KEYS *

# Monitor commands
MONITOR
```

---

## 🎯 Quick Reference

| Service | Default Port | URL |
|---------|-------------|-----|
| FastAPI Backend | 8000 | http://localhost:8000 |
| PostgreSQL | 5432 | localhost:5432 |
| Redis | 6379 | localhost:6379 |
| Flutter App | - | Device/Emulator |

---

## ✅ Checklist

Before running, ensure:

- [ ] Python 3.9+ installed
- [ ] PostgreSQL installed and running
- [ ] Database created
- [ ] `.env` file configured
- [ ] Python dependencies installed (`pip install -r requirements.txt`)
- [ ] Redis installed (if using Celery)
- [ ] Flutter SDK installed
- [ ] Firebase project created
- [ ] `google-services.json` added to Android app
- [ ] Backend running on port 8000
- [ ] Flutter app configured with correct Server URL

---

## 🚀 Next Steps

1. **Start Backend:** `uvicorn app.main:app --reload`
2. **Start Flutter:** `flutter run`
3. **Test Upload:** Upload a receipt image
4. **Check Results:** View extracted data in app

For production deployment, see `DEPLOYMENT_GUIDE_FULL.md`

