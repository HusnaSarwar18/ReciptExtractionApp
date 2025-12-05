# Complete Setup & Run Commands

## 📋 Prerequisites

1. **Python 3.11+** installed
2. **PostgreSQL** running on port 5433
3. **Flutter SDK** installed
4. **Node.js** (for Flutter web dependencies)

---

## 🗄️ Step 1: Database Setup

### Ensure PostgreSQL is Running:
```bash
# Check if PostgreSQL is running
# Windows: Check Services
# Linux/Mac: sudo systemctl status postgresql
```

### Create Database (if not exists):
```sql
-- Connect to PostgreSQL
psql -U postgres -p 5433

-- Create database
CREATE DATABASE "ReciptsDataBase";

-- Exit
\q
```

---

## 🔧 Step 2: Backend Setup & Run

### Option A: Using Production Script (Recommended for Production)

#### Windows:
```cmd
cd D:\Husna
start-production.bat
```

#### Linux/Mac:
```bash
cd /path/to/Husna
chmod +x start-production.sh
./start-production.sh
```

### Option B: Manual Setup (Step by Step)

#### 1. Create Virtual Environment (if not exists):
```cmd
# Windows
cd D:\Husna
python -m venv .venv
.venv\Scripts\activate

# Linux/Mac
cd /path/to/Husna
python3 -m venv .venv
source .venv/bin/activate
```

#### 2. Install Dependencies:
```bash
pip install --upgrade pip
pip install -r requirements.txt
```

#### 3. Create `.env` File:
Create a file named `.env` in `D:\Husna` with:
```env
DATA_DIR=data

# PostgreSQL connection
PGHOST=localhost
PGPORT=5433
PGDATABASE=ReciptsDataBase
PGUSER=postgres
PGPASSWORD=admin

# Single URL form (preferred by the app)
DATABASE_URL=postgresql+psycopg://postgres:admin@localhost:5433/ReciptsDataBase
```

#### 4. Run Backend:

**Production Mode (Gunicorn - Multiple Workers):**
```bash
gunicorn -c gunicorn_config.py app.main:app
```

**Development Mode (Uvicorn - Single Worker, Auto-reload):**
```bash
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

### Verify Backend is Running:
- Open browser: `http://localhost:8000/docs`
- Health check: `http://localhost:8000/health`

---

## 📱 Step 3: Frontend Setup & Run

### 1. Navigate to Flutter Project:
```cmd
# Windows
cd D:\Husna\flutter_auth_recipt

# Linux/Mac
cd /path/to/Husna/flutter_auth_recipt
```

### 2. Get Flutter Dependencies:
```bash
flutter pub get
```

### 3. Update API Configuration:

Edit `lib/config/api_config.dart` and set your backend URL:

**For Physical Device:**
```dart
static const String baseUrl = 'http://YOUR_PC_IP:8000';
// Example: 'http://192.168.1.8:8000'
```

**For Android Emulator:**
```dart
static const String baseUrl = 'http://10.0.2.2:8000';
```

**For iOS Simulator:**
```dart
static const String baseUrl = 'http://localhost:8000';
```

**To find your PC IP address:**
```cmd
# Windows
ipconfig
# Look for IPv4 Address (e.g., 192.168.1.8)

# Linux/Mac
ifconfig
# or
ip addr
```

### 4. Run Flutter App:

**Android:**
```bash
flutter run
# or specify device
flutter run -d <device-id>
```

**iOS (Mac only):**
```bash
flutter run
```

**Web:**
```bash
flutter run -d chrome
```

**List available devices:**
```bash
flutter devices
```

---

## 🚀 Quick Start Commands (All-in-One)

### Windows - Backend:
```cmd
cd D:\Husna
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
# Create .env file with your database config
gunicorn -c gunicorn_config.py app.main:app
```

### Windows - Frontend:
```cmd
cd D:\Husna\flutter_auth_recipt
flutter pub get
flutter run
```

### Linux/Mac - Backend:
```bash
cd /path/to/Husna
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
# Create .env file with your database config
gunicorn -c gunicorn_config.py app.main:app
```

### Linux/Mac - Frontend:
```bash
cd /path/to/Husna/flutter_auth_recipt
flutter pub get
flutter run
```

---

## 🔍 Troubleshooting

### Backend Issues:

**Port Already in Use:**
```bash
# Windows
netstat -ano | findstr :8000
taskkill /PID <PID> /F

# Linux/Mac
lsof -i :8000
kill -9 <PID>
```

**Database Connection Error:**
- Verify PostgreSQL is running
- Check database credentials in `.env`
- Ensure database `ReciptsDataBase` exists
- Check port 5433 is correct

**Module Not Found:**
```bash
pip install -r requirements.txt
```

### Frontend Issues:

**API Connection Error:**
- Verify backend is running on `http://localhost:8000`
- Check `api_config.dart` has correct IP address
- For physical device, ensure PC and phone are on same network
- Check Windows Firewall allows port 8000

**Flutter Dependencies:**
```bash
flutter clean
flutter pub get
flutter pub upgrade
```

**Build Errors:**
```bash
flutter clean
cd android
./gradlew clean
cd ..
flutter pub get
flutter run
```

---

## 📝 Environment Variables Summary

Create `.env` file in `D:\Husna`:
```env
DATA_DIR=data
PGHOST=localhost
PGPORT=5433
PGDATABASE=ReciptsDataBase
PGUSER=postgres
PGPASSWORD=admin
DATABASE_URL=postgresql+psycopg://postgres:admin@localhost:5433/ReciptsDataBase
```

---

## ✅ Verification Checklist

- [ ] PostgreSQL is running on port 5433
- [ ] Database `ReciptsDataBase` exists
- [ ] `.env` file created with correct credentials
- [ ] Backend dependencies installed (`pip install -r requirements.txt`)
- [ ] Backend running on `http://localhost:8000`
- [ ] Backend health check works: `http://localhost:8000/health`
- [ ] Flutter dependencies installed (`flutter pub get`)
- [ ] `api_config.dart` updated with correct backend URL
- [ ] Flutter app runs successfully

---

## 🎯 Quick Reference

**Backend URL:** `http://localhost:8000` (or your PC IP for physical devices)

**API Docs:** `http://localhost:8000/docs`

**Health Check:** `http://localhost:8000/health`

**Database:** PostgreSQL on `localhost:5433`

**Database Name:** `ReciptsDataBase`

