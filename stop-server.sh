#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PID_FILE="$ROOT_DIR/tmp/pids/server.pid"
PORTS=(3000 5173)

kill_pid() {
  local pid="$1"

  if [[ -z "$pid" ]]; then
    return 1
  fi

  if command -v taskkill >/dev/null 2>&1; then
    taskkill //PID "$pid" //F >/dev/null 2>&1 || true
  else
    kill "$pid" >/dev/null 2>&1 || true
  fi
}

kill_port_unix() {
  local port="$1"
  local found=1

  if command -v lsof >/dev/null 2>&1; then
    while IFS= read -r pid; do
      [[ -n "$pid" ]] || continue
      echo "Stopping process $pid on port $port"
      kill_pid "$pid"
      found=0
    done < <(lsof -ti tcp:"$port" 2>/dev/null | sort -u)
    return "$found"
  fi

  if command -v ss >/dev/null 2>&1; then
    while IFS= read -r pid; do
      [[ -n "$pid" ]] || continue
      echo "Stopping process $pid on port $port"
      kill_pid "$pid"
      found=0
    done < <(ss -ltnp 2>/dev/null | awk -v port=":$port" '$4 ~ port { if (match($NF, /pid=([0-9]+)/, m)) print m[1] }' | sort -u)
    return "$found"
  fi

  return 1
}

kill_port_windows() {
  local port="$1"
  local pids

  if ! command -v powershell.exe >/dev/null 2>&1; then
    return 1
  fi

  pids="$(powershell.exe -NoProfile -Command "(Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue | Select-Object -ExpandProperty OwningProcess -Unique) -join ' '" | tr -d '\r')"

  if [[ -z "${pids// }" ]]; then
    return 1
  fi

  for pid in $pids; do
    [[ -n "$pid" ]] || continue
    echo "Stopping process $pid on port $port"
    kill_pid "$pid"
  done

  return 0
}

kill_port() {
  local port="$1"

  kill_port_unix "$port" && return 0
  kill_port_windows "$port" && return 0

  echo "No listening process found on port $port"
  return 0
}

for port in "${PORTS[@]}"; do
  kill_port "$port"
done

if [[ -f "$PID_FILE" ]]; then
  pid="$(tr -d '[:space:]' < "$PID_FILE")"
  if [[ -n "$pid" ]]; then
    echo "Cleaning Rails pid file ($pid)"
    kill_pid "$pid"
  fi
  rm -f "$PID_FILE"
fi

echo "Stopped local servers on ports: ${PORTS[*]}"
