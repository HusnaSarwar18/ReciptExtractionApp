# Database Initialization Fix Summary

## 🐛 Bug Found

The error "Database not initialized" was caused by a Python `UnboundLocalError`:

```
UnboundLocalError: cannot access local variable 'host' where it is not associated with a value
```

### Root Cause:
When `DATABASE_URL` environment variable is set (as in `docker-compose.yml`), the code tried to use `host`, `port`, and `dbname` variables that were never defined, causing the database initialization to fail silently.

## ✅ Fixes Applied

### 1. **Fixed Variable Scope Issue**
   - When `DATABASE_URL` is provided, now extracts connection info from the URL for logging
   - Properly handles both cases: when `DATABASE_URL` is set and when individual env vars are used

### 2. **Added Retry Logic**
   - If database initialization fails at startup, it will retry on first request
   - Better error messages that include connection details

### 3. **Improved Error Messages**
   - Changed from generic "Database not initialized" to detailed messages
   - Includes PostgreSQL host and port in error messages
   - Changed status code from 500 to 503 (Service Unavailable) for database connection errors

## 🔧 Changes Made

### `app/main.py`:

1. **Fixed `_init_db()` function:**
   - Now properly extracts connection info from `DATABASE_URL` when provided
   - Handles both `DATABASE_URL` and individual env vars correctly

2. **Updated `_upsert_user_async()`:**
   - Added retry logic if database wasn't initialized at startup
   - Better error messages with connection details

3. **Updated `_insert_receipt_async()`:**
   - Added same retry logic
   - Better error messages

## 🚀 Next Steps

1. **Rebuild Docker container:**
   ```cmd
   docker compose build
   docker compose up
   ```

2. **Check logs to verify database connection:**
   ```cmd
   docker compose logs backend -f
   ```

3. **Test the upload:**
   - Try uploading a receipt from Flutter app
   - Should now work if PostgreSQL is running

## 📋 Verification

After rebuilding, check Docker logs for:
- `[DB] Attempting to connect to database at host.docker.internal:5433/ReciptsDataBase (from DATABASE_URL)`
- `[DB] Database connection test successful!`
- `[STARTUP] Database initialization successful!`

If you still see errors, check:
1. PostgreSQL is running on your Windows machine
2. Port 5433 is correct (as configured in docker-compose.yml)
3. Database `ReciptsDataBase` exists
4. Credentials are correct (postgres/admin)

## ⚠️ Important Notes

- The database must be running **on your Windows machine** (not in Docker)
- Docker container connects to it via `host.docker.internal:5433`
- Make sure PostgreSQL is listening on all interfaces or at least allows connections from Docker

