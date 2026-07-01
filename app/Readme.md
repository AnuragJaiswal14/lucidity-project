Python Code
This directory contains the source code, dependency definitions, and containerization configuration for the "Hello World" microservice. The application is built using Flask, instrumented natively for Prometheus monitoring, and hardened for production using a secure, non-root, multi-stage Docker build.
### Prerequisites
* Python 3.11+ installed locally.

### Application Verification /Execution Steps
1. Navigate to the application root directory:
   cd app/
Instantiate and activate a local Python virtual environment:
python3 -m venv venv
source venv/bin/activate

2. Install the application runtime dependencies:
pip install --no-cache-dir -r requirements.txt

3. Start the application locally:
python3 app.py

Validation Queries
1. curl http://localhost:8080/
2. curl http://localhost:8080/healthz
3. curl http://localhost:8080/metrics


### Command to build the image
docker run -d -p 8080:8080 --name hello-world-test hello-world-app:local
### Command to Spin the container locally
docker run -d -p 8080:8080 --name hello-world-test hello-world-app:local