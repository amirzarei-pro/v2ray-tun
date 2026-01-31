#!/usr/bin/env bash
set -euo pipefail

VLESS_URL="${1:-}"
if [[ -z "$VLESS_URL" ]]; then
  echo "Usage: $0 'vless://...'"
  exit 1
fi

CONFIG_PATH="${CONFIG_PATH:-/usr/local/etc/v2ray/config.json}"
TPROXY_PORT="${TPROXY_PORT:-12345}"
SOCKS_PORT="${SOCKS_PORT:-10808}"
MARK="${MARK:-255}"
NO_RESTART="${NO_RESTART:-0}"

mkdir -p "$(dirname "$CONFIG_PATH")"

tmp="$(mktemp)"
python3 - "$VLESS_URL" "$TPROXY_PORT" "$SOCKS_PORT" "$MARK" > "$tmp" <<'PY'
import sys, json
from urllib.parse import urlsplit, parse_qs, unquote

vless_url = sys.argv[1]
tproxy_port = int(sys.argv[2])
socks_port = int(sys.argv[3])
mark = int(sys.argv[4])

u = urlsplit(vless_url)
if u.scheme.lower() != "vless":
    raise SystemExit("ERROR: URL scheme must be vless://")

uuid = u.username
host = u.hostname
port = u.port
if not uuid or not host or not port:
    raise SystemExit("ERROR: URL must be like vless://UUID@host:port?...")

qs = parse_qs(u.query)
def q1(key, default=None):
    vals = qs.get(key, None)
    return vals[0] if vals else default

encryption = q1("encryption", "none")
security = q1("security", "none")
net_type = q1("type", "tcp")
header_type = q1("headerType", "none")
path = unquote(q1("path", "/") or "/")

host_param = unquote(q1("host", "") or "")
hosts = [h.strip() for h in host_param.split(",") if h.strip()] if host_param else []

stream = {
    "network": net_type,
    "security": security,
    "sockopt": {"mark": mark},
}

if net_type == "tcp":
    if header_type == "http":
        host_list = hosts if hosts else [host]
        stream["tcpSettings"] = {
            "header": {
                "type": "http",
                "request": {
                    "version": "1.1",
                    "method": "GET",
                    "path": [path],
                    "headers": {
                        "Host": host_list,
                        "User-Agent": [
                            "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
                        ],
                        "Accept-Encoding": ["gzip, deflate"],
                        "Connection": ["keep-alive"],
                        "Pragma": ["no-cache"],
                    },
                },
            }
        }
    else:
        stream["tcpSettings"] = {"header": {"type": "none"}}
elif net_type == "ws":
    ws_headers = {}
    if hosts:
        ws_headers["Host"] = hosts[0]
    stream["wsSettings"] = {"path": path, "headers": ws_headers}

cfg = {
    "log": {"loglevel": "warning"},
    "dns": {"queryStrategy": "UseIPv4", "servers": ["1.1.1.1", "8.8.8.8"]},
    "inbounds": [
        {
            "tag": "tproxy",
            "listen": "0.0.0.0",
            "port": tproxy_port,
            "protocol": "dokodemo-door",
            "settings": {"network": "tcp", "followRedirect": True},
            "sniffing": {"enabled": True, "destOverride": ["http", "tls"]},
        },
        {
            "tag": "socks",
            "listen": "127.0.0.1",
            "port": socks_port,
            "protocol": "socks",
            "settings": {"udp": True, "auth": "noauth"},
        },
    ],
    "outbounds": [
        {
            "tag": "proxy",
            "protocol": "vless",
            "settings": {
                "vnext": [
                    {
                        "address": host,
                        "port": port,
                        "users": [{"id": uuid, "encryption": encryption}],
                    }
                ]
            },
            "streamSettings": stream,
        },
        {
            "tag": "direct",
            "protocol": "freedom",
            "settings": {},
            "streamSettings": {"sockopt": {"mark": mark}},
        },
        {"tag": "block", "protocol": "blackhole", "settings": {}},
    ],
    "routing": {
        "domainStrategy": "AsIs",
        "rules": [
            {"type": "field", "inboundTag": ["tproxy"], "outboundTag": "proxy"},
            {"type": "field", "inboundTag": ["socks"], "outboundTag": "proxy"},
        ],
    },
}

print(json.dumps(cfg, indent=2))
PY

# backup current config
if [[ -f "$CONFIG_PATH" ]]; then
  cp -a "$CONFIG_PATH" "${CONFIG_PATH}.bak.$(date +%F_%H%M%S)"
fi

# replace config
install -m 644 "$tmp" "$CONFIG_PATH"
rm -f "$tmp"

# test config
/usr/local/bin/v2ray test -c "$CONFIG_PATH"

# restart service (optional)
if [[ "$NO_RESTART" != "1" ]]; then
  systemctl restart v2ray
  systemctl status v2ray --no-pager | sed -n '1,12p'
fi

echo "✅ Applied VLESS to $CONFIG_PATH"
echo "   tproxy port: $TPROXY_PORT | socks port: $SOCKS_PORT | mark: $MARK"
