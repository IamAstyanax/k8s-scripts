
#!/bin/bash

NAMESPACE=""

PODS=$(kubectl get pods -n "$NAMESPACE" -o json 2>/dev/null)

if [[ $? -ne 0 ]]; then
    echo "<prtg><error>1</error><text>Unable to query AWX namespace</text></prtg>"
    exit 0
fi

TOTAL=$(echo "$PODS" | jq '.items | length')

HEALTHY=$(echo "$PODS" | jq '
[
  .items[] |
  select(.status.phase == "Running") |
  select(
    ([.status.containerStatuses[]?.ready] | all)
    and
    ([.status.initContainerStatuses[]?.ready] | all)
  )
] | length
')

PENDING=$(echo "$PODS" | jq '
[.items[] | select(.status.phase == "Pending")] | length
')

UNHEALTHY=$((TOTAL - HEALTHY - PENDING))

RESTARTS=$(echo "$PODS" | jq '
[.items[].status.containerStatuses[]?.restartCount] | add // 0
')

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
  <text>namespace pod monitoring</text>
</prtg>
EOF

exit 0
