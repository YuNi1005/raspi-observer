#!/bin/bash
echo "=== Systemd Status ==="
systemctl status health-api --no-pager

echo "=== Docker Containers ==="
docker ps -a