#!/usr/bin/env bash
#
# V2Ray TUN Uninstallation Script
#

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

INSTALL_DIR="/opt/v2ray-tun"

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

check_root() {
    if [[ $EUID -ne 0 ]]; then
        echo -e "${RED}[ERROR]${NC} This script must be run as root (sudo)"
        exit 1
    fi
}

main() {
    check_root
    
    echo ""
    echo -e "${YELLOW}This will uninstall V2Ray TUN scripts.${NC}"
    echo -e "${YELLOW}V2Ray core will NOT be removed.${NC}"
    echo ""
    read -p "Are you sure? [y/N]: " -n 1 -r
    echo
    
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Cancelled."
        exit 0
    fi
    
    # Disable tunnel first
    log_info "Disabling tunnel..."
    "$INSTALL_DIR/v2ray-tunnel-off.sh" 2>/dev/null || true
    
    # Stop and disable service
    log_info "Removing systemd service..."
    systemctl stop v2ray-tunnel 2>/dev/null || true
    systemctl disable v2ray-tunnel 2>/dev/null || true
    rm -f /etc/systemd/system/v2ray-tunnel.service
    systemctl daemon-reload
    
    # Remove symlinks
    log_info "Removing symlinks..."
    rm -f /usr/local/bin/v2ray-apply-vless
    rm -f /usr/local/bin/v2ray-tunnel-on
    rm -f /usr/local/bin/v2ray-tunnel-off
    
    # Remove install directory (optional)
    read -p "Remove scripts from $INSTALL_DIR? [y/N]: " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        rm -rf "$INSTALL_DIR"
        log_info "Scripts removed ✓"
    fi
    
    echo ""
    log_info "Uninstallation complete!"
    echo ""
    log_warn "To also remove V2Ray core, run:"
    echo "  bash <(curl -L https://raw.githubusercontent.com/v2fly/fhs-install-v2ray/master/install-release.sh) --remove"
    echo ""
}

main "$@"
