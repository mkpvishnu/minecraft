#!/bin/bash

################################################################################
# Minecraft Fabric Server Setup Script
# Supports: Docker (macOS) and Bare Metal Linux
# Author: Automated Setup Script
# Version: 1.1 (Fixed)
################################################################################

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuration
MINECRAFT_VERSION="1.21.10"
FABRIC_INSTALLER_VERSION="1.0.1"
FABRIC_INSTALLER_URL="https://maven.fabricmc.net/net/fabricmc/fabric-installer/${FABRIC_INSTALLER_VERSION}/fabric-installer-${FABRIC_INSTALLER_VERSION}.jar"
SERVER_DIR=""
SETUP_TYPE=""
CONTAINER_NAME="minecraft-fabric"
MIN_MEMORY=""
MAX_MEMORY=""

# Mod URLs
declare -a MODS=(
    "https://cdn.modrinth.com/data/gvQqBUqZ/versions/oGKQMdyZ/lithium-fabric-0.20.0%2Bmc1.21.10.jar"
    "https://cdn.modrinth.com/data/ZVzW5oNS/versions/PovCtpuw/Incendium_1.21.x_v5.4.9.jar"
    "https://cdn.modrinth.com/data/LPjGiSO4/versions/3fv8O3xX/Nullscape_1.21.x_v1.2.14.jar"
    "https://cdn.modrinth.com/data/aKCwCJlY/versions/qm2RM1eD/Structory_1.21.x_v1.3.12.jar"
    "https://cdn.modrinth.com/data/tb5O1ssC/versions/AKVTh9cI/abridged-2.0.0-fabric-1.21.9.jar"
    "https://cdn.modrinth.com/data/AANobbMI/versions/VTidoe6U/sodium-fabric-0.7.2%2Bmc1.21.10.jar"
    "https://cdn.modrinth.com/data/Wnxd13zP/versions/8BikzIOh/Clumps-fabric-1.21.10-28.0.0.1.jar"
    "https://cdn.modrinth.com/data/uCdwusMi/versions/9Y10ZuWP/DistantHorizons-2.3.6-b-1.21.10-fabric-neoforge.jar"
    "https://cdn.modrinth.com/data/8oi3bsk5/versions/JKg71Gq0/Terralith_1.21.x_v2.5.13.jar"
    "https://cdn.modrinth.com/data/DjLobEOy/versions/NXAdx4ui/t_and_t-fabric-neoforge-1.13.7.jar"
    "https://cdn.modrinth.com/data/lWDHr9jE/versions/cu5vef3c/tectonic-3.0.15-fabric-1.21.10.jar"
    "https://cdn.modrinth.com/data/lfHFW1mp/versions/TYlVzBhI/journeymap-fabric-1.21.10-6.0.0-beta.52.jar"
    "https://cdn.modrinth.com/data/Fb4jn8m6/versions/hDjB8uAg/FallingTree-1.21.10-1.21.10.1.jar"
    "https://cdn.modrinth.com/data/gqRXDo8B/versions/PlzaDKOA/villagernames-1.21.10-8.3.jar"
    "https://cdn.modrinth.com/data/derP0ten/versions/1GzAC6FT/MutantMonsters-v21.10.0%2Bmc1.21.10-Fabric.jar"
    "https://cdn.modrinth.com/data/Ps1zyz6x/versions/PV9KcrYQ/ScalableLux-0.1.6%2Bfabric.c25518a-all.jar"
    "https://cdn.modrinth.com/data/XaDC71GB/versions/OHVYggvo/lithostitched-1.5.1-fabric-1.21.9.jar"
    "https://cdn.modrinth.com/data/P7dR8mSH/versions/qNm2IWMn/fabric-api-0.135.0%2B1.21.10.jar"
    "https://cdn.modrinth.com/data/QAGBst4M/versions/cVBOv9XY/PuzzlesLib-v21.10.3%2Bmc1.21.10-Fabric.jar"
    "https://cdn.modrinth.com/data/e0M1UDsY/versions/WbocY1dZ/collective-1.21.10-8.9.jar"
    "https://cdn.modrinth.com/data/cl223EMc/versions/3d4XeMfd/cristellib-fabric-1.21.10-3.0.1.jar"
    "https://cdn.modrinth.com/data/ohNO6lps/versions/6T4w46C9/ForgeConfigAPIPort-v21.10.0%2Bmc1.21.10-Fabric.jar"
)

################################################################################
# Utility Functions
################################################################################

print_header() {
    echo -e "\n${PURPLE}════════════════════════════════════════════════════════════════${NC}"
    echo -e "${PURPLE}  $1${NC}"
    echo -e "${PURPLE}════════════════════════════════════════════════════════════════${NC}\n"
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_info() {
    echo -e "${CYAN}ℹ${NC} $1"
}

ask_yes_no() {
    while true; do
        read -p "$(echo -e ${CYAN}$1 ${NC}[y/n]: )" yn
        case $yn in
            [Yy]* ) return 0;;
            [Nn]* ) return 1;;
            * ) echo "Please answer yes or no.";;
        esac
    done
}

press_enter() {
    echo -e "\n${YELLOW}Press Enter to continue...${NC}"
    read
}

check_command() {
    if command -v $1 &> /dev/null; then
        return 0
    else
        return 1
    fi
}

################################################################################
# Memory Detection and Configuration
################################################################################

