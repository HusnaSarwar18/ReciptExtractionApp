# Complete Deployment Guide: High-Load Production Setup

This guide covers deploying the receipt extraction API with all optimizations for handling 1000+ concurrent users.

## 🚀 Quick Start

### Option 1: Docker Compose (Recommended)

```bash
# Start all services (Backend + Redis + Celery)
docker-compose up -d

# View logs
docker-compose logs -f

# Stop services
docker-compose down
```

### Option 2: Manual Setup

```bash
# 1. Start Redis
redis-server

# 2. Start Celery Worker (in separate terminal)
./start-celery-worker.sh  # Linux/Mac
# OR
start-celery-worker.bat   # Windows

# 3. Start Backend API
./start-production.sh     # Linux/Mac
# OR
start-production.bat       # Windows
```

## 📋 Architecture Overview

### Components:

1. **FastAPI Backend** (Gunicorn + Uvicorn)
   - Handles HTTP requests
   - Routes to sync or async processing
   - Manages job status

2. **Celery Workers**
   - Background receipt processing
   - Handles OCR and parsing
   - Saves to database

3. **Redis**
   - Message broker for Celery
   - Job result storage
   - Task queue

4. **PostgreSQL**
   - User and receipt data
   - Connection pooling enabled

## ⚙️ Configuration

### Environment Variables

Create a `.env` file or set environment variables:

```bash
# Database
DATABASE_URL=postgresql+psycopg://user:password@localhost:5432/dbname
DB_POOL_SIZE=100
DB_MAX_OVERFLOW=50

# Redis/Celery
REDIS_URL=redis://localhost:6379/0
CELERY_BROKER_URL=redis://localhost:6379/0
CELERY_RESULT_BACKEND=redis://localhost:6379/0
USE_CELERY_QUEUE=true

# Gunicorn
GUNICORN_WORKERS=16          # 2x CPU cores (auto-detected)
GUNICORN_WORKER_CONNECTIONS=2000
GUNICORN_TIMEOUT=180

# Processing
MAX_CONCURRENT_FILES=2      # Reduced for better distribution
```

### Server Recommendations

#### Minimum (100-500 users):
- CPU: 8 cores
- RAM: 16GB
- Storage: SSD, 100GB+
- Workers: 8-16

#### Recommended (500-1000 users):
- CPU: 16 cores
- RAM: 32GB
- Storage: NVMe SSD, 200GB+
- Workers: 16-32

#### Production (1000+ users):
- CPU: 32+ cores
- RAM: 64GB+
- Storage: NVMe SSD, 500GB+
- Workers: 32-64
- Load Balancer: Yes
- Multiple Instances: Yes

## 🔧 Processing Modes

### 1. Synchronous Mode (Default)

**When to use:**
- Low to medium load (< 100 concurrent users)
- Real-time processing required
- Simple deployment

**How it works:**
- Request → Process → Response
- User waits for completion
- Timeout: 180 seconds

**API Usage:**
```bash
POST /api/receipts/extract
# Returns results immediately
```

### 2. Asynchronous Mode (Queue)

**When to use:**
- High load (100+ concurrent users)
- Better resource utilization
- No timeout issues

**How it works:**
- Request → Queue → Job ID → Background Processing
- User checks status or receives notification
- No timeout limits

**API Usage:**
```bash
# Upload with queue
POST /api/receipts/extract?use_queue=true
# Returns: {"job_id": "...", "status": "queued"}

# Check status
GET /api/jobs/{job_id}
# Returns: {"status": "processing", "progress": 50}

# Get results
GET /api/jobs/{job_id}/result
# Returns: Full receipt data
```

## 📊 Monitoring

### Health Checks

```bash
# Backend health
curl http://localhost:8000/health

# Database status
curl http://localhost:8000/debug/db

# Job status
curl http://localhost:8000/api/jobs/{job_id}
```

### Key Metrics

1. **Response Times**
   - Target: < 10 seconds (sync) or < 5 seconds (queue)
   - Alert: > 30 seconds

2. **Error Rate**
   - Target: < 1%
   - Alert: > 5%

3. **CPU Usage**
   - Target: < 80%
   - Alert: > 90%

4. **Memory Usage**
   - Target: < 1GB per worker
   - Alert: > 1.5GB per worker

