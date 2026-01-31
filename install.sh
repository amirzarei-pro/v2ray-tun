#!/usr/bin/env bash
#
# V2Ray TUN Installation Script
# Installs V2Ray and sets up the tunnel service
#

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="/opt/v2ray-tun"

print_banner() {
    echo -e "${BLUE}"
    echo "╔═══════════════════════════════════════════╗"
    echo "║       V2Ray TUN - Installation Script     ║"
    echo "╚═══════════════════════════════════════════╝"
    echo -e "${NC}"
}

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

check_root() {
    if [[ $EUID -ne 0 ]]; then
        log_error "This script must be run as root (sudo)"
        exit 1
    fi
}

check_os() {
    if [[ ! -f /etc/os-release ]]; then
        log_error "Unsupported operating system"
        exit 1
    fi
    
    . /etc/os-release
    log_info "Detected OS: $PRETTY_NAME"
}

install_dependencies() {
    log_info "Installing dependencies..."
    
    apt-get update -qq
    apt-get install -y -qq curl wget unzip python3 iptables ca-certificates
    
    log_info "Dependencies installed ✓"
}

install_xray() {
    log_info "Installing Xray Core..."
    
    # Download and run official Xray install script
    bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install
    
    # Verify installation
    if command -v xray &> /dev/null; then
        log_info "Xray installed: $(xray version | head -1)"
        systemctl enable xray
        log_info "Xray service enabled ✓"
        return 0
    else
        log_error "Xray installation failed"
        return 1
    fi
}

install_v2ray() {
    log_info "Installing V2Ray Core..."
    
    bash <(curl -L https://raw.githubusercontent.com/v2fly/fhs-install-v2ray/master/install-release.sh)
    
    if command -v v2ray &> /dev/null; then
        log_info "V2Ray installed: $(v2ray version | head -1)"
        systemctl enable v2ray
        log_info "V2Ray service enabled ✓"
        return 0
    else
        log_error "V2Ray installation failed"
        return 1
    fi
}

install_core() {
    # Check if Xray or V2Ray is already installed
    if command -v xray &> /dev/null; then
        log_info "Xray is already installed: $(xray version | head -1)"
        read -p "Do you want to reinstall/update Xray? [y/N]: " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            return
        fi
    elif command -v v2ray &> /dev/null; then
        log_info "V2Ray is already installed: $(v2ray version | head -1)"
        read -p "Do you want to reinstall/update? [y/N]: " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            return
        fi
    fi

    echo ""
    echo -e "${YELLOW}Select proxy core to install:${NC}"
    echo "  1) Xray (Recommended - better VLESS/XTLS support)"
    echo "  2) V2Ray (Original)"
    echo ""
    read -p "Enter choice [1-2] (default: 1): " -n 1 -r choice
    echo ""
    
    case "${choice:-1}" in
        1)
            install_xray
            ;;
        2)
            install_v2ray
            ;;
        *)
            log_warn "Invalid choice, installing Xray..."
            install_xray
            ;;
    esac
}

install_scripts() {
    log_info "Installing scripts to $INSTALL_DIR..."
    
    # Create install directory if different from script location
    if [[ "$SCRIPT_DIR" != "$INSTALL_DIR" ]]; then
        mkdir -p "$INSTALL_DIR"
        cp -f "$SCRIPT_DIR/apply-vless.sh" "$INSTALL_DIR/"
        cp -f "$SCRIPT_DIR/on.sh" "$INSTALL_DIR/"
        cp -f "$SCRIPT_DIR/off.sh" "$INSTALL_DIR/"
    fi
    
    # Make scripts executable
    chmod +x "$INSTALL_DIR"/*.sh
    
    log_info "Scripts installed ✓"
}

install_service() {
    log_info "Installing systemd service..."
    
    # Detect which core is installed (prefer Xray)
    local CORE_SERVICE="v2ray.service"
    if command -v xray &> /dev/null; then
        CORE_SERVICE="xray.service"
    fi
    
    # Update service file with correct path
    cat > /etc/systemd/system/v2ray-tunnel.service << EOF
[Unit]
Description=V2Ray/Xray Transparent Proxy Tunnel
Documentation=https://github.com/amirzarei-pro/v2ray-tunnel
After=network-online.target $CORE_SERVICE
Wants=network-online.target
Requires=$CORE_SERVICE

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=$INSTALL_DIR/on.sh
ExecStop=$INSTALL_DIR/off.sh

[Install]
WantedBy=multi-user.target
EOF

    # Reload systemd
    systemctl daemon-reload
    
    log_info "Systemd service installed (depends on $CORE_SERVICE) ✓"
}

create_symlinks() {
    log_info "Creating command symlinks..."
    
    ln -sf "$INSTALL_DIR/apply-vless.sh" /usr/local/bin/v2ray-apply-vless
    ln -sf "$INSTALL_DIR/on.sh" /usr/local/bin/v2ray-tunnel-on
    ln -sf "$INSTALL_DIR/off.sh" /usr/local/bin/v2ray-tunnel-off
    
    log_info "Symlinks created ✓"
}

print_usage() {
    echo ""
    echo -e "${GREEN}════════════════════════════════════════════════════════════${NC}"
    echo -e "${GREEN}                  Installation Complete!                     ${NC}"
    echo -e "${GREEN}════════════════════════════════════════════════════════════${NC}"
    echo ""
    echo -e "${YELLOW}Quick Start:${NC}"
    echo ""
    echo "  1. Apply your VLESS configuration:"
    echo -e "     ${BLUE}sudo v2ray-apply-vless 'vless://uuid@server:port?...'${NC}"
    echo ""
    echo "  2. Enable the tunnel:"
    echo -e "     ${BLUE}sudo v2ray-tunnel-on${NC}"
    echo ""
    echo "  3. Verify your IP changed:"
    echo -e "     ${BLUE}curl ifconfig.me${NC}"
    echo ""
    echo "  4. Disable the tunnel:"
    echo -e "     ${BLUE}sudo v2ray-tunnel-off${NC}"
    echo ""
    echo -e "${YELLOW}Systemd Service Commands:${NC}"
    echo ""
    echo -e "  Start:   ${BLUE}sudo systemctl start v2ray-tunnel${NC}"
    echo -e "  Stop:    ${BLUE}sudo systemctl stop v2ray-tunnel${NC}"
    echo -e "  Status:  ${BLUE}sudo systemctl status v2ray-tunnel${NC}"
    echo -e "  Enable:  ${BLUE}sudo systemctl enable v2ray-tunnel${NC} (auto-start on boot)"
    echo ""
    echo -e "${YELLOW}Files:${NC}"
    echo "  Scripts:  $INSTALL_DIR/"
    echo "  Config:   /usr/local/etc/v2ray/config.json"
    echo "  Service:  /etc/systemd/system/v2ray-tunnel.service"
    echo ""
}

main() {
    print_banner
    check_root
    check_os
    
    echo ""
    log_info "Starting installation..."
    echo ""
    
    install_dependencies
    install_core
    install_scripts
    install_service
    create_symlinks
    
    print_usage
}

main "$@"
