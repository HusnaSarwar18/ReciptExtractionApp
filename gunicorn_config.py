"""
Gunicorn configuration for production deployment
Supports multiple workers for handling high concurrency
"""
import multiprocessing
import os

# Server socket
bind = os.getenv("GUNICORN_BIND", "0.0.0.0:8000")
backlog = int(os.getenv("GUNICORN_BACKLOG", "2048"))

# Worker processes
# For high load (1000+ users): Use more workers
# Formula: (2 × CPU cores) + 1 for CPU-bound tasks, or workers = CPU cores for I/O-bound
# For OCR (CPU-intensive), use CPU cores × 2
cpu_count = multiprocessing.cpu_count()
# Auto-scale: Minimum 8, but scale up based on CPU
# For production: Use 2x CPU cores for CPU-intensive OCR tasks
default_workers = max(8, cpu_count * 2)  # Minimum 8 workers for production
# Cap at 64 workers to prevent resource exhaustion
default_workers = min(default_workers, 64)
workers = int(os.getenv("GUNICORN_WORKERS", default_workers))
worker_class = "uvicorn.workers.UvicornWorker"
# Each worker can handle many concurrent connections (async)
# Increased for high load - each worker can handle 2000 concurrent connections
worker_connections = int(os.getenv("GUNICORN_WORKER_CONNECTIONS", "2000"))
max_requests = int(os.getenv("GUNICORN_MAX_REQUESTS", "1000"))
max_requests_jitter = int(os.getenv("GUNICORN_MAX_REQUESTS_JITTER", "50"))
# Increased timeout for OCR processing (can take 10-30s per receipt)
timeout = int(os.getenv("GUNICORN_TIMEOUT", "180"))  # Increased from 120 to 180
keepalive = int(os.getenv("GUNICORN_KEEPALIVE", "5"))

# Logging
accesslog = os.getenv("GUNICORN_ACCESS_LOG", "-")  # "-" means stdout
errorlog = os.getenv("GUNICORN_ERROR_LOG", "-")  # "-" means stderr
loglevel = os.getenv("GUNICORN_LOG_LEVEL", "info")
access_log_format = '%(h)s %(l)s %(u)s %(t)s "%(r)s" %(s)s %(b)s "%(f)s" "%(a)s" %(D)s'

# Process naming
proc_name = "receipt_extraction_api"

# Server mechanics
daemon = False
pidfile = os.getenv("GUNICORN_PIDFILE", None)
umask = 0
user = None
group = None
tmp_upload_dir = None

# SSL (if needed)
# keyfile = None
# certfile = None

# Preload app for better performance
# Note: With FastAPI/UvicornWorker, preload_app=True can cause issues with async startup events
# Set to False to ensure startup events run in each worker
preload_app = False

def on_starting(server):
    """Called just before the master process is initialized."""
    server.log.info("Starting Receipt Extraction API")
    server.log.info("CPU cores detected: %s", cpu_count)
    server.log.info("Workers: %s (max connections: %s)", workers, workers * worker_connections)
    server.log.info("Worker connections per worker: %s", worker_connections)
    server.log.info("Total concurrent capacity: %s", workers * worker_connections)

def on_reload(server):
    """Called to recycle workers during a reload via SIGHUP."""
    server.log.info("Reloading Receipt Extraction API")

def worker_int(worker):
    """Called when a worker receives the INT or QUIT signal."""
    worker.log.info("Worker received INT or QUIT signal")

def pre_fork(server, worker):
    """Called just before a worker is forked."""
    pass

def post_fork(server, worker):
    """Called just after a worker has been forked."""
    server.log.info("Worker spawned (pid: %s)", worker.pid)

def post_worker_init(worker):
    """Called just after a worker has initialized the application."""
    pass

def worker_abort(worker):
    """Called when a worker times out."""
    worker.log.warning("Worker timeout (pid: %s)", worker.pid)

