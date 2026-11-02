#!/bin/bash

LOG_DIR="/opt/data/sysinfo"
DATE=$(date '+%F %T')

echo "[$DATE] Root processes: $(ps -U root --no-headers | wc -l)" >> "$LOG_DIR/root_processes.log"

{
    echo "[$DATE] Listening ports:"
    ss -tulpn
    echo
} >> "$LOG_DIR/listening_ports.log"

{
    echo "[$DATE] Users with UID below 1000:"
    awk -F: '$3 < 1000 {print $1, $3}' /etc/passwd
    echo
} >> "$LOG_DIR/low_uid_users.log"

{
    echo "[$DATE] RAM usage:"
    free -m
    echo "Opt free space: $(df -P /opt | awk 'NR==2 {print 100-$5"%"}')"
    echo
} >> "$LOG_DIR/resources.log"
