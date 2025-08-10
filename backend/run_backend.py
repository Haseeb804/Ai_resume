#!/usr/bin/env python3
"""
Simple script to run the Smart Resume Builder backend server
"""

import os
import sys
import subprocess

def main():
    print("🚀 Starting Smart Resume Builder Backend Server...")
    print("📍 Server will be available at: http://localhost:8000")
    print("📖 API Documentation will be available at: http://localhost:8000/docs")
    print("=" * 60)
    
    # Change to backend directory
    backend_dir = os.path.join(os.path.dirname(__file__), 'backend')
    if os.path.exists(backend_dir):
        os.chdir(backend_dir)
        print(f"📂 Changed to directory: {backend_dir}")
    
    # Check if main.py exists
    if not os.path.exists('main.py'):
        print("❌ Error: main.py not found in backend directory")
        sys.exit(1)
    
    try:
        # Start the server
        print("🔄 Starting FastAPI server with auto-reload...")
        subprocess.run([
            sys.executable, '-m', 'uvicorn', 
            'main:app', 
            '--host', '0.0.0.0', 
            '--port', '8000', 
            '--reload'
        ], check=True)
    except KeyboardInterrupt:
        print("\n🛑 Server stopped by user")
    except subprocess.CalledProcessError as e:
        print(f"❌ Error starting server: {e}")
        print("\n💡 Make sure you have installed the requirements:")
        print("   pip install -r requirements.txt")
    except Exception as e:
        print(f"❌ Unexpected error: {e}")

if __name__ == "__main__":
    main()