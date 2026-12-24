# Python auth service image (Caddy runs as a sibling Compose service)

FROM python:3.14-slim AS dependencies

ENV POETRY_VERSION=2.5.3 \
    POETRY_HOME=/opt/poetry \
    POETRY_VIRTUALENVS_IN_PROJECT=true \
    POETRY_NO_INTERACTION=1 \
    PATH="/opt/poetry/bin:$PATH"

RUN pip install --no-cache-dir "poetry==${POETRY_VERSION}" poetry-plugin-export

WORKDIR /app

COPY pyproject.toml poetry.lock ./

RUN poetry export --without-hashes --format=requirements.txt -o requirements.txt

# --------------------------------------------------------------------------------

FROM python:3.14-slim AS runtime

WORKDIR /app

COPY --from=dependencies /app/requirements.txt .

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    libpq-dev \
    netcat-openbsd \
    && pip install --no-cache-dir -r requirements.txt \
    && apt-get purge -y --auto-remove build-essential \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

COPY catkin ./catkin

ENV PYTHONPATH=/app \
    CATKIN_PORT=5000 \
    DEFAULT_REDIRECT="/"

EXPOSE 5000

HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:5000/health')" || exit 1

COPY container/wait-for-it.sh /wait-for-it.sh
COPY container/entrypoint.sh /entrypoint.sh
RUN chmod +x /wait-for-it.sh /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]