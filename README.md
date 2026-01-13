# TaskFlow – Kubernetes Final Project

## 1. Architecture Overview

TaskFlow is a distributed task management application deployed on Kubernetes using a **microservices architecture**. The system is split into two namespaces to ensure isolation and security:

* **taskflow-frontend**
* **taskflow-backend**

### Services

**Frontend namespace**

* Frontend (nginx) – port 80 (NodePort 30080)
* API Gateway (nginx) – port 3000

**Backend namespace**

* Auth – port 5000 (with audit sidecar)
* Tasks – port 8081 (with health-checker sidecar)
* Notifications – port 3001
* Metrics – port 5001

All external traffic enters through the **Frontend**, then goes through the **API Gateway**, which routes requests to backend services.

---

## 2. Communication Flows

### Flow 1 – User Request Path

User → Frontend → API Gateway → Backend services

Example:

* `GET /api/auth` → forwarded by Gateway to `auth-svc:5000`

### Flow 2 – Direct Service Communication

* Tasks → Auth (direct call)
* Used for token validation
* Bypasses the API Gateway

### Flow 3 – Sidecar Communication

* Auth container communicates with audit sidecar via `localhost:9090`
* Same pod, no Service exposure

### Flow 4 – Health Monitoring

* Health-checker sidecar (Tasks pod)
* Periodically curls `metrics-svc:5001` every 5 seconds

---

## 3. Pod Architecture

### Auth Pod (2 containers)

* Main container: `hashicorp/http-echo` on port 5000
* Sidecar: audit logger on port 9090
* Communication via `localhost`

### Tasks Pod (2 containers)

* Main container: `hashicorp/http-echo` on port 8081
* Sidecar: `curlimages/curl` health-checker
* Periodic health checks to Metrics service

---

## 4. Deployment Instructions

### Prerequisites

* Kubernetes cluster (Killercoda or local)
* kubectl configured

### Deploy

```bash
kubectl apply -f namespaces/
kubectl apply -f backend/
kubectl apply -f frontend/
```

Or use:

```bash
./deploy.sh
```

### Cleanup

```bash
./cleanup.sh
```

---

## 5. Testing

### Check Pods

```bash
kubectl get pods -n taskflow-backend
kubectl get pods -n taskflow-frontend
```

Auth and Tasks must show **2/2 READY**.

### External Tests

```bash
curl http://<node-ip>:30080/api/health
curl http://<node-ip>:30080/api/auth
curl http://<node-ip>:30080/api/tasks
curl http://<node-ip>:30080/api/notifications
curl http://<node-ip>:30080/api/metrics
```

### NetworkPolicy Tests

Allowed:

```bash
kubectl exec -n taskflow-frontend deploy/frontend -- wget -qO- http://api-gateway-svc:3000/health
kubectl exec -n taskflow-backend deploy/tasks -c health-checker -- curl -s http://auth-svc:5000
```

Blocked:

```bash
kubectl exec -n taskflow-frontend deploy/frontend -- wget -qO- --timeout=3 http://auth-svc.taskflow-backend:5000
```

---

## 6. NetworkPolicies Explanation

### Backend Namespace

* **default-deny-all**: blocks all ingress/egress by default
* **allow-dns-egress**: allows DNS resolution (port 53)
* **allow-from-gateway**: allows API Gateway to reach backend services
* **allow-tasks-to-auth**: allows direct Tasks → Auth communication
* **allow-metrics-from-tasks**: allows health-checker → Metrics

### Frontend Namespace

* Frontend egress restricted to API Gateway only

This ensures **least-privilege networking** and strict service isolation.

---

## 7. Secrets Management

* Secrets created: `auth-secrets`, `api-keys`
* Mounted as volumes at `/etc/secrets`
* **No environment variables used** (security best practice)

---

## 8. Scripts

* `deploy.sh`: full deployment
* `cleanup.sh`: namespace cleanup
* `test.sh`: automated communication tests

---

## 9. Challenges Encountered

* NetworkPolicy ordering and DNS blocking issues
* Init container dependencies between services
* Windows PowerShell vs Linux shell differences

All issues were resolved by incremental testing and log inspection.

---

## 10. Conclusion

This project demonstrates a complete Kubernetes microservices deployment with:

* Secure networking
* Sidecar and init container patterns
* Proper health monitoring
* Production-ready configuration

****************