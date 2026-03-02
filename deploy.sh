#!/bin/bash

echo "🚀 Deploying Enterprise Server Monitor..."
echo "========================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

# Check if running on macOS or Linux
if [[ "$OSTYPE" == "darwin"* ]]; then
    IS_MACOS=true
    print_status "Running on macOS"
else
    IS_MACOS=false
    print_status "Running on Linux"
fi

# Check Python version
PYTHON_VERSION=$(python3 -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')
print_status "Python version: $PYTHON_VERSION"

# Extract major and minor versions
PYTHON_MAJOR=$(echo $PYTHON_VERSION | cut -d. -f1)
PYTHON_MINOR=$(echo $PYTHON_VERSION | cut -d. -f2)

# Check if Python version is 3.7 or higher
if [ "$PYTHON_MAJOR" -lt 3 ] || ([ "$PYTHON_MAJOR" -eq 3 ] && [ "$PYTHON_MINOR" -lt 7 ]); then
    print_error "Python 3.7 or higher is required (you have $PYTHON_VERSION)"
    exit 1
else
    print_success "Python version check passed"
fi

# Create virtual environment if it doesn't exist
if [ ! -d "venv" ]; then
    print_status "Creating virtual environment..."
    python3 -m venv venv
    print_success "Virtual environment created"
else
    print_status "Virtual environment already exists"
fi

# Activate virtual environment
print_status "Activating virtual environment..."
source venv/bin/activate

# Upgrade pip
print_status "Upgrading pip..."
pip install --upgrade pip > /dev/null 2>&1

# Install dependencies
print_status "Installing dependencies..."

# Create requirements.txt if it doesn't exist
if [ ! -f "requirements.txt" ]; then
    print_status "Creating requirements.txt..."
    cat > requirements.txt <<EOF
flask>=2.0.0
flask-socketio>=5.0.0
python-socketio>=5.0.0
python-engineio>=4.0.0
psutil>=5.8.0
gputil>=1.4.0
plotly>=5.0.0
pandas>=1.3.0
numpy>=1.21.0
apscheduler>=3.8.0
netifaces>=0.11.0
EOF
fi

# Install Python packages
print_status "Installing Python packages..."
pip install -r requirements.txt

if [ $? -ne 0 ]; then
    print_error "Failed to install Python packages"
    exit 1
fi

# Install additional packages based on OS
if [ "$IS_MACOS" = true ]; then
    print_status "Installing macOS specific tools..."
    # Check if brew is installed
    if command -v brew &> /dev/null; then
        print_status "Homebrew found, installing istats for GPU monitoring..."
        brew install istats > /dev/null 2>&1 || print_warning "Could not install istats (run 'brew install istats' manually for GPU monitoring)"
    else
        print_warning "Homebrew not found. Install from https://brew.sh for better GPU monitoring"
    fi
else
    print_status "Installing Linux specific tools..."
    # Check for nvidia-smi
    if command -v nvidia-smi &> /dev/null; then
        print_success "NVIDIA GPU detected with drivers"
    else
        print_warning "nvidia-smi not found. Install NVIDIA drivers for GPU monitoring"
    fi
fi

# Create necessary directories
print_status "Creating directories..."
mkdir -p templates
mkdir -p static
mkdir -p logs
mkdir -p data

# Check if dashboard.html exists
if [ ! -f "templates/dashboard.html" ]; then
    print_error "dashboard.html not found in templates directory!"
    print_status "Please make sure you have saved the dashboard.html file to templates/dashboard.html"
    print_status "Current directory contents:"
    ls -la
    print_status "Templates directory contents (if exists):"
    ls -la templates/ 2>/dev/null || echo "templates/ directory empty or not found"
    exit 1
else
    print_success "dashboard.html found"
fi

# Create a .env file for configuration if it doesn't exist
if [ ! -f ".env" ]; then
    print_status "Creating configuration file..."
    # Generate random secret key
    SECRET_KEY=$(python3 -c "import secrets; print(secrets.token_hex(32))")
    
    cat > .env <<EOF
# Server Monitor Configuration
SECRET_KEY=$SECRET_KEY
PORT=5001
HOST=0.0.0.0
DEBUG=false

# Authentication (change these in production!)
ADMIN_USERNAME=admin
ADMIN_PASSWORD=admin123
FACULTY_PASSWORD=faculty123
STUDENT_PASSWORD=student123

# Alert Thresholds
ALERT_CPU=85
ALERT_RAM=90
ALERT_GPU=90
ALERT_GPU_TEMP=80
ALERT_DISK=90

# Database
DATABASE_PATH=data/server_monitor.db
EOF
    print_success "Configuration file created at .env"
    print_warning "IMPORTANT: Please change default passwords in .env for production use!"
else
    print_status "Configuration file already exists"
fi

# Check if port is available
PORT=5001
while lsof -Pi :$PORT -sTCP:LISTEN -t >/dev/null 2>&1; do
    print_warning "Port $PORT is already in use"
    PORT=$((PORT + 1))
done
print_success "Using port $PORT"

# Update port in .env if needed
if [ -f ".env" ]; then
    if grep -q "PORT=" .env; then
        sed -i '' "s/PORT=.*/PORT=$PORT/" .env 2>/dev/null || sed -i "s/PORT=.*/PORT=$PORT/" .env
    else
        echo "PORT=$PORT" >> .env
    fi
fi

# Create a run script for development
cat > run_dev.sh <<EOF
#!/bin/bash
source venv/bin/activate
python3 app.py
EOF
chmod +x run_dev.sh

# Create a stop script for macOS
cat > stop.sh <<EOF
#!/bin/bash
pkill -f "python3 app.py"
echo "✅ Server stopped"
EOF
chmod +x stop.sh

# For macOS, don't create systemd service
if [ "$IS_MACOS" = true ]; then
    print_success "macOS detected - created development scripts"
    print_status ""
    print_status "📋 ${GREEN}Next steps:${NC}"
    echo ""
    echo "  ${YELLOW}1. Start the server:${NC}"
    echo "     ./run_dev.sh"
    echo ""
    echo "  ${YELLOW}2. Stop the server:${NC}"
    echo "     ./stop.sh"
    echo ""
    echo "  ${YELLOW}3. View in browser:${NC}"
    echo "     http://localhost:$PORT"
    echo ""
    echo "  ${YELLOW}4. For background running:${NC}"
    echo "     screen -dmS server-monitor ./run_dev.sh"
    echo "     screen -r server-monitor  # To attach"
    echo ""
    
else
    # For Linux, create systemd service
    print_status "Creating systemd service..."
    
    # Get the actual path
    SCRIPT_PATH=$(pwd)
    USER_NAME=$(whoami)
    
    # Create service file
    sudo bash -c "cat > /etc/systemd/system/server-monitor.service <<EOF
[Unit]
Description=Enterprise Server Monitor Dashboard
After=network.target

[Service]
Type=simple
User=$USER_NAME
Group=$USER_NAME
WorkingDirectory=$SCRIPT_PATH
Environment=PATH=$SCRIPT_PATH/venv/bin:/usr/local/bin:/usr/bin:/bin
ExecStart=$SCRIPT_PATH/venv/bin/python $SCRIPT_PATH/app.py
Restart=always
RestartSec=10
StandardOutput=append:$SCRIPT_PATH/logs/server-monitor.log
StandardError=append:$SCRIPT_PATH/logs/server-monitor.error.log

[Install]
WantedBy=multi-user.target
EOF"

    # Reload systemd and start service
    print_status "Reloading systemd..."
    sudo systemctl daemon-reload
    
    print_status "Enabling service to start on boot..."
    sudo systemctl enable server-monitor.service
    
    print_status "Starting service..."
    sudo systemctl start server-monitor.service
    
    # Check status
    sleep 2
    if sudo systemctl is-active --quiet server-monitor.service; then
        print_success "Service started successfully!"
    else
        print_error "Service failed to start. Checking logs..."
        sudo systemctl status server-monitor.service --no-pager
        echo ""
        print_warning "Check logs at: $SCRIPT_PATH/logs/server-monitor.error.log"
    fi
fi

# Get local IP address
if [ "$IS_MACOS" = true ]; then
    LOCAL_IP=$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || echo "localhost")
