FROM python:3.12-slim

COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /bin/

WORKDIR /app

COPY pyproject.toml uv.lock .python-version ./
RUN uv sync --frozen --no-install-project

COPY main.py README.md ./
RUN mkdir -p /workspace

ENV DEFAULT_WORKSPACE=/workspace

CMD ["uv", "run", "--no-sync", "main.py"]


