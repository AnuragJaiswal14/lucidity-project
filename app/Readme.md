# Hello World Flask App

This is a Python Flask microservice instrumented with Prometheus metrics and containerized for deployment.

## Running Locally

### 1. Set up Virtual Environment
```bash
python3 -m venv venv
source venv/bin/activate  # On Windows: .\venv\Scripts\activate
```

### 2. Install Dependencies
```bash
pip install -r requirements.txt
```

### 3. Run the Application
```bash
python app.py
```

### 4. Verify Endpoints
Open another terminal and query:
```bash
curl http://localhost:8080/          # Returns: Hello World
curl http://localhost:8080/healthz   # Returns: {"status": "healthy"}
curl http://localhost:8080/metrics   # Returns: Prometheus exporter metrics
```

---

## Docker Container Verification

### 1. Build the Image
```bash
docker build -t hello-world-app:local .
```

### 2. Run the Container
```bash
docker run -d -p 8080:8080 --name hello-world-test hello-world-app:local
```

### 3. Verify Container Running
Verify container responses at http://localhost:8080/

### 4. Clean Up
```bash
docker rm -f hello-world-test
```