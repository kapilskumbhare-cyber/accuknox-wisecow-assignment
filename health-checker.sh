
#!/bin/bash

set -o pipefail

# Find project directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${MONITOR_CONFIG:-$SCRIPT_DIR/config.env}"

# Default configuration
APP_URL="https://example.com"
TIMEOUT=10
CONNECT_TIMEOUT=5
MONITOR_INTERVAL=60
EXPECTED_STATUS=200
LOG_FILE="logs/health-checker.log"

# Display help
show_help() {
    cat <<EOF
Application Health Checker

Usage:
  ./health-checker.sh
  ./health-checker.sh --once
  ./health-checker.sh --continuous
  ./health-checker.sh --continuous 10
  ./health-checker.sh --log
  ./health-checker.sh --help

Options:
  --once          Run one health check
  --continuous    Run checks continuously
  --log           Display monitoring logs
  --help          Display help
EOF
}

# Load configuration
if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "ERROR: Configuration file not found: $CONFIG_FILE"
    exit 1
fi

if ! source "$CONFIG_FILE"; then
    echo "ERROR: Unable to load configuration."
    exit 1
fi

# Resolve log path
if [[ "$LOG_FILE" != /* ]]; then
    LOG_FILE="$SCRIPT_DIR/$LOG_FILE"
fi

# Validate configuration
if [[ -z "$APP_URL" || ! "$APP_URL" =~ ^https?:// ]]; then
    echo "ERROR: APP_URL must be a valid HTTP or HTTPS URL."
    exit 1
fi

for value in "$TIMEOUT" "$CONNECT_TIMEOUT" "$MONITOR_INTERVAL" "$EXPECTED_STATUS"; do
    if [[ ! "$value" =~ ^[0-9]+$ ]] || (( value < 1 )); then
        echo "ERROR: Configuration values must be positive integers."
        exit 1
    fi
done

if (( CONNECT_TIMEOUT > TIMEOUT )); then
    echo "ERROR: CONNECT_TIMEOUT cannot exceed TIMEOUT."
    exit 1
fi

if (( EXPECTED_STATUS < 100 || EXPECTED_STATUS > 599 )); then
    echo "ERROR: EXPECTED_STATUS must be between 100 and 599."
    exit 1
fi

# Check dependencies
for command in curl date mkdir tee sleep; do
    if ! command -v "$command" >/dev/null 2>&1; then
        echo "ERROR: Required command not found: $command"
        exit 1
    fi
done

# Prepare log directory
if ! mkdir -p "$(dirname "$LOG_FILE")"; then
    echo "ERROR: Cannot create log directory."
    exit 1
fi

if ! touch "$LOG_FILE" || [[ ! -w "$LOG_FILE" ]]; then
    echo "ERROR: Log file is not writable: $LOG_FILE"
    exit 1
fi

# Log and display messages
log_message() {
    local message="$1"
    local timestamp

    timestamp="$(date '+%Y-%m-%d %H:%M:%S')"
    echo "[$timestamp] $message" | tee -a "$LOG_FILE"
}

# Perform one health check
check_application() {
    local http_code
    local curl_exit

    http_code="$(
        curl -sS \
            -o /dev/null \
            -w '%{http_code}' \
            --connect-timeout "$CONNECT_TIMEOUT" \
            --max-time "$TIMEOUT" \
            "$APP_URL" 2>/dev/null
    )"
    curl_exit=$?

    if (( curl_exit != 0 )) || [[ ! "$http_code" =~ ^[0-9]{3}$ ]] || [[ "$http_code" == "000" ]]; then
        log_message "DOWN | URL: $APP_URL | HTTP: ${http_code:-000} | Connection failed or timed out"
        return 1
    fi

    if [[ "$http_code" == "$EXPECTED_STATUS" ]]; then
        log_message "UP | URL: $APP_URL | HTTP: $http_code"
        return 0
    fi

    log_message "DOWN | URL: $APP_URL | HTTP: $http_code | Expected: $EXPECTED_STATUS"
    return 1
}

# Command-line options
MODE="once"
INTERVAL="$MONITOR_INTERVAL"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --once)
            MODE="once"
            shift
            ;;
        --continuous)
            MODE="continuous"
            shift
            if [[ $# -gt 0 && "$1" =~ ^[0-9]+$ ]]; then
                INTERVAL="$1"
                shift
            fi
            ;;
        --log)
            MODE="log"
            shift
            ;;
        --help|-h)
            show_help
            exit 0
            ;;
        *)
            echo "ERROR: Invalid argument: $1"
            show_help
            exit 2
            ;;
    esac
done

# Display logs
if [[ "$MODE" == "log" ]]; then
    cat "$LOG_FILE"
    exit $?
fi

# Continuous monitoring
if [[ "$MODE" == "continuous" ]]; then
    if [[ ! "$INTERVAL" =~ ^[0-9]+$ ]] || (( INTERVAL < 1 || INTERVAL > 86400 )); then
        echo "ERROR: Interval must be between 1 and 86400 seconds."
        exit 2
    fi

    stop_monitor() {
        echo
        log_message "Monitoring stopped."
        exit 0
    }

    trap stop_monitor INT TERM

    log_message "Starting continuous monitoring. Interval: ${INTERVAL}s"

    while true; do
        check_application || true
        sleep "$INTERVAL" &
        wait $!
    done
fi

# One-time monitoring
check_application
exit $?
