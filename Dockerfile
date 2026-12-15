FROM ghcr.io/astral-sh/uv:latest AS uv

FROM python:3.14.11-slim AS prod-deps
COPY --from=uv /uv /usr/local/bin/uv
WORKDIR /app
RUN --mount=type=cache,id=uv,target=/root/.cache/uv \
    --mount=type=bind,source=pyproject.toml,target=pyproject.toml \
    --mount=type=bind,source=uv.lock,target=uv.lock \
    uv sync --frozen --no-dev --no-install-project --link-mode=copy --no-python-downloads
COPY pyproject.toml uv.lock README.md ./
COPY src ./src
RUN --mount=type=cache,id=uv,target=/root/.cache/uv \
    uv sync --frozen --no-dev --no-editable --link-mode=copy --no-python-downloads

FROM python:3.14.11-slim AS production

# The CLI runs with `docker run --rm`, so bytecode written at runtime is lost on every run
RUN python -m compileall -q -j0 -x '/site-packages/' /usr/local/lib

RUN apt-get update \
    && apt-get upgrade -y \
    && rm -rf /var/lib/apt/lists/*

ENV PYTHONUNBUFFERED=1 \
    PATH="/app/.venv/bin:${PATH}"
WORKDIR /app

COPY --from=prod-deps /app/.venv ./.venv
