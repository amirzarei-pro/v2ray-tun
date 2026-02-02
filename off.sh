#!/usr/bin/env bash
set -euo pipefail

CHAIN="V2RAY"

# Remove hooks (if exist)
iptables -t nat -D OUTPUT -p tcp -j "$CHAIN" 2>/dev/null || true
iptables -t nat -D PREROUTING -p tcp -j "$CHAIN" 2>/dev/null || true

# Remove Docker interface specific rules
if ip link show docker0 &>/dev/null; then
  iptables -t nat -D PREROUTING -i docker0 -p tcp -j "$CHAIN" 2>/dev/null || true
fi
for iface in $(ip -o link show | awk -F': ' '{print $2}' | grep '^br-'); do
  iptables -t nat -D PREROUTING -i "$iface" -p tcp -j "$CHAIN" 2>/dev/null || true
done

# Flush and delete chain
iptables -t nat -F "$CHAIN" 2>/dev/null || true
iptables -t nat -X "$CHAIN" 2>/dev/null || true

# Optional: stop v2ray service (comment this out if you want v2ray to keep running for SOCKS usage)
systemctl stop v2ray >/dev/null 2>&1 || true

echo "🛑 V2Ray tunnel OFF (iptables removed)."
