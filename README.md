# V2Ray TUN - Transparent Proxy for Linux

A lightweight set of scripts to configure **V2Ray** as a transparent TCP proxy on Linux (Ubuntu/Debian). Route all your system's outgoing TCP traffic through a VLESS proxy server with a single command.

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Platform](https://img.shields.io/badge/platform-Linux-green.svg)
![V2Ray](https://img.shields.io/badge/V2Ray-5.x-orange.svg)

**🇬🇧 English** | **[🇮🇷 فارسی](README.fa.md)**

## ✨ Features

- 🚀 **One-command setup** - Apply VLESS config from a URL
- 🔒 **Transparent proxy** - All TCP traffic routed through V2Ray
- 🛡️ **SSH-safe** - Preserves SSH connections (won't lock you out)
- ⚙️ **Systemd integration** - Run as a system service
- 🔄 **Easy toggle** - Turn tunnel on/off with simple scripts
- 📦 **No dependencies** - Just bash, iptables, and V2Ray

## 📋 Table of Contents

- [Requirements](#-requirements)
- [Installation](#-installation)
- [Quick Start](#-quick-start)
- [Usage](#-usage)
- [Systemd Service](#-systemd-service)
- [Configuration](#-configuration)
- [Troubleshooting](#-troubleshooting)
- [License](#-license)

## 📦 Requirements

- Ubuntu 20.04+ / Debian 11+ (or any Linux with systemd)
- Root access (sudo)
- Xray-core or V2Ray Core 5.x
- Python 3.6+
- iptables
- curl, unzip

## 🔧 Installation

### Step 1: Install Xray Core (Recommended)

Xray is an enhanced fork of V2Ray with better performance and more features.

```bash
# Update system packages first
sudo apt update && sudo apt upgrade -y

# Install required dependencies
sudo apt install -y curl unzip

# Download and run official Xray install script
sudo bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install

# Verify installation
xray version

# Enable xray service
sudo systemctl enable xray
```

**Alternative: Install V2Ray Core (if you prefer V2Ray)**

```bash
# Download and run official V2Ray install script
bash <(curl -L https://raw.githubusercontent.com/v2fly/fhs-install-v2ray/master/install-release.sh)

# Verify installation
v2ray version

# Enable v2ray service
sudo systemctl enable v2ray
```

> **Note:** This project works with both Xray and V2Ray. Xray is recommended for better VLESS/XTLS support.

### Step 2: Clone this repository

```bash
cd /opt
sudo git clone https://github.com/amirzarei-pro/v2ray-tunnel.git
cd v2ray-tunnel

# Make scripts executable
sudo chmod +x *.sh
```

### Step 3: (Optional) Install as systemd service

```bash
sudo ./install.sh
```

## 🚀 Quick Start

```bash
# 1. Apply your VLESS configuration
sudo ./apply-vless.sh 'vless://uuid@server:port?type=tcp&security=none'

# 2. Enable transparent proxy
sudo ./on.sh

# 3. Check your public IP (should show proxy server IP)
curl ifconfig.me

# 4. Disable transparent proxy when done
sudo ./off.sh
```

## 📖 Usage

### Apply VLESS Configuration

Convert a VLESS URL to V2Ray config and apply it:

```bash
sudo ./apply-vless.sh 'vless://YOUR_UUID@your-server.com:443?type=ws&security=tls&path=/ws'
```

**Supported VLESS URL parameters:**
| Parameter | Description | Default |
|-----------|-------------|---------|
| `type` | Transport type (tcp, ws) | tcp |
| `security` | Security layer (none, tls) | none |
| `path` | WebSocket/HTTP path | / |
| `host` | Host header | server address |
| `headerType` | Header type (none, http) | none |
| `encryption` | Encryption method | none |

### Enable Tunnel

Start V2Ray and configure iptables to redirect all TCP traffic:

```bash
sudo ./on.sh
```

This will:
- Start the V2Ray service
- Create iptables NAT rules
- Redirect all outgoing TCP to V2Ray
- Preserve SSH and local connections
- Show your new public IP

### Disable Tunnel

Remove iptables rules and stop V2Ray:

```bash
sudo ./off.sh
```

## 🔌 Systemd Service

### Install Service

```bash
# Copy service file
sudo cp v2ray-tunnel.service /etc/systemd/system/

# Reload systemd
sudo systemctl daemon-reload

# Enable on boot
sudo systemctl enable v2ray-tunnel

# Start service
sudo systemctl start v2ray-tunnel
```

### Service Commands

```bash
# Start tunnel
sudo systemctl start v2ray-tunnel

# Stop tunnel
sudo systemctl stop v2ray-tunnel

# Restart tunnel
sudo systemctl restart v2ray-tunnel

# Check status
sudo systemctl status v2ray-tunnel

# View logs
sudo journalctl -u v2ray-tunnel -f
```

### Disable Auto-start

```bash
sudo systemctl disable v2ray-tunnel
```

## ⚙️ Configuration

### Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `CONFIG_PATH` | V2Ray config file path | `/usr/local/etc/v2ray/config.json` |
| `TPROXY_PORT` | Transparent proxy port | `12345` |
| `SOCKS_PORT` | SOCKS5 proxy port | `10808` |
| `MARK` | iptables mark (avoid loops) | `255` |
| `TPORT` | Tunnel redirect port | `12345` |

**Example with custom ports:**

```bash
TPROXY_PORT=12380 SOCKS_PORT=1080 sudo ./apply-vless.sh 'vless://...'
TPORT=12380 sudo ./on.sh
```

### V2Ray Config Location

The generated config is saved to: `/usr/local/etc/v2ray/config.json`

Backups are created automatically with timestamps.

## 🔍 Troubleshooting

### Check if tunnel is active

```bash
# List iptables rules
sudo iptables -t nat -L V2RAY -n -v

# Check V2Ray status
sudo systemctl status v2ray

# Test connectivity
curl -v ifconfig.me
```

### Common Issues

#### 1. "Connection refused" or timeout

```bash
# Check V2Ray is running
sudo systemctl status v2ray

# Check V2Ray logs
sudo journalctl -u v2ray -n 50

# Test config validity
sudo v2ray test -c /usr/local/etc/v2ray/config.json
```

#### 2. SSH connection drops

The scripts are designed to preserve SSH. If issues occur:

```bash
# Disable tunnel immediately
sudo iptables -t nat -F V2RAY
sudo iptables -t nat -D OUTPUT -p tcp -j V2RAY
```

#### 3. Reset everything

```bash
sudo ./off.sh
sudo systemctl stop v2ray
sudo rm /usr/local/etc/v2ray/config.json
```

#### 4. DNS not resolving

The config uses `1.1.1.1` and `8.8.8.8`. For custom DNS:

```bash
# Edit the generated config
sudo nano /usr/local/etc/v2ray/config.json
# Modify the "dns" section
sudo systemctl restart v2ray
```

### View Logs

```bash
# V2Ray logs
sudo journalctl -u v2ray -f

# Tunnel service logs
sudo journalctl -u v2ray-tunnel -f
```

## 📁 File Structure

```
v2ray-tun/
├── README.md              # This file
├── LICENSE                # MIT License
├── install.sh             # Installation script
├── uninstall.sh           # Uninstallation script
├── apply-vless.sh         # Convert VLESS URL to config
├── on.sh                  # Enable transparent proxy
├── off.sh                 # Disable transparent proxy
└── v2ray-tunnel.service   # Systemd service file
```

## 🔐 Security Notes

- Always use TLS (`security=tls`) in production
- The SOCKS proxy (port 10808) only binds to localhost
- iptables rules only affect OUTPUT chain (outgoing traffic)
- Inbound services (web servers, SSH) are not affected
- Config backups are created before each update

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- [Xray Project](https://github.com/XTLS/Xray-core) - Enhanced V2Ray fork
- [V2Ray Project](https://www.v2fly.org/)
- [XTLS/Xray-install](https://github.com/XTLS/Xray-install) - Xray installation script
- [v2fly/fhs-install-v2ray](https://github.com/v2fly/fhs-install-v2ray)

---

**⚠️ Disclaimer:** This tool is for educational and legitimate privacy purposes only. Users are responsible for compliance with local laws and regulations.
