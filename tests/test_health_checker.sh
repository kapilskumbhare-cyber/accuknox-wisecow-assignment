#!/bin/bash

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_DIR="$SCRIPT_DIR/tests"
TEMP_DIR="$(mktemp -d)"
PASS=0
FAIL=0

cleanup() {
    if [[ -n "${SERVER_PID:-}" ]]; then
        kill "$SERVER_PID" 2>/dev/null || true
        wait "$SERVER_PID" 2>/dev/null || true
    fi
    rm -rf "$TEMP_DIR"
}

trap cleanup EXIT

pass() {
    echo "[PASS] $1"
    ((PASS++))
}

fail() {
    echo "[FAIL] $1"
    ((FAIL++))
}

# Check dependencies
for cmd in bash curl python3; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Missing dependency: $cmd"
        exit 1
    fi
done

# Test 1: Bash syntax
if bash -n "$SCRIPT_DIR/health-checker.sh"; then
    pass "Bash syntax validation"
else
    fail "Bash syntax validation"
fi

# Test 2: Help command
if "$SCRIPT_DIR/health-checker.sh" --help >/dev/null; then
    pass "Help command"
else
    fail "Help command"
fi

# Start local HTTP test server
PORT=$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')

cat > "$TEMP_DIR/server.py" <<'PY'
from http.server import BaseHTTPRequestHandler, HTTPServer

class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        status = 503 if self.path == "/503" else 200
        self.send_response(status)
        self.end_headers()
        self.wfile.write(b"Health check test")

    def log_message(self, *args):
        pass

HTTPServer(("127.0.0.1", int(__import__("sys").argv[1])), Handler).serve_forever()
PY

python3 "$TEMP_DIR/server.py" "$PORT" >/dev/null 2>&1 &
SERVER_PID=$!

# Wait for server readiness
READY=0
for ((i=1; i<=20; i++)); do
    if curl -s "http://127.0.0.1:$PORT/" >/dev/null; then
        READY=1
        break
    fi
    sleep 0.25
done

if (( READY == 0 )); then
    echo "Test HTTP server failed to start."
    exit 1
fi

# Test configuration generator
create_config() {
    cat > "$TEMP_DIR/$1.env" <<EOF
APP_URL="$2"
TIMEOUT=5
CONNECT_TIMEOUT=3
MONITOR_INTERVAL=5
EXPECTED_STATUS=200
LOG_FILE="logs/automated-test.log"
EOF
}

# Test 3: HTTP 200
create_config healthy "http://127.0.0.1:$PORT/"

if MONITOR_CONFIG="$TEMP_DIR/healthy.env" \
    "$SCRIPT_DIR/health-checker.sh" --once > "$TEMP_DIR/healthy.out" 2>&1 &&
    grep -q "UP.*HTTP: 200" "$TEMP_DIR/healthy.out"; then
    pass "Healthy application detection (HTTP 200)"
else
    fail "Healthy application detection (HTTP 200)"
fi

# Test 4: HTTP 503
create_config unavailable "http://127.0.0.1:$PORT/503"

if MONITOR_CONFIG="$TEMP_DIR/unavailable.env" \
    "$SCRIPT_DIR/health-checker.sh" --once > "$TEMP_DIR/unavailable.out" 2>&1; then
    fail "HTTP 503 detection"
else
    if grep -q "DOWN.*HTTP: 503" "$TEMP_DIR/unavailable.out"; then
        pass "Unhealthy application detection (HTTP 503)"
    else
        fail "HTTP 503 detection"
    fi
fi

# Test 5: Connection failure
create_config down "http://127.0.0.1:1/"

if MONITOR_CONFIG="$TEMP_DIR/down.env" \
    "$SCRIPT_DIR/health-checker.sh" --once > "$TEMP_DIR/down.out" 2>&1; then
    fail "Connection failure detection"
else
    if grep -q "DOWN.*HTTP: 000" "$TEMP_DIR/down.out"; then
        pass "Connection failure detection (HTTP 000)"
    else
        fail "Connection failure detection"
    fi
fi

# Test 6: Invalid configuration
cat > "$TEMP_DIR/invalid.env" <<'EOF'
APP_URL="ftp://invalid.example.com"
TIMEOUT=5
CONNECT_TIMEOUT=3
MONITOR_INTERVAL=5
EXPECTED_STATUS=200
LOG_FILE="logs/invalid.log"
EOF

if MONITOR_CONFIG="$TEMP_DIR/invalid.env" \
    "$SCRIPT_DIR/health-checker.sh" --once >/dev/null 2>&1; then
    fail "Invalid configuration rejection"
else
    pass "Invalid configuration rejection"
fi

echo
echo "================================"
echo "     AUTOMATED TEST REPORT"
echo "================================"
echo "Passed: $PASS"
echo "Failed: $FAIL"
echo "================================"

if (( FAIL > 0 )); then
    exit 1
fi

echo "ALL TESTS PASSED!"
exit 0
