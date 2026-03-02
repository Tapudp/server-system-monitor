#!/bin/bash

echo "Starting System Performance Dashboard on port 5001..."
echo "Make sure you have installed: pip install flask flask-socketio psutil GPUtil"

# Check if virtual environment exists, if not create it
if [ ! -d "monitor-env" ]; then
    echo "Creating virtual environment..."
    python3 -m venv monitor-env
fi

# Activate virtual environment
source monitor-env/bin/activate

# Install/update requirements
pip install -q --upgrade pip
pip install -q flask flask-socketio psutil GPUtil plotly pandas

# Run the application on port 5001
echo "Dashboard running at: http://localhost:5001"
echo "Press Ctrl+C to stop"

python app.py