#!/usr/bin/env bash
set -euo pipefail

echo "===== OS VERSION ====="
cat /etc/os-release

echo "===== CPU ARCHITECTURE ====="
uname -m

echo "===== CPU CORES ====="
nproc

echo "===== MEMORY ====="
free -h

echo "===== DISK SPACE ====="
df -h /

echo "===== DOCKER STATUS ====="
docker --version 2>/dev/null || echo "Docker not installed"

echo "===== KUBECTL STATUS ====="
kubectl version --client 2>/dev/null || echo "kubectl not installed"

echo "===== KIND STATUS ====="
kind version 2>/dev/null || echo "kind not installed"