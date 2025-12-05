"""
Celery configuration for background receipt processing
"""
import os
from celery import Celery
from pathlib import Path

# Load environment variables
from dotenv import load_dotenv
load_dotenv(dotenv_path=Path(__file__).resolve().parents[1] / ".env", override=True)

# Redis URL from environment or default
REDIS_URL = os.getenv("REDIS_URL") or os.getenv("CELERY_BROKER_URL") or "redis://localhost:6379/0"
RESULT_BACKEND = os.getenv("CELERY_RESULT_BACKEND") or REDIS_URL

# Create Celery app
celery_app = Celery(
    "receipt_extraction",
    broker=REDIS_URL,
    backend=RESULT_BACKEND,
    include=["app.celery_tasks"],
)

# Celery configuration
celery_app.conf.update(
    task_serializer="json",
    accept_content=["json"],
    result_serializer="json",
    timezone="UTC",
    enable_utc=True,
    task_track_started=True,
    task_time_limit=300,  # 5 minutes max per task
    task_soft_time_limit=240,  # 4 minutes soft limit
    worker_prefetch_multiplier=1,  # Process one task at a time per worker
    worker_max_tasks_per_child=50,  # Restart worker after 50 tasks to prevent memory leaks
    task_acks_late=True,  # Acknowledge task only after completion
    task_reject_on_worker_lost=True,
    # Queue configuration
    task_default_queue="receipts",
    task_default_exchange="receipts",
    task_default_routing_key="receipts",
    # Result expiration
    result_expires=3600,  # Results expire after 1 hour
    # Priority settings
    task_inherit_parent_priority=True,
    # Monitoring
    worker_send_task_events=True,
    task_send_sent_event=True,
)

# Optional: Configure task routes for different priorities
celery_app.conf.task_routes = {
    "app.celery_tasks.process_receipt": {"queue": "receipts"},
    "app.celery_tasks.process_receipt_batch": {"queue": "receipts"},
}

if __name__ == "__main__":
    celery_app.start()

