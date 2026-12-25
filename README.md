# Application Health Checker

A Bash-based application monitoring tool that checks application availability using HTTP status codes. It detects whether an application is UP or DOWN and records monitoring results in timestamped log files.

## Features

- HTTP and HTTPS health checks.
- HTTP status-code validation.
- UP/DOWN application detection.
- Connection and request timeout handling.
- Configurable application URL and expected status.
- One-time and continuous monitoring.
- Timestamped logging.
- Graceful shutdown.
- Automated testing.

## Technologies

- Linux
- Bash Scripting
- cURL
- Python (local HTTP test server)
- Git and GitHub

## Project Structure

```text
application-health-checker/
├── health-checker.sh
├── config.env
├── README.md
├── .gitignore
├── logs/
└── tests/
    ├── down.env
    ├── status.env
    └── test_health_checker.sh
```

## Usage

```bash
chmod +x health-checker.sh

# One-time health check
./health-checker.sh --once

# Continuous monitoring
./health-checker.sh --continuous

# Custom interval (seconds)
./health-checker.sh --continuous 10

# View logs
./health-checker.sh --log

# Run automated tests
./tests/test_health_checker.sh
```

## Status Detection

| Condition | Result |
|---|---|
| Expected HTTP 200 | UP |
| HTTP 503 | DOWN |
| Connection failure | DOWN |
| Request timeout | DOWN |

The expected HTTP status code can be configured in `config.env`.

## Testing

Automated test results:

- Passed: 6
- Failed: 0

Manual continuous monitoring and graceful shutdown also verified.

## Assessment

Developed for **AccuKnox DevOps Trainee Practical Assessment – Problem Statement 2**.

**Author:** Kapil Kumbhare