detect_system_memory() {
    # Silent detection - only returns values, no output
    local total_memory_mb=0
    local total_ram_gb=0
    
    if [[ "$OS_TYPE" == "macos" ]]; then
        # macOS memory detection
        local total_bytes=$(sysctl -n hw.memsize 2>/dev/null)
        if [ -n "$total_bytes" ]; then
            total_memory_mb=$((total_bytes / 1024 / 1024))
            total_ram_gb=$(echo "scale=0; $total_bytes / 1024 / 1024 / 1024" | bc)
        fi
    elif [[ "$OS_TYPE" == "linux" ]]; then
        # Linux memory detection
        if [ -f /proc/meminfo ]; then
            local total_kb=$(grep MemTotal /proc/meminfo | awk '{print $2}')
            total_memory_mb=$(echo "scale=0; $total_kb / 1024" | bc)
            total_ram_gb=$(echo "scale=0; $total_kb / 1024 / 1024" | bc)
        fi
    fi
    
    if [ "$total_ram_gb" -eq 0 ]; then
        total_ram_gb=8  # Default fallback
        total_memory_mb=8192
    fi
    
    # Calculate recommended allocation
    local recommended_min_gb
    local recommended_max_gb
    
    if [ "$total_ram_gb" -le 4 ]; then
        recommended_min_gb=1
        recommended_max_gb=2
    elif [ "$total_ram_gb" -le 8 ]; then
        recommended_min_gb=2
        recommended_max_gb=4
    elif [ "$total_ram_gb" -le 16 ]; then
        recommended_min_gb=4
        recommended_max_gb=8
    elif [ "$total_ram_gb" -le 32 ]; then
        recommended_min_gb=6
        recommended_max_gb=12
    else
        recommended_min_gb=8
        recommended_max_gb=16
    fi
    
    # Ensure minimums for modded server
    if [ $recommended_min_gb -lt 2 ]; then
        recommended_min_gb=2
    fi
    if [ $recommended_max_gb -lt 4 ]; then
        recommended_max_gb=4
    fi
    
    # Only output the values (no text)
    echo "$recommended_min_gb $recommended_max_gb $total_ram_gb"
}

configure_memory() {
    print_header "Detecting System Memory"
    
    # Get memory info silently
    local memory_info=$(detect_system_memory)
    local recommended_min=$(echo $memory_info | awk '{print $1}')
    local recommended_max=$(echo $memory_info | awk '{print $2}')
    local total_ram=$(echo $memory_info | awk '{print $3}')
    
    # Display detected information
    print_info "Total system RAM: ${total_ram}GB"
    
    if [ "$total_ram" -le 4 ]; then
        print_warning "Low RAM detected. Minecraft server requires at least 4GB system RAM"
    fi
    
    echo ""
    print_info "Recommended RAM allocation for this system:"
    print_info "  Minimum: ${recommended_min}GB"
    print_info "  Maximum: ${recommended_max}GB"
    echo ""
    print_info "Guidelines:"
    echo "  • Light modpack (1-5 players): 2-4GB"
    echo "  • Medium modpack (5-10 players): 4-8GB"
    echo "  • Heavy modpack (10-20 players): 8-16GB"
    echo "  • Leave at least 2-4GB for your OS"
    echo ""
    
    echo -e "${CYAN}Memory Allocation Configuration${NC}"
    echo -e "This modpack requires good RAM allocation for optimal performance."
    echo ""
    
    # Ask user for RAM allocation
    if ask_yes_no "Use recommended settings (${recommended_min}GB min, ${recommended_max}GB max)?"; then
        MIN_MEMORY="${recommended_min}G"
        MAX_MEMORY="${recommended_max}G"
        print_success "Using: -Xms${MIN_MEMORY} -Xmx${MAX_MEMORY}"
    else
        echo ""
        echo -e "${YELLOW}Custom Memory Configuration${NC}"
        echo -e "Note: Minimum 2GB required, 4GB+ recommended for this modpack"
        echo ""
        
        while true; do
            read -p "$(echo -e ${CYAN}Enter minimum RAM in GB [2-${total_ram}]: ${NC})" min_input
            read -p "$(echo -e ${CYAN}Enter maximum RAM in GB [2-${total_ram}]: ${NC})" max_input
            
            # Validate input
            if [[ "$min_input" =~ ^[0-9]+$ ]] && [[ "$max_input" =~ ^[0-9]+$ ]]; then
                if [ "$min_input" -le "$max_input" ] && [ "$max_input" -le "$total_ram" ] && [ "$min_input" -ge 2 ]; then
                    MIN_MEMORY="${min_input}G"
                    MAX_MEMORY="${max_input}G"
                    print_success "Using: -Xms${MIN_MEMORY} -Xmx${MAX_MEMORY}"
                    break
                else
                    print_error "Invalid values. Min must be >= 2GB, Min <= Max, and Max <= ${total_ram}GB"
                fi
            else
                print_error "Please enter valid numbers"
            fi
        done
    fi
    
    echo ""
}

################################################################################
# Environment Detection
################################################################################

detect_environment() {
    print_header "Detecting Environment"
    
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        print_info "Detected: Linux"
        OS_TYPE="linux"
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        print_info "Detected: macOS"
        OS_TYPE="macos"
    else
        print_error "Unsupported operating system: $OSTYPE"
        exit 1
    fi
    
    print_success "Environment detected: $OS_TYPE"
}

################################################################################
# Setup Type Selection
################################################################################