else
    LOCAL_IP=$(hostname -I 2>/dev/null | awk '{print $1}' || echo "localhost")
fi

echo ""
echo "========================================="
print_success "✅ Deployment Complete!"
echo "========================================="
echo ""
echo "📊 ${GREEN}Access your dashboard:${NC}"
echo "   Local:   ${BLUE}http://localhost:$PORT${NC}"
if [ "$LOCAL_IP" != "localhost" ]; then
    echo "   Network: ${BLUE}http://$LOCAL_IP:$PORT${NC}"
fi
echo ""
echo "🔐 ${YELLOW}Default Credentials:${NC}"
echo "   Admin:   admin / admin123"
echo "   Faculty: faculty / faculty123"
echo "   Student: student / student123"
echo ""
echo "⚠️  ${RED}IMPORTANT:${NC} Change default passwords in .env file!"
echo ""
echo "📁 ${GREEN}Project Structure:${NC}"
echo "   📄 app.py              - Main application"
echo "   📁 templates/           - HTML templates"
echo "   📁 static/              - Static files (CSS, JS)"
echo "   📁 logs/                - Log files"
echo "   📁 data/                - Database files"
echo "   📄 .env                 - Configuration"
echo "   📄 requirements.txt     - Python dependencies"
echo ""
echo "🛠️  ${GREEN}Commands:${NC}"

if [ "$IS_MACOS" = true ]; then
    echo "   🚀 Start:        ./run_dev.sh"
    echo "   🛑 Stop:         ./stop.sh"
    echo "   📋 View logs:    tail -f logs/server-monitor.log"
    echo "   🔄 Restart:      ./stop.sh && ./run_dev.sh"
else
    echo "   🚀 Start:        sudo systemctl start server-monitor"
    echo "   🛑 Stop:         sudo systemctl stop server-monitor"
    echo "   🔄 Restart:      sudo systemctl restart server-monitor"
    echo "   📋 Status:       sudo systemctl status server-monitor"
    echo "   📜 Logs:         sudo journalctl -u server-monitor -f"
fi
echo ""
echo "📝 ${GREEN}Test your installation:${NC}"
echo "   curl http://localhost:$PORT"
echo ""
echo "========================================="
print_success "Run './run_dev.sh' to start the server now!"
echo "========================================="