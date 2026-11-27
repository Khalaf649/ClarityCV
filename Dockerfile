# ---------------------------------------------------------------------------
# ClarityCV — all-in-one image (frontend + C++ backend + Python service)
#
# One container, one public port. Next.js serves the UI and proxies /api/*
# to the two backends over localhost (see frontend/next.config.ts).
#
#   docker build -t claritycv .
#   docker run -p 7860:7860 claritycv      →  http://localhost:7860
#
# Listens on $PORT (default 7860, the Hugging Face Spaces default; Render,
# Railway, Cloud Run, etc. set $PORT themselves).
# For local development with separate services, use docker-compose.yml.
# ---------------------------------------------------------------------------

# ---- Stage 1: C++ backend --------------------------------------------------
FROM ubuntu:24.04 AS backend-build
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential cmake git ca-certificates wget \
        libopencv-dev libssl-dev zlib1g-dev nlohmann-json3-dev \
    && rm -rf /var/lib/apt/lists/*
RUN wget -q -O /usr/local/include/httplib.h \
    https://raw.githubusercontent.com/yhirose/cpp-httplib/v0.15.3/httplib.h
WORKDIR /build
COPY backend/ .
RUN cmake -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/install \
    && cmake --build build --parallel "$(nproc)" \
    && cmake --install build

# ---- Stage 2: Next.js frontend ---------------------------------------------
# Debian (glibc) Node so the binary can be reused on the Ubuntu runtime below.
FROM node:20-bookworm-slim AS frontend-build
WORKDIR /app
# Rewrites are resolved at build time: point them at the in-container services.
ENV BACKEND_URL=http://127.0.0.1:8080 \
    PYTHON_SERVICE_URL=http://127.0.0.1:8081 \
    NEXT_TELEMETRY_DISABLED=1
COPY frontend/package*.json ./
RUN if [ -f package-lock.json ]; then npm ci --no-audit; else npm install --no-audit; fi
COPY frontend/ .
RUN npm run build && npm prune --omit=dev

# ---- Stage 3: runtime ------------------------------------------------------
FROM ubuntu:24.04 AS runtime
ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    NEXT_TELEMETRY_DISABLED=1 \
    NODE_ENV=production
RUN apt-get update && apt-get install -y --no-install-recommends \
        libopencv-dev libssl3 curl ca-certificates \
        python3 python3-venv libglib2.0-0 libgl1 \
    && rm -rf /var/lib/apt/lists/*

# Node runtime (just the binary) from the frontend build stage.
COPY --from=frontend-build /usr/local/bin/node /usr/local/bin/node

# C++ backend
COPY --from=backend-build /install/bin/cv_backend /usr/local/bin/cv_backend

# Python service
WORKDIR /app/python_service
COPY python_service/requirements.txt ./
RUN python3 -m venv /opt/venv \
    && sed -i 's/opencv-python\b/opencv-python-headless/' requirements.txt \
    && /opt/venv/bin/pip install -r requirements.txt
COPY python_service/ .

# Frontend (built output + production deps only)
WORKDIR /app/frontend
COPY --from=frontend-build /app/package.json ./
COPY --from=frontend-build /app/public ./public
COPY --from=frontend-build /app/.next ./.next
COPY --from=frontend-build /app/node_modules ./node_modules

COPY start.sh /app/start.sh

# Hosts like Hugging Face Spaces run the container as UID 1000; Ubuntu 24.04
# already ships a "ubuntu" user with that UID. Next.js writes .next/cache at
# runtime, so the app tree must be writable by it.
RUN chmod +x /app/start.sh && chown -R 1000:1000 /app
USER 1000

ENV PORT=7860
EXPOSE 7860

HEALTHCHECK --interval=30s --timeout=5s --start-period=40s --retries=3 \
    CMD curl -fs "http://127.0.0.1:${PORT}/api/health" || exit 1

CMD ["/app/start.sh"]
