# Étape 1 : Build des dépendances dans un environnement virtuel isolé
FROM python:3.12-slim AS builder

WORKDIR /build
RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

COPY requirements.txt .
RUN pip install --no-cache-dir --upgrade pip \
    && pip install --no-cache-dir -r requirements.txt

# Étape 2 : Image finale minimale et non-privilégiée
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:$PATH"

RUN apt-get update \
    && apt-get upgrade -y --no-install-recommends \
    && rm -rf /var/lib/apt/lists/* \
    && rm -rf /usr/local/lib/python3.12/ensurepip \
    && /usr/local/bin/python -m pip install --no-cache-dir --upgrade "setuptools>=78.1.1" \
    && groupadd --gid 10001 nexanotes \
    && useradd --uid 10001 --gid 10001 --shell /usr/sbin/nologin --create-home nexanotes

WORKDIR /app
RUN chown nexanotes:nexanotes /app
COPY --from=builder /opt/venv /opt/venv
COPY --chown=nexanotes:nexanotes app/ ./app/
COPY --chown=nexanotes:nexanotes wsgi.py .

USER 10001

EXPOSE 5000
CMD ["gunicorn", "-b", "0.0.0.0:5000", "wsgi:app"]