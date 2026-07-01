# --- Build Stage ---
FROM python:3.11-slim AS builder
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir --user -r requirements.txt

# --- Final Secure Runtime Stage ---
FROM python:3.11-slim
WORKDIR /app

# Run as non-root user for security
RUN useradd -u 10001 appuser
USER 10001

# Copy dependencies with proper ownership
COPY --chown=appuser:appuser --from=builder /root/.local /home/appuser/.local
# Copy code with proper ownership
COPY --chown=appuser:appuser app.py .

# Environment settings to optimize Python inside container & avoid read-only FS crashes
ENV PATH=/home/appuser/.local/bin:$PATH \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

EXPOSE 8080
CMD ["gunicorn", "--bind", "0.0.0.0:8080", "app:app"]