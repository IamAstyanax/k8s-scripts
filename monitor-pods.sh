
#!/bin/bash

# PRTG Kubernetes

NAMESPACE=""

# Retrieve pod information
PODS=$(kubectl get pods -n "$NAMESPACE" -o json 2>/dev/null)

if [[ $? -ne 0 ]]; then
    echo "<prtg>"
    echo "  <error>1</error>"
    echo "  <text>Unable to query AWX namespace</text>"
    echo "</prtg>"
    exit 0
fi

# Count total pods
TOTAL=$(echo "$PODS" | jq '.items | length')

# Healthy: Running and all containers ready
HEALTHY=$(echo "$PODS" | jq '
[
  .items[]
  | select(.status.phase == "Running")
  | select(
      ([.status.containerStatuses[]?.ready] | all)
      and
      ([.status.initContainerStatuses[]?.ready] | all)
    )
] | length
')

# Pending pods
PENDING=$(echo "$PODS" | jq '
[.items[] | select(.status.phase == "Pending")] | length
')

# Completed pods (Succeeded)
COMPLETED=$(echo "$PODS" | jq '
[.items[] | select(.status.phase == "Succeeded")] | length
')

# Failed pods
FAILED=$(echo "$PODS" | jq '
[.items[] | select(.status.phase == "Failed")] | length
')

# Unhealthy = Running but not ready, plus failed
UNHEALTHY=$((TOTAL - HEALTHY - PENDING - COMPLETED))

# Total container restarts
RESTARTS=$(echo "$PODS" | jq '
[.items[].status.containerStatuses[]?.restartCount] | add // 0
')

# PRTG XML output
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
    <channel>Completed Pods</channel>
    <value>$COMPLETED</value>
  </result>

  <result>
    <channel>Failed Pods</channel>
    <value>$FAILED</value>
    <limitmaxwarning>0</limitmaxwarning>
    <limitmode>1</limitmode>
  </result>

  <result>
    <channel>Total Restarts</channel>
    <value>$RESTARTS</value>
  </result>

  <text>Kubernetes pod monitoring</text>
</prtg>
EOF

exit 0
