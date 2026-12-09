# hangar-api
FROM python:3.12-slim
ENV PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
WORKDIR /srv
COPY requirements.txt .
RUN pip install -r requirements.txt
COPY app.py .
RUN useradd --system --uid 10001 hangar
USER 10001
EXPOSE 8080
CMD ["python", "app.py"]