select_setup_type() {
    print_header "Setup Type Selection"
    
    echo -e "${CYAN}Choose your setup type:${NC}"
    echo -e "  ${GREEN}1)${NC} Docker-based setup (macOS or Linux)"
    echo -e "  ${GREEN}2)${NC} Bare metal Linux server setup"
    echo -e "  ${GREEN}3)${NC} Exit"
    echo ""
    
    while true; do
        read -p "$(echo -e ${CYAN}Enter choice [1-3]: ${NC})" choice
        case $choice in
            1)
                SETUP_TYPE="docker"
                print_success "Selected: Docker-based setup"
                break
                ;;
            2)
                if [[ "$OS_TYPE" != "linux" ]]; then
                    print_error "Bare metal Linux setup requires Linux OS!"
                    continue
                fi
                SETUP_TYPE="linux"
                print_success "Selected: Bare metal Linux server setup"
                break
                ;;
            3)
                print_info "Exiting..."
                exit 0
                ;;
            *)
                print_error "Invalid choice. Please enter 1, 2, or 3."
                ;;
        esac
    done
}

################################################################################
# Prerequisites Check
################################################################################

check_prerequisites() {
    print_header "Checking Prerequisites"
    
    local missing_deps=()
    
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        # Check Docker
        if check_command docker; then
            DOCKER_VERSION=$(docker --version | cut -d' ' -f3 | cut -d',' -f1)
            print_success "Docker installed (version $DOCKER_VERSION)"
            
            # Check if Docker is running
            if docker info &> /dev/null; then
                print_success "Docker daemon is running"
            else
                print_error "Docker daemon is not running!"
                if ask_yes_no "Start Docker now?"; then
                    if [[ "$OS_TYPE" == "macos" ]]; then
                        open -a Docker
                        print_info "Waiting for Docker to start..."
                        sleep 10
                    else
                        sudo systemctl start docker
                    fi
                else
                    exit 1
                fi
            fi
        else
            print_error "Docker not installed"
            missing_deps+=("docker")
        fi
    else
        # Check Java for bare metal
        if check_command java; then
            JAVA_VERSION=$(java -version 2>&1 | head -n 1 | cut -d'"' -f2 | cut -d'.' -f1)
            if [[ "$JAVA_VERSION" -ge 21 ]]; then
                print_success "Java $JAVA_VERSION installed"
            else
                print_warning "Java $JAVA_VERSION found, but Java 21+ required"
                missing_deps+=("java21")
            fi
        else
            print_error "Java not installed"
            missing_deps+=("java21")
        fi
        
        # Check other utilities
        for cmd in wget curl screen; do
            if check_command $cmd; then
                print_success "$cmd installed"
            else
                print_warning "$cmd not installed"
                missing_deps+=("$cmd")
            fi
        done
    fi
    
    # Offer to install missing dependencies
    if [ ${#missing_deps[@]} -gt 0 ]; then
        echo ""
        print_warning "Missing dependencies: ${missing_deps[*]}"
        if ask_yes_no "Install missing dependencies?"; then
            install_dependencies "${missing_deps[@]}"
        else
            print_error "Cannot proceed without required dependencies"
            exit 1
        fi
    else
        print_success "All prerequisites satisfied!"
    fi
}

install_dependencies() {
    print_header "Installing Dependencies"
    
    local deps=("$@")
    
    for dep in "${deps[@]}"; do
        echo -e "\n${CYAN}Installing $dep...${NC}"
        
        case $dep in
            docker)
                if [[ "$OS_TYPE" == "macos" ]]; then
                    print_info "Please install Docker Desktop from: https://www.docker.com/products/docker-desktop"
                    print_info "After installation, restart this script."
                    exit 1
                else
                    sudo apt-get update
                    sudo apt-get install -y docker.io
                    sudo systemctl start docker
                    sudo systemctl enable docker
                    sudo usermod -aG docker $USER
                    print_success "Docker installed. Please log out and back in, then restart this script."
                    exit 0
                fi
                ;;
            java21)
                if [[ "$OS_TYPE" == "linux" ]]; then
                    sudo apt-get update
                    sudo apt-get install -y openjdk-21-jdk
                    print_success "Java 21 installed"
                else
                    print_info "Install Java 21 using: brew install openjdk@21"
                    exit 1
                fi
                ;;
            wget|curl|screen)
                if [[ "$OS_TYPE" == "linux" ]]; then
                    sudo apt-get install -y $dep
                    print_success "$dep installed"
                fi
                ;;
        esac
    done
}

################################################################################
# Docker Setup
################################################################################

