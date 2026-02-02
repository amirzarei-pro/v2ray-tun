#!/usr/bin/env bash
set -euo pipefail

TPORT="${TPORT:-12345}"   # dokodemo-door port
MARK="${MARK:-255}"       # must match sockopt.mark in v2ray outbounds (255 => 0xff)
CHAIN="V2RAY"

# Ensure v2ray is running
systemctl start v2ray >/dev/null 2>&1 || true

# Create or flush chain
iptables -t nat -N "$CHAIN" 2>/dev/null || true
iptables -t nat -F "$CHAIN"

# Bypass reserved/local ranges
for NET in 0.0.0.0/8 10.0.0.0/8 127.0.0.0/8 169.254.0.0/16 172.16.0.0/12 192.168.0.0/16 224.0.0.0/4 240.0.0.0/4; do
  iptables -t nat -A "$CHAIN" -d "$NET" -j RETURN
done

# Avoid loop: don't re-capture packets marked by v2ray
iptables -t nat -A "$CHAIN" -p tcp -m mark --mark "0x$(printf '%x' "$MARK")" -j RETURN

# Keep current SSH session stable (outgoing from sshd replies)
iptables -t nat -A "$CHAIN" -p tcp --sport 22 -j RETURN

# IMPORTANT: Do NOT touch inbound services (80/443/22) -> we only tunnel OUTPUT.
# Redirect all remaining host TCP to v2ray inbound
iptables -t nat -A "$CHAIN" -p tcp -j REDIRECT --to-ports "$TPORT"

# Hook ONLY into OUTPUT (host traffic)
iptables -t nat -C OUTPUT -p tcp -j "$CHAIN" 2>/dev/null || iptables -t nat -A OUTPUT -p tcp -j "$CHAIN"

# Hook PREROUTING for Docker container traffic (from docker0 bridge interface)
# This captures outgoing traffic from Docker containers
if ip link show docker0 &>/dev/null; then
  iptables -t nat -C PREROUTING -i docker0 -p tcp -j "$CHAIN" 2>/dev/null || \
    iptables -t nat -A PREROUTING -i docker0 -p tcp -j "$CHAIN"
  echo "🐳 Docker traffic tunneling enabled (interface: docker0)"
fi

# Also check for br- interfaces (Docker custom networks)
for iface in $(ip -o link show | awk -F': ' '{print $2}' | grep '^br-'); do
  iptables -t nat -C PREROUTING -i "$iface" -p tcp -j "$CHAIN" 2>/dev/null || \
    iptables -t nat -A PREROUTING -i "$iface" -p tcp -j "$CHAIN"
  echo "🐳 Docker traffic tunneling enabled (interface: $iface)"
done

echo "✅ V2Ray tunnel ON (TCP). Port=$TPORT Mark=$MARK"

echo "\n-----------------------------\n"

URL="https://ifconfig.me"
TIMEOUT=15

echo "Sending request to $URL (timeout: ${TIMEOUT}s)"

curl -s --max-time $TIMEOUT $URL > /tmp/curl_result.txt &
CURL_PID=$!

for ((i=1; i<=TIMEOUT; i++)); do
    if ! kill -0 $CURL_PID 2>/dev/null; then
        break
    fi
    echo "⏳ waiting... $i second(s)"
    sleep 1
done

wait $CURL_PID
EXIT_CODE=$?

if [ $EXIT_CODE -eq 0 ]; then
    IP=$(cat /tmp/curl_result.txt)
    echo "✅ Success - IP: $IP"
elif [ $EXIT_CODE -eq 28 ]; then
    echo "⏱ Timeout after ${TIMEOUT}s"
else
    echo "❌ Error (exit code: $EXIT_CODE)"
fi

rm -f /tmp/curl_result.txt
