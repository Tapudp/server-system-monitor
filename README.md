# Enterprise Server Monitor

A real-time system monitoring dashboard for servers and workstations, displaying CPU, RAM, GPU, disk, network, and process information through a modern web interface.

## Features

- **Real-time CPU Monitoring**: Usage percentage, per-core utilization, frequency, load average
- **Memory Tracking**: RAM usage, swap memory, active/inactive memory details
- **GPU Information**: Detection and monitoring (NVIDIA on Linux, basic info on macOS)
- **Disk Usage**: Storage capacity, usage percentage, free space for all mounted drives
- **Network Activity**: Download/upload speeds, packet statistics, active interfaces
- **Process Management**: Top processes with CPU and memory usage
- **System Information**: Hostname, OS version, uptime, hardware specifications
- **Historical Data**: 2-minute history graphs for CPU, RAM, and GPU usage
- **Alert System**: Real-time notifications for high resource usage
- **REST API**: JSON endpoints for system statistics and hardware information

## Prerequisites

- **Python**: Version 3.7 or higher
- **Operating System**: 
  - macOS 10.15+ (Intel or Apple Silicon)
  - Linux (Ubuntu 20.04+, RHEL 8+, or any modern distribution)
- **RAM**: 512 MB minimum
- **Disk Space**: 100 MB for application and logs
- **Network**: Port available for web interface (auto-detects free port)

## Installation

### 1. Clone or create project directory

```bash
mkdir server-monitor
cd server-monitor
```

### 2. Create the application files

Create the following files in your project directory:

- `app.py` - Main Flask application
- `templates/dashboard.html` - Web interface template
- `requirements.txt` - Python dependencies
- `deploy.sh` - Deployment script
- `run_dev.sh` - Development startup script
- `stop.sh` - Stop script for macOS

### 3. Set up the environment

```bash
# Make deployment script executable
chmod +x deploy.sh

# Run deployment script
./deploy.sh
```

The deployment script automatically:
- Creates a Python virtual environment
- Installs all required dependencies
- Creates necessary directories (logs, data, templates)
- Generates a configuration file (.env)
- Detects your operating system
- Finds an available port

## Usage

### Starting the server

**Development mode (macOS/Linux):**
```bash
./run_dev.sh
```

**Production mode (Linux only):**
```bash
sudo systemctl start server-monitor
```

### Accessing the dashboard

After starting the server, open your web browser and navigate to:
- Local: `http://localhost:[PORT]`
- Network: `http://[SERVER-IP]:[PORT]`

The port number is displayed in the terminal when the server starts (default: 5001).

### Default credentials

*Note: Authentication is disabled in development mode*

- Admin: `admin` / `admin123`
- Faculty: `faculty` / `faculty123` 
- Student: `student` / `student123`

## File Structure

```
server-monitor/
├── app.py                 # Main application
├── requirements.txt       # Python dependencies
├── deploy.sh              # Deployment script
├── run_dev.sh             # Development start script
├── stop.sh                # Stop script (macOS)
├── .env                   # Configuration (auto-generated)
├── server_monitor.db      # SQLite database (auto-generated)
├── templates/
│   └── dashboard.html     # Web interface
├── logs/                  # Log files
│   ├── server-monitor.log
│   └── server-monitor.error.log
├── data/                  # Database directory
└── venv/                  # Python virtual environment
```

## Dependencies

The following Python packages are automatically installed:

```
flask>=2.0.0           # Web framework
flask-socketio>=5.0.0  # Real-time WebSocket communication
psutil>=5.8.0          # System metrics collection
gputil>=1.4.0          # GPU monitoring (Linux)
numpy>=1.21.0          # Numerical operations
apscheduler>=3.8.0     # Scheduled tasks
```

## Configuration

### Environment variables (.env)

```bash
# Server Configuration
SECRET_KEY=your-secret-key
PORT=5001
HOST=0.0.0.0
DEBUG=false

# Alert Thresholds
ALERT_CPU=85           # Alert when CPU > 85%
ALERT_RAM=90           # Alert when RAM > 90%
ALERT_GPU=90           # Alert when GPU > 90%
ALERT_DISK=90          # Alert when disk > 90%

# Database
DATABASE_PATH=data/server_monitor.db
```

### Alert thresholds can be modified in the .env file

## API Endpoints

The application provides REST API endpoints:

- `GET /api/stats` - Current system statistics
- `GET /api/hardware` - Hardware information
- `GET /api/history/<hours>` - Historical data (requires authentication)
- `GET /api/alerts` - Recent alerts (requires authentication)

Example:
```bash
curl http://localhost:5001/api/stats
```

## Platform-Specific Information

### macOS
- GPU usage is estimated based on CPU activity
- Temperature monitoring requires additional tools (istats)
- All other metrics are real-time and accurate

### Linux
- Full GPU monitoring with NVIDIA GPUs (requires nvidia-smi)
- Temperature monitoring available
- Systemd service for auto-start

## Management Commands

### macOS
```bash
# Start server
./run_dev.sh

# Stop server
./stop.sh

# Run in background
screen -dmS server-monitor ./run_dev.sh

# Attach to background session
screen -r server-monitor

# View logs
tail -f logs/server-monitor.log
```

### Linux (with systemd)
```bash
# Start service
sudo systemctl start server-monitor

# Stop service
sudo systemctl stop server-monitor

# Restart service
sudo systemctl restart server-monitor

# Check status
sudo systemctl status server-monitor

# View logs
sudo journalctl -u server-monitor -f

# Enable auto-start
sudo systemctl enable server-monitor
```

## Troubleshooting

### Common Issues

**Port already in use**
```
Error: Address already in use
```
Solution: The script automatically finds a free port. Check the terminal output for the assigned port.

**GPU not detected on macOS**
```
GPU: Basic info only
```
Solution: This is normal. macOS has limited GPU monitoring capabilities without additional tools.

**Permission denied when running scripts**
```bash
chmod +x deploy.sh run_dev.sh stop.sh
```

**Database errors**
```bash
# Delete and recreate database
rm server_monitor.db
# Restart the application
```

### Logs

Check log files for errors:
```bash
# Application logs
cat logs/server-monitor.log

# Error logs
cat logs/server-monitor.error.log
```

## Performance

- **Memory usage**: ~50-100 MB RAM
- **CPU usage**: ~1-2% on idle, ~5% during active monitoring
- **Disk usage**: ~10 MB for logs (rotating)
- **Network**: Minimal, ~10 KB/s for WebSocket updates

## Security Notes

- Default credentials should be changed in production
- Authentication is disabled in development mode
- Use a reverse proxy (nginx/Apache) for production deployment
- Enable HTTPS for remote access
- Restrict access using firewall rules

## License

This project is open-source software.

## Support

For issues and questions:
1. Check the logs in the `logs/` directory
2. Verify Python version: `python3 --version`
3. Check if all dependencies are installed: `pip list`
4. Ensure ports are available: `lsof -i :[PORT]`