FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
WORKDIR /app
COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt \
    && groupadd --system vozgasto && useradd --system --gid vozgasto vozgasto
COPY --chown=vozgasto:vozgasto app ./app
COPY --chown=vozgasto:vozgasto env ./env
COPY --chown=vozgasto:vozgasto alembic.ini ./
COPY --chown=vozgasto:vozgasto migrations ./migrations
USER vozgasto
EXPOSE 8000
CMD ["sh", "-c", "alembic upgrade head && exec uvicorn app.main:app --host 0.0.0.0 --port 8000"]