setup_docker_environment() {
    print_header "Setting Up Docker Environment"
    
    # Check if container already exists
    if docker ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
        print_warning "Container '$CONTAINER_NAME' already exists"
        if ask_yes_no "Remove existing container and create new one?"; then
            docker stop $CONTAINER_NAME 2>/dev/null || true
            docker rm $CONTAINER_NAME 2>/dev/null || true
            print_success "Removed existing container"
        else
            print_info "Using existing container"
            return 0
        fi
    fi
    
    # Create server directory on host
    if [[ "$OS_TYPE" == "macos" ]]; then
        SERVER_DIR="$HOME/minecraft-fabric-server"
    else
        SERVER_DIR="$HOME/minecraft-fabric-server"
    fi
    
    mkdir -p "$SERVER_DIR/server-data"
    print_success "Created server directory: $SERVER_DIR"
    
    # Create Dockerfile
    print_info "Creating Dockerfile..."
    cat > "$SERVER_DIR/Dockerfile" << 'EOF'
FROM ubuntu:24.04

# Install dependencies
RUN apt-get update && \
    apt-get install -y \
    openjdk-21-jdk \
    wget \
    curl \
    vim \
    nano \
    screen \
    unzip \
    git && \
    apt-get clean

# Create minecraft user
RUN useradd -m -s /bin/bash minecraft

# Set working directory
USER minecraft
WORKDIR /home/minecraft

# Expose Minecraft port
EXPOSE 25565

CMD ["/bin/bash"]
EOF
    
    print_success "Dockerfile created"
    
    # Build Docker image
    print_info "Building Docker image (this may take a few minutes)..."
    cd "$SERVER_DIR"
    if docker build -t minecraft-fabric .; then
        print_success "Docker image built successfully"
    else
        print_error "Failed to build Docker image"
        exit 1
    fi
    
    # Run container
    print_info "Starting Docker container..."
    if docker run -d \
        --name $CONTAINER_NAME \
        -p 25565:25565 \
        -v "$SERVER_DIR/server-data:/home/minecraft/server" \
        -it \
        minecraft-fabric; then
        print_success "Container started: $CONTAINER_NAME"
        sleep 2
    else
        print_error "Failed to start container"
        exit 1
    fi
}

################################################################################
# Linux Server Setup
################################################################################

setup_linux_environment() {
    print_header "Setting Up Linux Server Environment"
    
    # Determine server directory
    SERVER_DIR="$HOME/check/minecraft-server"
    
    if [ -d "$SERVER_DIR" ]; then
        print_warning "Server directory already exists: $SERVER_DIR"
        if ask_yes_no "Use existing directory?"; then
            print_info "Using existing directory"
        else
            read -p "Enter new directory path: " new_dir
            SERVER_DIR="$new_dir"
            mkdir -p "$SERVER_DIR"
        fi
    else
        mkdir -p "$SERVER_DIR"
        print_success "Created server directory: $SERVER_DIR"
    fi
}

################################################################################
# Fabric Installation
################################################################################

install_fabric_server() {
    print_header "Installing Fabric Server"
    
    local work_dir
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        work_dir="/home/minecraft/server"
    else
        work_dir="$SERVER_DIR"
    fi
    
    # Check if Fabric is already installed
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        if docker exec $CONTAINER_NAME test -f $work_dir/fabric-server-launch.jar; then
            print_warning "Fabric server already installed"
            if ! ask_yes_no "Reinstall Fabric server?"; then
                print_info "Skipping Fabric installation"
                return 0
            fi
        fi
    else
        if [ -f "$work_dir/fabric-server-launch.jar" ]; then
            print_warning "Fabric server already installed"
            if ! ask_yes_no "Reinstall Fabric server?"; then
                print_info "Skipping Fabric installation"
                return 0
            fi
        fi
    fi
    
    # Download Fabric installer
    print_info "Downloading Fabric installer..."
    
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        docker exec $CONTAINER_NAME bash -c "cd $work_dir && curl -OL $FABRIC_INSTALLER_URL"
    else
        cd "$work_dir"
        curl -OL "$FABRIC_INSTALLER_URL"
    fi
    
    print_success "Fabric installer downloaded"
    
    # Install Fabric
    print_info "Installing Fabric for Minecraft $MINECRAFT_VERSION..."
    
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        docker exec $CONTAINER_NAME bash -c "cd $work_dir && java -jar fabric-installer-${FABRIC_INSTALLER_VERSION}.jar server -mcversion $MINECRAFT_VERSION -downloadMinecraft"
    else
        java -jar "$work_dir/fabric-installer-${FABRIC_INSTALLER_VERSION}.jar" server -mcversion $MINECRAFT_VERSION -downloadMinecraft
    fi
    
    print_success "Fabric server installed"
    
    # Accept EULA
    print_info "Accepting Minecraft EULA..."
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        docker exec $CONTAINER_NAME bash -c "echo 'eula=true' > $work_dir/eula.txt"
    else
        echo "eula=true" > "$work_dir/eula.txt"
    fi
    print_success "EULA accepted"
}

################################################################################
# Mod Installation
################################################################################

