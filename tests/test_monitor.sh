#!/bin/bash

# ==========================================
# Automated Tests - System Health Monitor
# ==========================================

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
MONITOR="$SCRIPT_DIR/monitor.sh"

PASS=0
FAIL=0

pass() {
    echo "[PASS] $1"
    PASS=$((PASS + 1))
}

fail() {
    echo "[FAIL] $1"
    FAIL=$((FAIL + 1))
}

# Test 1: Bash syntax
if bash -n "$MONITOR"; then
    pass "Bash syntax validation"
else
    fail "Bash syntax validation"
fi

# Test 2: Help option
if "$MONITOR" --help >/dev/null 2>&1; then
    pass "Help command"
else
    fail "Help command"
fi

# Test 3: Normal monitoring
if MONITOR_CONFIG="$SCRIPT_DIR/config.env" "$MONITOR" >/dev/null 2>&1 &&
   grep -q "Monitoring completed" "$SCRIPT_DIR/logs/monitor.log"; then
    pass "Normal monitoring"
else
    fail "Normal monitoring"
fi

# Test 4: Warning alerts
if MONITOR_CONFIG="$SCRIPT_DIR/tests/warning.env" "$MONITOR" >/dev/null 2>&1 &&
   grep -q "WARNING:" "$SCRIPT_DIR/logs/test-warning.log"; then
    pass "Warning alert generation"
else
    fail "Warning alert generation"
fi

# Test 5: Critical alerts
if MONITOR_CONFIG="$SCRIPT_DIR/tests/critical.env" "$MONITOR" >/dev/null 2>&1 &&
   grep -q "CRITICAL:" "$SCRIPT_DIR/logs/test-critical.log"; then
    pass "Critical alert generation"
else
    fail "Critical alert generation"
fi

# Test 6: Invalid configuration
TEMP_CONFIG="$SCRIPT_DIR/tests/invalid.env"

cat > "$TEMP_CONFIG" <<'CONFIG'
CPU_WARNING=abc
CPU_CRITICAL=90
MEMORY_WARNING=80
MEMORY_CRITICAL=90
DISK_WARNING=85
DISK_CRITICAL=95
CONFIG

if MONITOR_CONFIG="$TEMP_CONFIG" "$MONITOR" >/dev/null 2>&1; then
    fail "Invalid configuration rejection"
else
    pass "Invalid configuration rejection"
fi

rm -f "$TEMP_CONFIG"

# Test 7: Invalid argument
if "$MONITOR" --invalid-option >/dev/null 2>&1; then
    fail "Invalid argument rejection"
else
    pass "Invalid argument rejection"
fi

# Final report
echo ""
echo "=========================================="
echo "         AUTOMATED TEST REPORT"
echo "=========================================="
echo "Passed: $PASS"
echo "Failed: $FAIL"
echo "=========================================="

if (( FAIL > 0 )); then
    exit 1
fi

echo "ALL TESTS PASSED!"
exit 0
