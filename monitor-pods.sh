#!/bin/bash

# PRTG Kubernetes Pod Monitor
# Requires kubectl access to the cluster

NAMESPACE="${1:-all}"

if ! command -v kubectl >/dev/null 2>&1; then
    echo "<prtg><error>1</error><text>kubectl not installed</text></prtg>"
    exit 0
fi

if [[ "$NAMESPACE" == "all" ]]; then
    PODS=$(kubectl get pods -A --no-headers 2>/dev/null)
else
    PODS=$(kubectl get pods -n "$NAMESPACE" --no-headers 2>/dev/null)
fi

if [[ $? -ne 0 ]]; then
    echo "<prtg><error>1</error><text>Unable to query Kubernetes</text></prtg>"
    exit 0
fi

TOTAL=0
HEALTHY=0
UNHEALTHY=0
PENDING=0
RESTARTS=0

while read -r namespace name ready status restarts age; do

    [[ -z "$name" ]] && continue

    TOTAL=$((TOTAL + 1))
    RESTARTS=$((RESTARTS + restarts))

    if [[ "$status" == "Running" && "$ready" == *"/"* ]]; then
        current=${ready%/*}
        desired=${ready#*/}

        if [[ "$current" == "$desired" && "$current" -gt 0 ]]; then
            HEALTHY=$((HEALTHY + 1))
        else
            UNHEALTHY=$((UNHEALTHY + 1))
        fi

    elif [[ "$status" == "Pending" ]]; then
        PENDING=$((PENDING + 1))
        UNHEALTHY=$((UNHEALTHY + 1))
    else
        UNHEALTHY=$((UNHEALTHY + 1))
    fi

done <<< "$PODS"

cat <<EOF
<prtg>
  <result>
    <channel>Total Pods</channel>
    <value>$TOTAL</value>
  </result>
  <result>
    <channel>Healthy Pods</channel>
    <value>$HEALTHY</value>
  </result>
  <result>
    <channel>Unhealthy Pods</channel>
    <value>$UNHEALTHY</value>
    <limitmaxwarning>0</limitmaxwarning>
    <limitmode>1</limitmode>
  </result>
  <result>
    <channel>Pending Pods</channel>
    <value>$PENDING</value>
  </result>
  <result>
    <channel>Total Restarts</channel>
    <value>$RESTARTS</value>
  </result>
  <text>Kubernetes pod health check completed</text>
</prtg>
EOF

exit 0