install_mods() {
    print_header "Installing Mods (${#MODS[@]} total)"
    
    local work_dir
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        work_dir="/home/minecraft/server"
    else
        work_dir="$SERVER_DIR"
    fi
    
    # Create mods directory
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        docker exec $CONTAINER_NAME mkdir -p "$work_dir/mods"
    else
        mkdir -p "$work_dir/mods"
    fi
    
    # Check existing mods
    local existing_mod_count=0
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        existing_mod_count=$(docker exec $CONTAINER_NAME bash -c "ls -1 $work_dir/mods/*.jar 2>/dev/null | wc -l" || echo 0)
    else
        existing_mod_count=$(ls -1 "$work_dir/mods"/*.jar 2>/dev/null | wc -l || echo 0)
    fi
    
    if [ "$existing_mod_count" -gt 0 ]; then
        print_warning "Found $existing_mod_count existing mod(s)"
        if ask_yes_no "Remove existing mods and reinstall?"; then
            if [[ "$SETUP_TYPE" == "docker" ]]; then
                docker exec $CONTAINER_NAME bash -c "rm -f $work_dir/mods/*.jar"
            else
                rm -f "$work_dir/mods"/*.jar
            fi
            print_info "Removed existing mods"
        else
            print_info "Keeping existing mods, adding new ones..."
        fi
    fi
    
    # Download mods
    local count=0
    local total=${#MODS[@]}
    
    for mod_url in "${MODS[@]}"; do
        count=$((count + 1))
        local mod_name=$(basename "$mod_url" | sed 's/%2B/+/g')
        
        echo -e "\n${CYAN}[$count/$total]${NC} Downloading: ${YELLOW}$mod_name${NC}"
        
        # Check if mod already exists
        if [[ "$SETUP_TYPE" == "docker" ]]; then
            if docker exec $CONTAINER_NAME test -f "$work_dir/mods/$mod_name"; then
                print_info "Already exists, skipping..."
                continue
            fi
            
            if docker exec $CONTAINER_NAME bash -c "cd $work_dir/mods && curl -LO '$mod_url'"; then
                print_success "Downloaded successfully"
            else
                print_error "Failed to download $mod_name"
            fi
        else
            if [ -f "$work_dir/mods/$mod_name" ]; then
                print_info "Already exists, skipping..."
                continue
            fi
            
            if curl -L -o "$work_dir/mods/$mod_name" "$mod_url"; then
                print_success "Downloaded successfully"
            else
                print_error "Failed to download $mod_name"
            fi
        fi
        
        sleep 0.5  # Be nice to Modrinth servers
    done
    
    print_success "All mods installed!"
    
    # Verify mod count
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        final_count=$(docker exec $CONTAINER_NAME bash -c "ls -1 $work_dir/mods/*.jar 2>/dev/null | wc -l")
    else
        final_count=$(ls -1 "$work_dir/mods"/*.jar 2>/dev/null | wc -l)
    fi
    
    print_info "Total mods installed: $final_count"
}

################################################################################
# Server Configuration
################################################################################

configure_server() {
    print_header "Configuring Server"
    
    local work_dir
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        work_dir="/home/minecraft/server"
    else
        work_dir="$SERVER_DIR"
    fi
    
    # Check if server.properties exists
    local props_exists=false
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        docker exec $CONTAINER_NAME test -f "$work_dir/server.properties" 2>/dev/null && props_exists=true
    else
        [ -f "$work_dir/server.properties" ] && props_exists=true
    fi
    
    # If server.properties doesn't exist, generate it first
    if ! $props_exists; then
        print_warning "server.properties not found. Generating configuration files..."
        print_info "Starting server briefly to generate files (this may take 30-60 seconds)..."
        echo ""
        
        if [[ "$SETUP_TYPE" == "docker" ]]; then
            # Docker: Start server in background with timeout
            print_info "Starting server in container..."
            docker exec -d $CONTAINER_NAME bash -c "cd $work_dir && java -Xms${MIN_MEMORY} -Xmx${MAX_MEMORY} -jar fabric-server-launch.jar nogui > /tmp/init.log 2>&1" 
            
            # Wait for server.properties with progress indicator
            local waited=0
            local max_wait=90
            echo -n "Waiting for server initialization"
            
            while [ $waited -lt $max_wait ]; do
                if docker exec $CONTAINER_NAME test -f "$work_dir/server.properties" 2>/dev/null; then
                    echo ""
                    print_success "Configuration files generated!"
                    
                    # Stop the server gracefully
                    docker exec $CONTAINER_NAME bash -c "cd $work_dir && screen -S minecraft -X stuff 'stop\n'" 2>/dev/null || true
                    sleep 3
                    
                    # Force kill if still running
                    docker exec $CONTAINER_NAME pkill -9 java 2>/dev/null || true
                    sleep 2
                    
                    props_exists=true
                    break
                fi
                
                sleep 3
                waited=$((waited + 3))
                echo -n "."
            done
            echo ""
            
            if ! $props_exists; then
                print_error "Timeout waiting for server initialization"
                print_info "Checking logs..."
                docker exec $CONTAINER_NAME cat /tmp/init.log 2>/dev/null | tail -20
                print_warning "You may need to manually start the server once to generate files"
                exit 1
            fi
            
        else
            # Linux: Start server directly with timeout
            print_info "Starting server..."
            cd "$work_dir"
            
            # Start server in background
            java -Xms${MIN_MEMORY} -Xmx${MAX_MEMORY} -jar fabric-server-launch.jar nogui > /tmp/server-init.log 2>&1 &
            local server_pid=$!
            
            # Wait for server.properties with progress indicator
            local waited=0
            local max_wait=90
            echo -n "Waiting for server initialization"
            
            while [ $waited -lt $max_wait ]; do
                if [ -f "$work_dir/server.properties" ]; then
                    echo ""
                    print_success "Configuration files generated!"
                    
                    # Stop the server
                    kill $server_pid 2>/dev/null || true
                    sleep 2
                    pkill -9 java 2>/dev/null || true
                    sleep 2
                    
                    props_exists=true
                    break
                fi
                
                # Check if process is still running
                if ! ps -p $server_pid > /dev/null 2>&1; then
                    echo ""
                    print_error "Server process died unexpectedly"
                    print_info "Checking logs..."
                    tail -20 /tmp/server-init.log
                    exit 1
                fi
                
                sleep 3
                waited=$((waited + 3))
                echo -n "."
            done
            echo ""
            
            if ! $props_exists; then
                print_error "Timeout waiting for server initialization"
                print_info "Checking logs..."
                tail -20 /tmp/server-init.log
                print_warning "You may need to manually start the server once to generate files"
                kill $server_pid 2>/dev/null || true
                pkill -9 java 2>/dev/null || true
                exit 1
            fi
        fi
    fi
    
    # Verify file now exists
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        if ! docker exec $CONTAINER_NAME test -f "$work_dir/server.properties" 2>/dev/null; then
            print_error "server.properties still not found after generation attempt"
            exit 1
        fi
    else
        if [ ! -f "$work_dir/server.properties" ]; then
            print_error "server.properties still not found after generation attempt"
            exit 1
        fi
    fi
    
    print_success "server.properties confirmed present"
    
    # Ask if user wants to reconfigure (if file existed before)
    if $props_exists && [ "$props_exists" != "false" ]; then
        if ! ask_yes_no "server.properties exists. Reconfigure?"; then
            print_info "Keeping existing configuration"
            create_start_script
            return
        fi
    fi
    
    # Now configure the properties file
    configure_server_properties
    
    # Create start script
    create_start_script
}

configure_server_properties() {
    print_info "Configuring server.properties..."
    
    local work_dir
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        work_dir="/home/minecraft/server"
    else
        work_dir="$SERVER_DIR"
    fi
    
    # Ask for configuration
    echo ""
    read -p "Server MOTD (default: 'A Fabric Minecraft Server'): " motd
    motd=${motd:-"A Fabric Minecraft Server"}
    
    read -p "Max players (default: 20): " max_players
    max_players=${max_players:-20}
    
    read -p "View distance (default: 10): " view_distance
    view_distance=${view_distance:-10}
    
    read -p "Simulation distance (default: 8): " sim_distance
    sim_distance=${sim_distance:-8}
    
    read -p "Difficulty (peaceful/easy/normal/hard, default: normal): " difficulty
    difficulty=${difficulty:-normal}
    
    read -p "Gamemode (survival/creative/adventure, default: survival): " gamemode
    gamemode=${gamemode:-survival}
    
    # Apply settings
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        docker exec $CONTAINER_NAME bash -c "sed -i 's/motd=.*/motd=$motd/' $work_dir/server.properties"
        docker exec $CONTAINER_NAME bash -c "sed -i 's/max-players=.*/max-players=$max_players/' $work_dir/server.properties"
        docker exec $CONTAINER_NAME bash -c "sed -i 's/view-distance=.*/view-distance=$view_distance/' $work_dir/server.properties"
        docker exec $CONTAINER_NAME bash -c "sed -i 's/simulation-distance=.*/simulation-distance=$sim_distance/' $work_dir/server.properties"
        docker exec $CONTAINER_NAME bash -c "sed -i 's/difficulty=.*/difficulty=$difficulty/' $work_dir/server.properties"
        docker exec $CONTAINER_NAME bash -c "sed -i 's/gamemode=.*/gamemode=$gamemode/' $work_dir/server.properties"
    else
        sed -i "s/motd=.*/motd=$motd/" "$work_dir/server.properties"
        sed -i "s/max-players=.*/max-players=$max_players/" "$work_dir/server.properties"
        sed -i "s/view-distance=.*/view-distance=$view_distance/" "$work_dir/server.properties"
        sed -i "s/simulation-distance=.*/simulation-distance=$sim_distance/" "$work_dir/server.properties"
        sed -i "s/difficulty=.*/difficulty=$difficulty/" "$work_dir/server.properties"
        sed -i "s/gamemode=.*/gamemode=$gamemode/" "$work_dir/server.properties"
    fi
    
    print_success "Server configured"
}

create_start_script() {
    print_info "Creating start script..."
    
    local work_dir
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        work_dir="/home/minecraft/server"
    else
        work_dir="$SERVER_DIR"
    fi
    
    local start_script="#!/bin/bash

# Optimized JVM flags for Fabric server
# Memory: ${MIN_MEMORY} to ${MAX_MEMORY}
java -Xms${MIN_MEMORY} -Xmx${MAX_MEMORY} \\
  -XX:+UseG1GC \\
  -XX:+ParallelRefProcEnabled \\
  -XX:MaxGCPauseMillis=200 \\
  -XX:+UnlockExperimentalVMOptions \\
  -XX:+DisableExplicitGC \\
  -XX:+AlwaysPreTouch \\
  -XX:G1NewSizePercent=30 \\
  -XX:G1MaxNewSizePercent=40 \\
  -XX:G1HeapRegionSize=8M \\
  -XX:G1ReservePercent=20 \\
  -XX:G1HeapWastePercent=5 \\
  -XX:G1MixedGCCountTarget=4 \\
  -XX:InitiatingHeapOccupancyPercent=15 \\
  -XX:G1MixedGCLiveThresholdPercent=90 \\
  -XX:G1RSetUpdatingPauseTimePercent=5 \\
  -XX:SurvivorRatio=32 \\
  -XX:+PerfDisableSharedMem \\
  -XX:MaxTenuringThreshold=1 \\
  -Dusing.aikars.flags=https://mcflags.emc.gs \\
  -Daikars.new.flags=true \\
  -jar fabric-server-launch.jar nogui
"
    
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        docker exec $CONTAINER_NAME bash -c "cat > $work_dir/start.sh << 'EOFSCRIPT'
$start_script
EOFSCRIPT"
        docker exec $CONTAINER_NAME chmod +x "$work_dir/start.sh"
    else
        echo "$start_script" > "$work_dir/start.sh"
        chmod +x "$work_dir/start.sh"
    fi
    
    print_success "Start script created"
}

################################################################################
# Systemd Service (Linux only)
################################################################################

create_systemd_service() {
    if [[ "$SETUP_TYPE" != "linux" ]]; then
        return
    fi
    
    print_header "Creating Systemd Service"
    
    if systemctl list-unit-files | grep -q "minecraft.service"; then
        print_warning "Systemd service already exists"
        if ! ask_yes_no "Recreate systemd service?"; then
            print_info "Skipping systemd service creation"
            return
        fi
        sudo systemctl stop minecraft 2>/dev/null || true
        sudo systemctl disable minecraft 2>/dev/null || true
    fi
    
    print_info "Creating systemd service..."
    
    sudo tee /etc/systemd/system/minecraft.service > /dev/null << EOF
[Unit]
Description=Minecraft Fabric Server
After=network.target

[Service]
Type=simple
User=$USER
WorkingDirectory=$SERVER_DIR
ExecStart=$SERVER_DIR/start.sh
Restart=on-failure
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF
    
    sudo systemctl daemon-reload
    sudo systemctl enable minecraft
    
    print_success "Systemd service created and enabled"
    
    if ask_yes_no "Start server now?"; then
        sudo systemctl start minecraft
        sleep 3
        sudo systemctl status minecraft --no-pager
    fi
}

################################################################################
# Firewall Configuration (Linux only)
################################################################################

configure_firewall() {
    if [[ "$SETUP_TYPE" != "linux" ]]; then
        return
    fi
    
    print_header "Configuring Firewall"
    
    if check_command ufw; then
        if sudo ufw status | grep -q "Status: active"; then
            print_info "UFW is active"
            
            if sudo ufw status | grep -q "25565"; then
                print_success "Port 25565 already allowed"
            else
                if ask_yes_no "Allow Minecraft port (25565) through firewall?"; then
                    sudo ufw allow 25565/tcp
                    sudo ufw allow 25565/udp
                    sudo ufw reload
                    print_success "Firewall configured"
                fi
            fi
        else
            print_info "UFW is installed but inactive"
            if ask_yes_no "Enable UFW and configure firewall?"; then
                sudo ufw allow 22/tcp  # SSH
                sudo ufw allow 25565/tcp
                sudo ufw allow 25565/udp
                sudo ufw --force enable
                print_success "Firewall enabled and configured"
            fi
        fi
    else
        print_warning "UFW not installed"
        if ask_yes_no "Install and configure UFW?"; then
            sudo apt-get install -y ufw
            sudo ufw allow 22/tcp
            sudo ufw allow 25565/tcp
            sudo ufw allow 25565/udp
            sudo ufw --force enable
            print_success "UFW installed and configured"
        fi
    fi
}

################################################################################
# Start Server
################################################################################

start_server() {
    print_header "Starting Minecraft Server"
    
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        print_info "Starting server in Docker container..."
        
        # Create screen session and start server
        docker exec -d $CONTAINER_NAME bash -c "cd /home/minecraft/server && screen -dmS minecraft ./start.sh"
        
        print_success "Server starting in background (screen session: minecraft)"
        print_info "Waiting for server to start..."
        sleep 10
        
        echo ""
        print_info "Checking server status..."
        docker exec $CONTAINER_NAME screen -S minecraft -X stuff 'list\n'
        sleep 2
        
        print_success "Server started!"
        echo ""
        print_info "To view server console:"
        echo -e "  ${YELLOW}docker exec -it $CONTAINER_NAME screen -r minecraft${NC}"
        echo -e "  (Detach with: Ctrl+A, then D)"
        echo ""
        print_info "To stop server:"
        echo -e "  ${YELLOW}docker exec $CONTAINER_NAME screen -S minecraft -X stuff 'stop\n'${NC}"
        
    else
        if systemctl is-enabled minecraft &>/dev/null; then
            print_info "Starting server via systemd..."
            sudo systemctl start minecraft
            sleep 5
            sudo systemctl status minecraft --no-pager
            print_success "Server started!"
            echo ""
            print_info "Useful commands:"
            echo -e "  ${YELLOW}sudo systemctl status minecraft${NC}  - Check status"
            echo -e "  ${YELLOW}sudo journalctl -u minecraft -f${NC}  - View logs"
            echo -e "  ${YELLOW}screen -r minecraft${NC}              - Attach to console"
        else
            print_info "Starting server in screen..."
            cd "$SERVER_DIR"
            screen -dmS minecraft ./start.sh
            print_success "Server starting in background (screen session: minecraft)"
            sleep 10
            echo ""
            print_info "To view server console:"
            echo -e "  ${YELLOW}screen -r minecraft${NC}"
            echo -e "  (Detach with: Ctrl+A, then D)"
        fi
    fi
}

################################################################################
# Final Summary
################################################################################

print_summary() {
    print_header "Setup Complete! 🎉"
    
    echo -e "${GREEN}Your Minecraft Fabric server is ready!${NC}\n"
    
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        echo -e "${CYAN}Server Type:${NC} Docker Container"
        echo -e "${CYAN}Container Name:${NC} $CONTAINER_NAME"
        echo -e "${CYAN}Server Directory:${NC} $SERVER_DIR/server-data"
        echo ""
        echo -e "${YELLOW}Connection Info:${NC}"
        echo -e "  Local: ${GREEN}localhost:25565${NC}"
        echo -e "  LAN: ${GREEN}$(hostname -I | awk '{print $1}' 2>/dev/null || ipconfig getifaddr en0 2>/dev/null || echo "YOUR_LOCAL_IP"):25565${NC}"
        echo ""
        echo -e "${YELLOW}Useful Commands:${NC}"
        echo -e "  View logs: ${CYAN}docker logs -f $CONTAINER_NAME${NC}"
        echo -e "  Console: ${CYAN}docker exec -it $CONTAINER_NAME screen -r minecraft${NC}"
        echo -e "  Stop: ${CYAN}docker stop $CONTAINER_NAME${NC}"
        echo -e "  Start: ${CYAN}docker start $CONTAINER_NAME${NC}"
        echo -e "  Restart: ${CYAN}docker restart $CONTAINER_NAME${NC}"
    else
        echo -e "${CYAN}Server Type:${NC} Bare Metal Linux"
        echo -e "${CYAN}Server Directory:${NC} $SERVER_DIR"
        echo ""
        echo -e "${YELLOW}Connection Info:${NC}"
        echo -e "  Local: ${GREEN}localhost:25565${NC}"
        echo -e "  LAN: ${GREEN}$(hostname -I | awk '{print $1}'):25565${NC}"
        echo ""
        echo -e "${YELLOW}Useful Commands:${NC}"
        echo -e "  Start: ${CYAN}sudo systemctl start minecraft${NC}"
        echo -e "  Stop: ${CYAN}sudo systemctl stop minecraft${NC}"
        echo -e "  Restart: ${CYAN}sudo systemctl restart minecraft${NC}"
        echo -e "  Status: ${CYAN}sudo systemctl status minecraft${NC}"
        echo -e "  Logs: ${CYAN}sudo journalctl -u minecraft -f${NC}"
        echo -e "  Console: ${CYAN}screen -r minecraft${NC}"
    fi
    
    echo ""
    echo -e "${YELLOW}Installed Mods:${NC} ${#MODS[@]}"
    echo -e "${CYAN}  • Lithium (Performance)${NC}"
    echo -e "${CYAN}  • Sodium (Rendering)${NC}"
    echo -e "${CYAN}  • Terralith (World Gen)${NC}"
    echo -e "${CYAN}  • JourneyMap (Minimap)${NC}"
    echo -e "${CYAN}  • And ${#MODS[@]} more...${NC}"
    
    echo ""
    echo -e "${YELLOW}Memory Allocation:${NC} ${MIN_MEMORY} (min) / ${MAX_MEMORY} (max)"
    
    echo ""
    echo -e "${YELLOW}Next Steps:${NC}"
    echo -e "  1. Connect to server in Minecraft"
    echo -e "  2. Make yourself admin: ${CYAN}op YourUsername${NC}"
    echo -e "  3. Enjoy your modded server! 🎮"
    
    if [[ "$SETUP_TYPE" == "linux" ]]; then
        echo ""
        echo -e "${YELLOW}Public Access:${NC}"
        echo -e "  • Configure port forwarding on router (port 25565)"
        echo -e "  • Share your public IP with friends"
        echo -e "  • See guide for security best practices"
    fi
    
    echo ""
    print_success "Have fun! 🚀"
}

################################################################################
# Main Execution
################################################################################

main() {
    clear
    
    print_header "Minecraft Fabric Server Setup Script"
    echo -e "${CYAN}This script will set up a complete Fabric Minecraft server${NC}"
    echo -e "${CYAN}with all specified mods automatically installed.${NC}"
    echo ""
    
    press_enter
    
    # Run setup steps with error handling
    detect_environment || { print_error "Failed to detect environment"; exit 1; }
    select_setup_type || { print_error "Failed to select setup type"; exit 1; }
    configure_memory || { print_error "Failed to configure memory"; exit 1; }
    check_prerequisites || { print_error "Failed prerequisite check"; exit 1; }
    
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        setup_docker_environment || { print_error "Failed to setup Docker environment"; exit 1; }
    else
        setup_linux_environment || { print_error "Failed to setup Linux environment"; exit 1; }
    fi
    
    install_fabric_server || { print_error "Failed to install Fabric server"; exit 1; }
    install_mods || { print_error "Failed to install mods"; exit 1; }
    
    # Configure server (this is where the fix is applied)
    configure_server || { 
        print_error "Failed to configure server"
        echo ""
        print_warning "Troubleshooting tips:"
        echo "  1. Check if Java 21 is properly installed"
        echo "  2. Verify EULA was accepted"
        echo "  3. Check available disk space"
        echo "  4. Review logs at /tmp/server-init.log"
        echo ""
        if ask_yes_no "Do you want to see the initialization logs?"; then
            if [[ "$SETUP_TYPE" == "docker" ]]; then
                docker exec $CONTAINER_NAME cat /tmp/init.log 2>/dev/null || echo "No logs found"
            else
                cat /tmp/server-init.log 2>/dev/null || echo "No logs found"
            fi
        fi
        exit 1
    }
    
    if [[ "$SETUP_TYPE" == "linux" ]]; then
        create_systemd_service
        configure_firewall
    fi
    
    if ask_yes_no "Start server now?"; then
        start_server
    fi
    
    print_summary
    
    echo ""
    print_info "Setup log saved to: $(pwd)/minecraft-setup.log"
}

# Execute main function
main 2>&1 | tee minecraft-setup.log
