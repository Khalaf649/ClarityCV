#!/usr/bin/env bash
# Starts all three ClarityCV services inside the all-in-one container.
# If any of them exits, the container exits too so the host restarts it.
set -euo pipefail

PUBLIC_PORT="${PORT:-7860}"

# C++ backend — internal only
SERVER_HOST=127.0.0.1 SERVER_PORT=8080 SERVER_THREADS="${SERVER_THREADS:-4}" \
    cv_backend &

# Python service (face recognition + segmentation) — internal only.
# It reads $PORT, so override it here; the public $PORT belongs to Next.js.
(cd /app/python_service && \
    PORT=8081 MODEL_PATH=/app/python_service/trained_model.pkl \
    exec /opt/venv/bin/python -m api.server) &

# Next.js — the only public port; proxies /api/* to the services above.
(cd /app/frontend && \
    exec node node_modules/next/dist/bin/next start -H 0.0.0.0 -p "$PUBLIC_PORT") &

wait -n
echo "A ClarityCV service exited; stopping container." >&2
exit 1
