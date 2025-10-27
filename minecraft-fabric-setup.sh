#!/bin/bash

################################################################################
# Minecraft Fabric Server Setup Script
# Supports: Docker (macOS) and Bare Metal Linux
# Author: Automated Setup Script
# Version: 1.0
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
MIN_RAM=""
MAX_RAM=""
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
# Environment Detection
################################################################################

detect_system_memory() {
    print_header "Detecting System Memory"
    
    local total_memory_mb=0
    
    if [[ "$OS_TYPE" == "linux" ]]; then
        # Get total memory in MB
        total_memory_mb=$(free -m | awk '/^Mem:/{print $2}')
    elif [[ "$OS_TYPE" == "macos" ]]; then
        # Get total memory in bytes, convert to MB
        local total_memory_bytes=$(sysctl -n hw.memsize)
        total_memory_mb=$((total_memory_bytes / 1024 / 1024))
    fi
    
    print_info "Total system memory: ${total_memory_mb}MB ($(echo "scale=1; $total_memory_mb/1024" | bc)GB)"
    
    # Calculate recommended memory allocation
    # Leave 2GB for OS, allocate 50-75% of remaining to Minecraft
    local available_for_mc=$((total_memory_mb - 2048))
    
    if [ $available_for_mc -lt 2048 ]; then
        print_error "Insufficient memory! At least 4GB total RAM required."
        print_error "Found: ${total_memory_mb}MB"
        exit 1
    fi
    
    # Recommended: 25% min, 50-75% max of available memory
    local recommended_min=$((available_for_mc / 4))
    local recommended_max=$((available_for_mc * 3 / 4))
    
    # Round to nearest GB
    recommended_min=$(((recommended_min + 512) / 1024))
    recommended_max=$(((recommended_max + 512) / 1024))
    
    # Ensure minimums
    if [ $recommended_min -lt 2 ]; then
        recommended_min=2
    fi
    if [ $recommended_max -lt 4 ]; then
        recommended_max=4
    fi
    
    print_info "Recommended allocation: ${recommended_min}G (min) to ${recommended_max}G (max)"
    echo ""
}

configure_memory() {
    detect_system_memory
    
    echo -e "${CYAN}Memory Allocation Configuration${NC}"
    echo -e "This modpack requires good RAM allocation for optimal performance."
    echo ""
    
    if ask_yes_no "Use recommended memory settings?"; then
        MIN_MEMORY="${recommended_min}G"
        MAX_MEMORY="${recommended_max}G"
        print_success "Using: ${MIN_MEMORY} (min) / ${MAX_MEMORY} (max)"
    else
        echo ""
        echo -e "${YELLOW}Custom Memory Configuration${NC}"
        echo -e "Note: Minimum 2G required, 4G+ recommended for this modpack"
        echo ""
        
        while true; do
            read -p "$(echo -e ${CYAN}Minimum memory [e.g., 2G, 4G]: ${NC})" min_mem
            if [[ $min_mem =~ ^[0-9]+G$ ]]; then
                local min_num=$(echo $min_mem | sed 's/G//')
                if [ $min_num -ge 2 ]; then
                    MIN_MEMORY=$min_mem
                    break
                else
                    print_error "Minimum must be at least 2G"
                fi
            else
                print_error "Invalid format. Use format like: 2G, 4G, 8G"
            fi
        done
        
        while true; do
            read -p "$(echo -e ${CYAN}Maximum memory [e.g., 4G, 8G, 12G]: ${NC})" max_mem
            if [[ $max_mem =~ ^[0-9]+G$ ]]; then
                local max_num=$(echo $max_mem | sed 's/G//')
                local min_num=$(echo $MIN_MEMORY | sed 's/G//')
                if [ $max_num -ge $min_num ]; then
                    MAX_MEMORY=$max_mem
                    break
                else
                    print_error "Maximum must be >= minimum ($MIN_MEMORY)"
                fi
            else
                print_error "Invalid format. Use format like: 4G, 8G, 12G"
            fi
        done
        
        print_success "Using: ${MIN_MEMORY} (min) / ${MAX_MEMORY} (max)"
    fi
    
    echo ""
}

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
    SERVER_DIR="$HOME/minecraft-server"
    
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
        docker exec $CONTAINER_NAME test -f "$work_dir/server.properties" && props_exists=true
    else
        [ -f "$work_dir/server.properties" ] && props_exists=true
    fi
    
    if $props_exists; then
        print_warning "server.properties already exists"
        if ! ask_yes_no "Reconfigure server.properties?"; then
            print_info "Keeping existing configuration"
        else
            configure_server_properties
        fi
    else
        # Need to start server once to generate files
        print_info "Starting server briefly to generate configuration files..."
        
        if [[ "$SETUP_TYPE" == "docker" ]]; then
            docker exec -d $CONTAINER_NAME bash -c "cd $work_dir && timeout 30 java -Xms2G -Xmx4G -jar fabric-server-launch.jar nogui" || true
            sleep 35
            docker exec $CONTAINER_NAME pkill -9 java || true
        else
            cd "$work_dir"
            timeout 30 java -Xms2G -Xmx4G -jar fabric-server-launch.jar nogui || true
            pkill -9 java || true
        fi
        
        print_success "Configuration files generated"
        configure_server_properties
    fi
    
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
    
    # Run setup steps
    detect_environment
    select_setup_type
    configure_memory
    check_prerequisites
    
    if [[ "$SETUP_TYPE" == "docker" ]]; then
        setup_docker_environment
    else
        setup_linux_environment
    fi
    
    install_fabric_server
    install_mods
    configure_server
    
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
