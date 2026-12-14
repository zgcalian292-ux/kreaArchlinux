#!/usr/bin/env bash
set -euo pipefail

echo "== Host =="
uname -a
if [[ -r /etc/os-release ]]; then
  . /etc/os-release
  printf 'OS: %s\n' "${PRETTY_NAME:-unknown}"
fi
echo

echo "== Storage summary =="
df -h /
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
echo

echo "== Docker =="
if ! command -v docker >/dev/null 2>&1; then
  echo "docker command not found"
  exit 0
fi
docker version --format 'Client: {{.Client.Version}}' 2>/dev/null || true
docker compose version 2>/dev/null || true
echo

echo "== Containers (no environment variables) =="
docker ps -a --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}' 2>/dev/null || true
echo

echo "== Compose projects =="
docker compose ls 2>/dev/null || true
echo

echo "== Docker networks =="
docker network ls 2>/dev/null || true
echo

echo "Inventory complete. Review and redact output before sharing."
