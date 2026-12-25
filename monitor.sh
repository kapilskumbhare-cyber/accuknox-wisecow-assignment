
#!/bin/bash

# ==========================================================
# SYSTEM HEALTH MONITOR
# AccuKnox DevOps Trainee Practical Assessment
# Version: 3.0
# Author: Kapil Kumbhare
# ==========================================================

set -o pipefail

# ---------------- PATH CONFIGURATION ----------------

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${MONITOR_CONFIG:-$SCRIPT_DIR/config.env}"

# ---------------- DEFAULT SETTINGS ----------------

MODE="once"
INTERVAL=60
SHOW_LOGS=false

OVERALL_STATUS="NORMAL"
CYCLE_ERRORS=0

# ---------------- COMMAND LINE ARGUMENTS ----------------

show_help() {
    cat <<EOF
SYSTEM HEALTH MONITOR

Usage:
  ./monitor.sh
  ./monitor.sh --once
  ./monitor.sh --continuous
  ./monitor.sh --continuous 30
  ./monitor.sh --interval 30
  ./monitor.sh --log
  ./monitor.sh --help

Options:
  --once          Run monitoring once (default).
  --continuous    Monitor continuously.
  --interval N    Set monitoring interval in seconds.
  --log           Display monitoring log.
  --help          Display help information.

Examples:
  ./monitor.sh
  ./monitor.sh --continuous
  ./monitor.sh --continuous 30
  ./monitor.sh --interval 60
EOF
}

while (($#)); do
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

        --interval)
            if [[ $# -lt 2 || ! "$2" =~ ^[0-9]+$ ]]; then
                echo "ERROR: Provide a valid interval."
                exit 2
            fi

            MODE="continuous"
            INTERVAL="$2"
            shift 2
            ;;

        --log)
            SHOW_LOGS=true
            shift
            ;;

        --help|-h)
            show_help
            exit 0
            ;;

        *)
            echo "ERROR: Unknown option: $1"
            show_help
            exit 2
            ;;
    esac
done

# ---------------- LOAD CONFIGURATION ----------------

if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "ERROR: Configuration file not found: $CONFIG_FILE"
    exit 1
fi

source "$CONFIG_FILE"

CPU_WARNING="${CPU_WARNING:-}"
CPU_CRITICAL="${CPU_CRITICAL:-}"
MEMORY_WARNING="${MEMORY_WARNING:-}"
MEMORY_CRITICAL="${MEMORY_CRITICAL:-}"
DISK_WARNING="${DISK_WARNING:-}"
DISK_CRITICAL="${DISK_CRITICAL:-}"

# ---------------- VALIDATION ----------------

