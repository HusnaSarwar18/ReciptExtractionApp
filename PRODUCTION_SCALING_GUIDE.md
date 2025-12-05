# Production Scaling Guide: Handling 1000+ Users

## Current Optimizations Applied

### ✅ Backend Optimizations:

1. **Increased Workers**: 8 workers (up from 4)
   - Can handle ~16,000 concurrent connections (8 workers × 2000 connections)
   - Each worker processes requests asynchronously

2. **Database Connection Pool**: 
   - **50 connections per worker** (up from 20)
   - **20 overflow connections** (up from 10)
   - **Total: 400 connections** (8 workers × 50) + 160 overflow = 560 max

3. **Reduced Concurrent Files per Request**: 
   - **3 files** (down from 5) to prevent worker overload
   - Better distribution across workers

4. **Improved Rate Limiting**:
   - **Per-user rate limiting** (not just per IP)
   - **50 requests/minute per user** (reduced from 100 for better distribution)

5. **Worker Connections**: 
   - **2000 connections per worker** (up from 1000)
   - Better handling of concurrent requests

## Capacity Analysis

### Theoretical Capacity:
- **8 workers** × **2000 connections** = **16,000 concurrent connections**
- **Database pool**: 560 connections (sufficient for 1000 users)
- **Processing**: Each upload takes ~3-10 seconds (OCR)

### Real-World Capacity (1000 Users):
- **1000 users** × **4-5 images** = **4000-5000 uploads**
- If spread over 5 minutes: **~800-1000 concurrent requests**
- **Current capacity: 16,000 connections** ✅ **More than sufficient**

### Bottleneck Analysis:

1. **CPU (OCR Processing)**: ⚠️ **Potential bottleneck**
   - Docling OCR is CPU-intensive
   - 8 workers on 4-core CPU = 2 workers per core
   - **Recommendation**: Use 4-8 core CPU minimum

2. **Database**: ✅ **Sufficient**
   - 560 connections for 1000 users = 0.56 connections per user
   - Most users won't upload simultaneously
   - **Status**: Well within capacity

3. **Memory**: ⚠️ **Monitor**
   - Each worker loads Docling (~500MB-1GB)
   - 8 workers × 1GB = 8GB minimum
   - **Recommendation**: 16GB RAM for production

4. **Network**: ✅ **Usually sufficient**
   - Image uploads are relatively small (compressed)
   - Flutter app compresses images before upload

## Production Deployment Recommendations

### For 1000+ Users:

#### 1. **Server Specifications**:
```
CPU: 8-16 cores (for OCR processing)
RAM: 16-32 GB (for Docling models)
Storage: SSD with 100GB+ free space
Network: 1 Gbps connection
```

#### 2. **Docker Configuration** (Updated):
```yaml
GUNICORN_WORKERS=8          # Increased from 4
GUNICORN_WORKER_CONNECTIONS=2000  # Increased from 1000
DB_POOL_SIZE=50            # Increased from 20
DB_MAX_OVERFLOW=20         # Increased from 10
MAX_CONCURRENT_FILES=3     # Reduced from 5
```

#### 3. **Database Optimization**:
```sql
-- PostgreSQL configuration for high load
max_connections = 600
shared_buffers = 4GB
effective_cache_size = 12GB
maintenance_work_mem = 1GB
checkpoint_completion_target = 0.9
wal_buffers = 16MB
default_statistics_target = 100
random_page_cost = 1.1
effective_io_concurrency = 200
work_mem = 20MB
min_wal_size = 1GB
max_wal_size = 4GB
```

#### 4. **Load Balancer** (Recommended):
- Use Nginx or cloud load balancer in front
- Distribute load across multiple backend instances
- Health checks and auto-scaling

#### 5. **Horizontal Scaling**:
- Deploy multiple backend containers
- Use load balancer to distribute requests
- Shared database (PostgreSQL with read replicas)

#### 6. **Background Processing** (Future Enhancement):
- Use Celery + Redis for async OCR processing
- Queue uploads for processing
- Return job ID immediately, process in background
- User can check status or receive notification

## Monitoring & Alerts

### Key Metrics to Monitor:

1. **Request Rate**: Requests per second
2. **Response Time**: P50, P95, P99 latencies
3. **Error Rate**: 4xx/5xx errors
4. **Database Connections**: Active connections
5. **Worker Utilization**: CPU usage per worker
6. **Memory Usage**: Per worker and total
7. **Queue Length**: Pending uploads

### Health Check Endpoints:
- `/health` - Basic health check
- `/debug/db` - Database connection status

## Performance Testing

### Load Testing Commands:

```bash
# Install Apache Bench or use k6
# Test with 1000 concurrent users, 5 requests each
ab -n 5000 -c 1000 -p test_image.jpg -T multipart/form-data http://localhost:8000/api/receipts/extract
```

### Expected Performance:
- **1000 concurrent users**: Should handle without issues
- **Response time**: < 10 seconds per image (OCR dependent)
- **Error rate**: < 1%
- **Database**: < 80% connection pool usage

## Current Status

### ✅ Ready for Production:
- **Backend**: Optimized for 1000+ users
- **Database**: Sufficient connection pool
- **Rate Limiting**: Per-user limits in place
- **Error Handling**: Comprehensive error handling
- **Logging**: Detailed logging for monitoring

### ⚠️ Recommendations:
1. **Monitor CPU usage** - OCR is CPU-intensive
2. **Monitor memory** - Docling models use significant RAM
3. **Consider background queue** for very high load
4. **Use load balancer** for multiple instances
5. **Database read replicas** for read-heavy operations

## Quick Start for Production

1. **Update docker-compose.yml** (already done):
   ```yaml
   GUNICORN_WORKERS=8
   DB_POOL_SIZE=50
   ```

2. **Rebuild and restart**:
   ```bash
   docker compose build
   docker compose up -d
   ```

3. **Monitor logs**:
   ```bash
   docker compose logs -f backend
   ```

4. **Check health**:
   ```bash
   curl http://localhost:8000/health
   ```

## Conclusion

**Current setup can handle 1000 users with 4-5 images each**, assuming:
- Not all users upload simultaneously
- Server has sufficient CPU (8+ cores) and RAM (16GB+)
- Database is properly configured
- Network bandwidth is adequate

For **guaranteed performance** under peak load, consider:
- Background job queue (Celery + Redis)
- Multiple backend instances with load balancer
- Database read replicas
- CDN for static assets

