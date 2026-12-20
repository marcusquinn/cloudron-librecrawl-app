FROM cloudron/base:6.0.2@sha256:3b2c72e405f6e04abd52d22fc285e08710df9e6bdaef3c1850b0c27f00d5bc7b

LABEL org.opencontainers.image.source="https://github.com/marcusquinn/cloudron-librecrawl-app"
ARG LIBRECRAWL_COMMIT=e34d5e38a1bab1a41d92049f4a02c156c76335d1
ENV PLAYWRIGHT_BROWSERS_PATH=/app/code/ms-playwright \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    HOME=/app/data \
    PATH=/app/code/bin:/app/code/venv/bin:$PATH

# cloudron/base 6.0.2 ships a Redis apt source whose signing key is absent, which
# fails apt-get update; LibreCrawl does not use it.
RUN grep -rls 'packages.redis.io' /etc/apt/sources.list /etc/apt/sources.list.d | xargs -r rm -f \
    && apt-get update && apt-get install -y --no-install-recommends \
    python3 python3-venv git ca-certificates tini \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app/code
RUN git clone https://github.com/PhialsBasement/LibreCrawl . \
    && git checkout "${LIBRECRAWL_COMMIT}" \
    && test "$(git rev-parse HEAD)" = "${LIBRECRAWL_COMMIT}" \
    && printf '%s\n' "${LIBRECRAWL_COMMIT}" > /app/code/upstream-commit \
    && rm -rf .git data .env \
    && ln -s /app/data /app/code/data
RUN python3 -m venv /app/code/venv \
    && /app/code/venv/bin/pip install --no-cache-dir -r requirements.txt \
    && /app/code/venv/bin/playwright install --with-deps chromium \
    && chmod -R a+rX /app/code/ms-playwright \
    && rm -rf /var/lib/apt/lists/*
COPY start.sh /app/code/start.sh
COPY bin/ /app/code/bin/
RUN chmod +x /app/code/start.sh /app/code/bin/*
EXPOSE 5000
CMD ["/app/code/start.sh"]
