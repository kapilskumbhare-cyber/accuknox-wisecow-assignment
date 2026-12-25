# System Health Monitoring Tool

A Bash-based Linux monitoring tool that checks CPU, memory, disk usage, and running processes. It generates alerts when resource usage crosses configured thresholds and stores results in log files.

## Features

- CPU, memory, and disk monitoring.
- Process monitoring.
- NORMAL, WARNING, and CRITICAL alerts.
- One-time and continuous monitoring.
- Configurable thresholds.
- Timestamped logging.
- Input and configuration validation.
- Graceful shutdown.
- Automated test suite.

## Technologies

- Linux
- Bash Scripting
- Linux System Utilities
- Git and GitHub

## Project Structure

```text
system-health-monitor/
├── monitor.sh
├── config.env
├── README.md
├── logs/
└── tests/
    ├── test_monitor.sh
    ├── warning.env
    └── critical.env
```

## Usage

```bash
chmod +x monitor.sh

# One-time monitoring
./monitor.sh

# Continuous monitoring
./monitor.sh --continuous

# Continuous monitoring every 10 seconds
./monitor.sh --continuous 10

# View logs
./monitor.sh --log

# Run automated tests
bash tests/test_monitor.sh
```

## Default Thresholds

| Resource | Warning | Critical |
|---|---:|---:|
| CPU | 80% | 90% |
| Memory | 80% | 90% |
| Disk | 85% | 95% |

Thresholds can be modified in `config.env`.

## Testing

Automated test results:

- Passed: 7
- Failed: 0

## Assessment

Developed for **AccuKnox DevOps Trainee Practical Assessment – Problem Statement 2**.

**Author:** Kapil Kumbhare