validate_threshold() {
    local value="$1"

    [[ "$value" =~ ^[0-9]+$ ]] || return 1

    local number=$((10#$value))

    (( number >= 0 && number <= 100 ))
}

for value in \
    "$CPU_WARNING" "$CPU_CRITICAL" \
    "$MEMORY_WARNING" "$MEMORY_CRITICAL" \
    "$DISK_WARNING" "$DISK_CRITICAL"
do
    if ! validate_threshold "$value"; then
        echo "ERROR: Invalid threshold: $value"
        exit 1
    fi
done

if (( CPU_CRITICAL <= CPU_WARNING ||
      MEMORY_CRITICAL <= MEMORY_WARNING ||
      DISK_CRITICAL <= DISK_WARNING )); then
    echo "ERROR: Critical thresholds must exceed warning thresholds."
    exit 1
fi

if [[ ! "$INTERVAL" =~ ^[0-9]+$ ]] || (( INTERVAL < 1 || INTERVAL > 86400 )); then
    echo "ERROR: Interval must be between 1 and 86400 seconds."
    exit 1
fi

# ---------------- LOG CONFIGURATION ----------------

LOG_FILE="${LOG_FILE:-logs/monitor.log}"

if [[ "$LOG_FILE" != /* ]]; then
    LOG_FILE="$SCRIPT_DIR/$LOG_FILE"
fi

if [[ "$SHOW_LOGS" == true ]]; then
    if [[ -f "$LOG_FILE" ]]; then
        cat "$LOG_FILE"
    else
        echo "No monitoring logs found."
    fi
    exit 0
fi

mkdir -p "$(dirname "$LOG_FILE")" || {
    echo "ERROR: Cannot create log directory."
    exit 1
}

touch "$LOG_FILE" || {
    echo "ERROR: Cannot write to log file."
    exit 1
}

# ---------------- DEPENDENCY CHECK ----------------

for command in awk free df ps head wc tee date hostname sleep; do
    if ! command -v "$command" >/dev/null 2>&1; then
        echo "ERROR: Required command missing: $command"
        exit 1
    fi
done

if [[ ! -r /proc/stat ]]; then
    echo "ERROR: Cannot read /proc/stat."
    exit 1
fi

# ---------------- LOGGING FUNCTION ----------------

log_message() {
    local message="$1"

    printf '[%s] %s\n' \
        "$(date '+%Y-%m-%d %H:%M:%S')" \
        "$message" | tee -a "$LOG_FILE"
}

report_block() {
    printf '%s\n' "$1" | tee -a "$LOG_FILE"
}

# ---------------- STATUS FUNCTION ----------------

check_metric() {

    local name="$1"
    local usage="$2"
    local warning="$3"
    local critical="$4"

    if (( usage >= critical )); then
        log_message "CRITICAL: $name usage is ${usage}% (Limit: ${critical}%)"

        OVERALL_STATUS="CRITICAL"

    elif (( usage >= warning )); then
        log_message "WARNING: $name usage is ${usage}% (Limit: ${warning}%)"

        if [[ "$OVERALL_STATUS" != "CRITICAL" ]]; then
            OVERALL_STATUS="WARNING"
        fi

    else
        log_message "NORMAL: $name usage is ${usage}%"
    fi
}

# ---------------- CPU MONITORING ----------------

get_cpu_usage() {

    local cpu user nice system idle iowait irq softirq steal
    local previous_idle previous_total
    local current_idle current_total
    local total_diff idle_diff

    read -r cpu user nice system idle iowait irq softirq steal _ < /proc/stat

    previous_idle=$((idle + iowait))
    previous_total=$((user + nice + system + idle + iowait + irq + softirq + steal))

    sleep 1

    read -r cpu user nice system idle iowait irq softirq steal _ < /proc/stat

    current_idle=$((idle + iowait))
    current_total=$((user + nice + system + idle + iowait + irq + softirq + steal))

    total_diff=$((current_total - previous_total))
    idle_diff=$((current_idle - previous_idle))

    if (( total_diff <= 0 )); then
        return 1
    fi

    CPU_USAGE=$(( (100 * (total_diff - idle_diff)) / total_diff ))

    return 0
}

# ---------------- MEMORY MONITORING ----------------

get_memory_usage() {

    MEMORY_USAGE=$(free -b | awk '
        /^Mem:/ {
            if ($2 > 0) {
                printf "%.0f", (($2 - $7) / $2) * 100
                found=1
            }
        }

        END {
            if (!found) exit 1
        }
    ') || return 1

    [[ "$MEMORY_USAGE" =~ ^[0-9]+$ ]]
}

# ---------------- DISK MONITORING ----------------

get_disk_usage() {

    local disk_output
    local filesystem size used available percent mountpoint
    local disk_count=0

    disk_output=$(df -P -x tmpfs -x devtmpfs -x squashfs -x overlay) || return 1

    report_block ""
    report_block "--------------- DISK MONITORING ----------------"

    while read -r filesystem size used available percent mountpoint; do

        [[ -n "$filesystem" && -n "$percent" ]] || continue

        percent="${percent%\%}"

        [[ "$percent" =~ ^[0-9]+$ ]] || continue

        disk_count=$((disk_count + 1))

        report_block "Filesystem: $filesystem | Mount: $mountpoint | Usage: ${percent}%"

        check_metric "Disk ($mountpoint)" \
            "$percent" "$DISK_WARNING" "$DISK_CRITICAL"

    done <<< "$(printf '%s\n' "$disk_output" | tail -n +2)"

    (( disk_count > 0 ))
}

# ---------------- PROCESS MONITORING ----------------

get_process_info() {

    local total_processes
    local running_processes
    local top_cpu
    local top_memory

    report_block ""
    report_block "--------------- PROCESS MONITORING ----------------"

    total_processes=$(ps -e --no-headers | wc -l) || return 1

    running_processes=$(ps -e -o stat= | awk '
        $1 ~ /^R/ { count++ }
        END { print count+0 }
    ') || return 1

    log_message "Total Processes: $total_processes"
    log_message "Currently Running Processes: $running_processes"

    report_block ""
    report_block "TOP 5 CPU CONSUMING PROCESSES"

    top_cpu=$(ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -n 6) || return 1

    report_block "$top_cpu"

    report_block ""
    report_block "TOP 5 MEMORY CONSUMING PROCESSES"

    top_memory=$(ps -eo pid,comm,%cpu,%mem --sort=-%mem | head -n 6) || return 1

    report_block "$top_memory"

    return 0
}

# ---------------- MONITORING CYCLE ----------------

run_monitoring_cycle() {

    OVERALL_STATUS="NORMAL"
    CYCLE_ERRORS=0

    report_block ""
    report_block "=================================================="
    report_block "             SYSTEM HEALTH MONITOR"
    report_block "=================================================="

    log_message "Monitoring started"

    log_message "Hostname: $(hostname)"
    log_message "Date: $(date '+%Y-%m-%d %H:%M:%S')"

    # CPU CHECK

    report_block ""
    report_block "--------------- CPU MONITORING ----------------"

    if get_cpu_usage; then

        log_message "CPU Usage: ${CPU_USAGE}%"

        check_metric "CPU" "$CPU_USAGE" \
            "$CPU_WARNING" "$CPU_CRITICAL"

    else
        log_message "ERROR: CPU monitoring failed"
        OVERALL_STATUS="ERROR"
        CYCLE_ERRORS=1
    fi

    # MEMORY CHECK

    report_block ""
    report_block "------------- MEMORY MONITORING ----------------"

    if get_memory_usage; then

        log_message "Memory Usage: ${MEMORY_USAGE}%"

        check_metric "Memory" "$MEMORY_USAGE" \
            "$MEMORY_WARNING" "$MEMORY_CRITICAL"

    else
        log_message "ERROR: Memory monitoring failed"
        OVERALL_STATUS="ERROR"
        CYCLE_ERRORS=1
    fi

    # DISK CHECK

    if ! get_disk_usage; then
        log_message "ERROR: Disk monitoring failed"
        OVERALL_STATUS="ERROR"
        CYCLE_ERRORS=1
    fi

    # PROCESS CHECK

    if ! get_process_info; then
        log_message "ERROR: Process monitoring failed"
        OVERALL_STATUS="ERROR"
        CYCLE_ERRORS=1
    fi

    # FINAL SUMMARY

    report_block ""
    report_block "=================================================="

    log_message "OVERALL SYSTEM HEALTH: $OVERALL_STATUS"

    log_message "Monitoring completed"

    report_block "=================================================="

    return "$CYCLE_ERRORS"
}

# ---------------- CONTINUOUS MONITORING ----------------

STOP_REQUESTED=0

stop_monitor() {
    STOP_REQUESTED=1
    log_message "Stop signal received. Shutting down monitoring."
}

if [[ "$MODE" == "continuous" ]]; then
    trap stop_monitor INT TERM
fi

FINAL_EXIT_CODE=0

while true; do

    if ! run_monitoring_cycle; then
        FINAL_EXIT_CODE=1
    fi

    if [[ "$MODE" == "once" ]]; then
        break
    fi

    if (( STOP_REQUESTED == 1 )); then
        break
    fi

    log_message "Next monitoring cycle in $INTERVAL seconds."

    sleep "$INTERVAL" &
    wait $!

    if (( STOP_REQUESTED == 1 )); then
        break
    fi

done

exit "$FINAL_EXIT_CODE"

