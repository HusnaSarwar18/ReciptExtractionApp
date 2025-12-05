# Production Deployment Guide

## Quick Start

### 1. Install Dependencies

```bash
pip install -r requirements.txt
```

### 2. Configure Environment Variables

Create a `.env` file or set environment variables:

```bash
# Database Configuration
DATABASE_URL=postgresql+psycopg://user:password@host:port/database
# OR use individual variables:
PGHOST=localhost
PGPORT=5432
PGDATABASE=reciptdetail
PGUSER=postgres
PGPASSWORD=your_password

# Database Connection Pool (Optional - defaults shown)
DB_POOL_SIZE=20
DB_MAX_OVERFLOW=10
DB_POOL_RECYCLE=3600

# Gunicorn Configuration (Optional - defaults shown)
GUNICORN_WORKERS=4
GUNICORN_BIND=0.0.0.0:8000
GUNICORN_TIMEOUT=120

# File Processing (Optional - defaults shown)
MAX_CONCURRENT_FILES=5
```

### 3. Start Production Server

#### Windows:
```bash
start-production.bat
```

#### Linux/Mac:
```bash
chmod +x start-production.sh
./start-production.sh
```

#### Manual Gunicorn:
```bash
gunicorn -c gunicorn_config.py app.main:app
```

## Docker Deployment

### Build Image:
```bash
docker build -t receipt-api .
```

### Run Container:
```bash
docker run -d \
  -p 8000:8000 \
  -e DATABASE_URL=postgresql+psycopg://user:pass@host:port/db \
  -e GUNICORN_WORKERS=4 \
  -e DB_POOL_SIZE=20 \
  -v $(pwd)/data:/data \
  receipt-api
```

## Scaling Configuration

### For 1000 Concurrent Users:

```bash
# Server: 16+ CPU cores, 32GB+ RAM
GUNICORN_WORKERS=8
DB_POOL_SIZE=25
DB_MAX_OVERFLOW=15
MAX_CONCURRENT_FILES=5
```

### For Unlimited Users:

1. Deploy multiple instances behind a load balancer (nginx, AWS ALB)
2. Use database read replicas for read-heavy operations
3. Implement Redis caching
4. Consider Celery for background OCR processing

## Monitoring

### Health Check:
```bash
curl http://localhost:8000/health
```

### Database Pool Status:
```bash
curl http://localhost:8000/debug/db
```

## Performance Tuning

### PostgreSQL Configuration:

Ensure PostgreSQL `max_connections` can handle all workers:

```sql
-- Calculate required connections
-- (GUNICORN_WORKERS × DB_POOL_SIZE) + overhead
-- Example: (8 × 25) + 20 = 220 connections

-- Update postgresql.conf
max_connections = 250
```

### Rate Limiting:

Rate limits are set per endpoint. To adjust:

Edit `app/main.py`:
```python
@limiter.limit("200/minute")  # Change from 100 to 200
```

## Troubleshooting

### Connection Pool Exhausted:
- Increase `DB_POOL_SIZE` and `DB_MAX_OVERFLOW`
- Reduce `GUNICORN_WORKERS` if server resources are limited
- Check PostgreSQL `max_connections` setting

### High Memory Usage:
- Reduce `GUNICORN_WORKERS`
- Reduce `MAX_CONCURRENT_FILES`
- Monitor Docling memory usage (~500MB per process)

### Slow Response Times:
- Increase `GUNICORN_WORKERS` (if CPU available)
- Increase `DB_POOL_SIZE`
- Check database performance
- Consider background task queue (Celery)

## Production Checklist

- [ ] Environment variables configured
- [ ] Database connection pool sized appropriately
- [ ] Gunicorn workers configured based on CPU cores
- [ ] PostgreSQL `max_connections` set correctly
- [ ] Rate limiting configured
- [ ] Health check endpoint accessible
- [ ] Logging configured
- [ ] Monitoring set up
- [ ] Backup strategy in place
- [ ] SSL/TLS configured (if using HTTPS)

