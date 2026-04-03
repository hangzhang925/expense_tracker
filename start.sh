#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKEND_DIR="$ROOT_DIR"
FRONTEND_DIR="$ROOT_DIR/frontend"

RAILS_PID=""
VITE_PID=""

cleanup() {
  local exit_code=$?

  if [[ -n "${VITE_PID}" ]] && kill -0 "${VITE_PID}" 2>/dev/null; then
    kill "${VITE_PID}" 2>/dev/null || true
  fi

  if [[ -n "${RAILS_PID}" ]] && kill -0 "${RAILS_PID}" 2>/dev/null; then
    kill "${RAILS_PID}" 2>/dev/null || true
  fi

  wait "${VITE_PID:-}" 2>/dev/null || true
  wait "${RAILS_PID:-}" 2>/dev/null || true

  exit "${exit_code}"
}

trap cleanup INT TERM EXIT

if [[ ! -d "$FRONTEND_DIR" ]]; then
  echo "frontend directory not found at $FRONTEND_DIR" >&2
  exit 1
fi

if [[ ! -d "$BACKEND_DIR/vendor/bundle" ]] && [[ ! -f "$BACKEND_DIR/Gemfile.lock" ]]; then
  echo "Ruby dependencies look incomplete. Run bundle install first." >&2
  exit 1
fi

if [[ ! -d "$FRONTEND_DIR/node_modules" ]]; then
  echo "Frontend dependencies are missing. Run 'cd frontend && npm install' first." >&2
  exit 1
fi

echo "Starting Rails API on http://127.0.0.1:3000"
(
  cd "$BACKEND_DIR"
  bundle exec bin/rails server -b 127.0.0.1 -p 3000
) &
RAILS_PID=$!

echo "Starting Vite frontend on http://127.0.0.1:5173"
(
  cd "$FRONTEND_DIR"
  npm run dev
) &
VITE_PID=$!

wait -n "$RAILS_PID" "$VITE_PID"
