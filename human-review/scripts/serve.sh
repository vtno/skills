#!/bin/sh
set -eu

usage() {
	cat >&2 <<'EOF'
Usage: serve.sh [--tailnet] [--bind IP] [--port PORT] <directory>

Serves a static human-review directory over HTTP using the leanest server
available on the machine (busybox httpd, darkhttpd, caddy, ruby, or python3).
Defaults to 127.0.0.1:8765. Never binds 0.0.0.0 unless explicitly passed.
EOF
	exit 2
}

bind="127.0.0.1"
port="8765"
tailnet=0
dir=""

while [ "$#" -gt 0 ]; do
	case "$1" in
		--tailnet)
			tailnet=1
			shift
			;;
		--bind)
			[ "$#" -ge 2 ] || usage
			bind="$2"
			shift 2
			;;
		--port)
			[ "$#" -ge 2 ] || usage
			port="$2"
			shift 2
			;;
		-h|--help)
			usage
			;;
		-*)
			echo "serve.sh: unknown flag: $1" >&2
			usage
			;;
		*)
			[ -z "$dir" ] || usage
			dir="$1"
			shift
			;;
	esac
done

[ -n "$dir" ] || usage
[ -d "$dir" ] || { echo "serve.sh: directory not found: $dir" >&2; exit 1; }
[ -f "$dir/index.html" ] || { echo "serve.sh: missing $dir/index.html" >&2; exit 1; }

dns_name=""
if [ "$tailnet" -eq 1 ]; then
	if ! command -v tailscale >/dev/null 2>&1; then
		echo "serve.sh: tailscale CLI not found" >&2
		exit 1
	fi
	bind="$(tailscale ip -4 2>/dev/null | head -n 1 || true)"
	if [ -z "$bind" ]; then
		echo "serve.sh: could not determine Tailscale IPv4 address" >&2
		exit 1
	fi
	dns_name="$(tailscale status --self 2>/dev/null | awk 'NR==1 { print $2 }' || true)"
fi

echo "Serving human review UI from $dir"
echo "  URL: http://$bind:$port/"
if [ -n "$dns_name" ] && [ "$dns_name" != "$bind" ]; then
	echo "  Tailnet host: http://$dns_name:$port/"
fi

if command -v busybox >/dev/null 2>&1 && busybox --list 2>/dev/null | grep -qx httpd; then
	exec busybox httpd -f -p "$bind:$port" -h "$dir"
fi

if command -v darkhttpd >/dev/null 2>&1; then
	exec darkhttpd "$dir" --addr "$bind" --port "$port"
fi

if command -v caddy >/dev/null 2>&1; then
	exec caddy file-server --listen "$bind:$port" --root "$dir"
fi

if command -v ruby >/dev/null 2>&1; then
	exec ruby -run -e httpd "$dir" -b "$bind" -p "$port"
fi

if command -v python3 >/dev/null 2>&1; then
	exec python3 -m http.server "$port" --bind "$bind" --directory "$dir"
fi

echo "serve.sh: no static HTTP server found (tried busybox httpd, darkhttpd, caddy, ruby, python3)" >&2
exit 1
