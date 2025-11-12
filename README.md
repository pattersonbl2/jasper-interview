# README — Run Docker image locally & deploy to Minikube with Helm

## Purpose
Quick guide to build the project image, run it locally with Docker, and deploy the same image to a Minikube cluster using Helm.

## Prerequisites
- Docker (local build & run)
- Minikube (local Kubernetes cluster)
- kubectl (cluster interaction)
- Helm v3+'
- Make

## Local Docker run (summary)
- Follow Readme steps here to download image. [here](https://github.com/gojasper/devops-takehome-public)
- Run the container with required environment variables (e.g., SATELLITE_NAME, SATELLITE_DESTINATION, HOSTNAME) and expose port 8080.
- The application listens on port 8080 and can be reached on the host when the container port is published.

### Commands
Build (example — adjust --platform and tag as needed)
```bash
docker build --platform linux/arm64 -t satellite-server:arm64 .
```

Run
```bash
docker run -e SATELLITE_NAME=hubble \
           -e SATELLITE_DESTINATION=america \
           -e HOSTNAME=localhost \
           -p 8080:8080 \
           satellite-server:arm64
```

Simple health check
```bash
curl -v http://localhost:8080/
```
### Minikube Setup

After installing Minikube and ensuring your image is available locally, start Minikube (example using the Docker driver):

```bash
minikube start --driver=docker
```

If Kubernetes cannot pull the local image, load it into the Minikube node:

```bash
minikube image load <image:tag>
```

Useful checks and notes:
- Verify loaded images: `minikube image list`
- Ensure your Docker daemon is running if using the Docker driver.
- If you use multiple Minikube profiles, add `--profile <name>` to the commands above.
- For load-and-redeploy workflow, rebuild the image locally and run `minikube image load` again before updating the deployment.
- If you still encounter pull issues, confirm the image tag matches exactly and check Minikube/container runtime logs.



## Helm deployment
- Keep a base values.yaml and environment override files named values-<environment>.yaml (e.g., values-stage.yaml, values-prod.yaml).
- Deploy with the appropriate values file to target different environments.

Example (Makefile helper)
```bash
# create namespace (if needed) and install/upgrade the Helm chart
make deploy ENV=Prod NAMESPACE=your-namespace
```
The Makefile creates the namespace when missing and runs `helm install --atomic` (or upgrade) with the selected values file.

## Minikube service exposure
- Option A: `minikube service <svc-name> --url` or `minikube service <svc-name>` to open the service.
- Option B: `minikube tunnel` to enable LoadBalancer-type services.
- For host-based domains locally, add an /etc/hosts entry mapping the domain to 127.0.0.1 (e.g., `satellite.local → 127.0.0.1`).

## Health checks
The chart includes liveness and readiness probes that target port 8080. Example:
```yaml
# Example health checks
livenessProbe:
  httpGet:
    path: /
    port: 8080
  initialDelaySeconds: 10
  periodSeconds: 10
  timeoutSeconds: 2

readinessProbe:
  httpGet:
    path: /
    port: 8080
  initialDelaySeconds: 5
  periodSeconds: 5
  timeoutSeconds: 1
```

## CronJob
- A CronJob runs on a two-minute schedule.
- For local Minikube testing it currently targets the service by ClusterIP as a workaround for DNS resolution issues.
- When the ClusterIP changes, redeploy so the CronJob picks up the correct IP.
- In production prefer DNS-based service names instead of hardcoded ClusterIP.

## Notes & troubleshooting
- Some Minikube operations (tunnel, networking) may require elevated privileges.
- If probes fail, check container logs and verify probe endpoints on port 8080.
- If DNS resolution inside Minikube is unreliable, verify CoreDNS status and consider the ClusterIP workaround temporarily.
- Actively investigating fixes for local DNS issues inside the cluster.

## Screenshots
![len dashboard](image.png)  
![browser view](image-1.png)