5. **Database Connections**
   - Target: < 400
   - Alert: > 500

6. **Queue Length**
   - Target: < 100 pending jobs
   - Alert: > 500 pending jobs

### Celery Monitoring

```bash
# Check worker status
celery -A app.celery_app inspect active

# Check registered tasks
celery -A app.celery_app inspect registered

# Monitor tasks
celery -A app.celery_app events
```

## 🔄 Scaling Strategies

### Vertical Scaling (Single Server)

1. **Increase Workers**
   ```bash
   export GUNICORN_WORKERS=32
   ```

2. **Increase Celery Concurrency**
   ```bash
   celery -A app.celery_app worker --concurrency=8
   ```

3. **Optimize Database**
   - Increase connection pool
   - Add indexes
   - Tune PostgreSQL settings

### Horizontal Scaling (Multiple Servers)

1. **Load Balancer** (Nginx/HAProxy)
   ```nginx
   upstream backend {
       server backend1:8000;
       server backend2:8000;
       server backend3:8000;
   }
   ```

2. **Multiple Celery Workers**
   - Deploy workers on separate servers
   - Shared Redis queue
   - Auto-scaling based on queue length

3. **Database Read Replicas**
   - Master for writes
   - Replicas for reads
   - Connection routing

## 🐛 Troubleshooting

### Issue: High CPU Usage

**Solution:**
- Reduce `MAX_CONCURRENT_FILES` to 1-2
- Increase workers (more parallel processing)
- Use queue mode to distribute load

### Issue: Memory Leaks

**Solution:**
- Restart workers periodically (already configured)
- Monitor memory usage
- Reduce worker count if needed

### Issue: Database Connection Errors

**Solution:**
- Increase `DB_POOL_SIZE` and `DB_MAX_OVERFLOW`
- Check PostgreSQL `max_connections`
- Use connection pooling

### Issue: Redis Connection Errors

**Solution:**
- Check Redis is running: `redis-cli ping`
- Verify `REDIS_URL` environment variable
- Check network connectivity

### Issue: Celery Tasks Not Processing

**Solution:**
- Check worker is running: `celery -A app.celery_app inspect active`
- Check Redis connection
- Verify task is registered: `celery -A app.celery_app inspect registered`

## 📈 Performance Tuning

### PostgreSQL Configuration

```ini
# postgresql.conf
max_connections = 1000
shared_buffers = 8GB
effective_cache_size = 24GB
maintenance_work_mem = 2GB
work_mem = 40MB
checkpoint_completion_target = 0.9
wal_buffers = 16MB
default_statistics_target = 100
random_page_cost = 1.1
effective_io_concurrency = 200
min_wal_size = 1GB
max_wal_size = 4GB
```

### Redis Configuration

```conf
# redis.conf
maxmemory 2gb
maxmemory-policy allkeys-lru
save 900 1
save 300 10
save 60 10000
```

## 🚦 Load Testing

### Test with k6

```javascript
import http from 'k6/http';
import { check } from 'k6';

export const options = {
  stages: [
    { duration: '2m', target: 100 },   // Ramp up
    { duration: '5m', target: 1000 },   // Stay at 1000
    { duration: '2m', target: 0 },     // Ramp down
  ],
};

export default function () {
  const res = http.post('http://localhost:8000/api/receipts/extract', {
    files: [/* your file data */],
    user_email: 'test@example.com',
  });
  
  check(res, {
    'status is 200 or 202': (r) => r.status === 200 || r.status === 202,
    'response time < 30s': (r) => r.timings.duration < 30000,
  });
}
```

## ✅ Checklist

Before going to production:

- [ ] Server specs meet recommendations
- [ ] Environment variables configured
- [ ] Redis running and accessible
- [ ] PostgreSQL optimized
- [ ] Gunicorn workers configured
- [ ] Celery workers running
- [ ] Health checks passing
- [ ] Load testing completed
- [ ] Monitoring set up
- [ ] Backup strategy in place
- [ ] SSL/TLS configured
- [ ] Rate limiting enabled
- [ ] Error logging configured

## 📞 Support

For issues or questions:
1. Check logs: `docker-compose logs -f`
2. Check health endpoints
3. Review monitoring metrics
4. Check Celery worker status

---

**Last Updated:** 2024
**Version:** 2.0.0 with Queue Support

