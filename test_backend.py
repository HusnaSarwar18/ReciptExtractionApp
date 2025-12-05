#!/usr/bin/env python3
"""Test script to check backend for errors"""
import sys
import traceback

try:
    print("Testing backend import...")
    from app.main import app
    print("✅ App imported successfully!")
    
    print("\nTesting database initialization...")
    from app.main import _init_db
    _init_db()
    print("✅ Database initialized successfully!")
    
    print("\n✅ Backend is ready to run!")
    print("\nTo start the server, run:")
    print("  uvicorn app.main:app --host 0.0.0.0 --port 8000")
    print("  OR")
    print("  gunicorn -c gunicorn_config.py app.main:app")
    
except Exception as e:
    print(f"\n❌ Error found:")
    print(f"Error type: {type(e).__name__}")
    print(f"Error message: {str(e)}")
    print("\nFull traceback:")
    traceback.print_exc()
    sys.exit(1)

