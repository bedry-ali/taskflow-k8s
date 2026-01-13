#!/bin/bash
set -e

echo "=== TaskFlow tests ==="

echo "[1] Frontend -> Gateway (should work)"
kubectl exec -n taskflow-frontend deploy/frontend -- wget -qO- http://api-gateway-svc:3000/health
echo ""

echo "[2] Gateway -> Backend (should work)"
kubectl exec -n taskflow-frontend deploy/api-gateway -- wget -qO- http://auth-svc.taskflow-backend.svc.cluster.local:5000
kubectl exec -n taskflow-frontend deploy/api-gateway -- wget -qO- http://tasks-svc.taskflow-backend.svc.cluster.local:8081
kubectl exec -n taskflow-frontend deploy/api-gateway -- wget -qO- http://notifications-svc.taskflow-backend.svc.cluster.local:3001
kubectl exec -n taskflow-frontend deploy/api-gateway -- wget -qO- http://metrics-svc.taskflow-backend.svc.cluster.local:5001
echo ""

echo "[3] Frontend -> Auth direct (should TIMEOUT / be BLOCKED)"
set +e
kubectl exec -n taskflow-frontend deploy/frontend -- wget -qO- --timeout=3 http://auth-svc.taskflow-backend:5000
RC=$?
set -e
if [ $RC -eq 0 ]; then
  echo "❌ ERROR: Frontend can reach Auth directly (NetworkPolicy not working)"
  exit 1
else
  echo "✅ OK: Direct access blocked (timeout or failure)"
fi
echo ""

echo "[4] Tasks -> Auth direct (should work)"
kubectl exec -n taskflow-backend deploy/tasks -c health-checker -- curl -s http://auth-svc:5000
echo ""

echo "[5] Health-checker -> Metrics (should work)"
kubectl exec -n taskflow-backend deploy/tasks -c health-checker -- curl -s http://metrics-svc:5001
echo ""

echo "✅ All tests passed!"
