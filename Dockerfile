FROM python:3.11-slim

# System dependencies (tesseract etc. if docling needs them; keep minimal first)
RUN apt-get update && apt-get install -y --no-install-recommends \
    libgl1 libglib2.0-0 libjpeg62-turbo libpng16-16 \
    curl \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Copy requirements first for better caching
COPY requirements.txt .
# Upgrade pip first, then install packages
RUN pip install --upgrade pip setuptools wheel && \
    pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY app ./app
COPY gunicorn_config.py .

# Create data dirs
RUN mkdir -p /data/exports
ENV DATA_DIR=/data

# Environment variables for production (can be overridden)
ENV GUNICORN_WORKERS=4
ENV GUNICORN_BIND=0.0.0.0:8000
ENV DB_POOL_SIZE=20
ENV DB_MAX_OVERFLOW=10
ENV MAX_CONCURRENT_FILES=5
ENV PYTHONUNBUFFERED=1

EXPOSE 8000

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
  CMD curl -f http://localhost:8000/health || exit 1

# Production: Use Gunicorn with multiple workers for high concurrency
# Use exec form to ensure proper signal handling
CMD ["gunicorn", "-c", "gunicorn_config.py", "app.main:app"]

