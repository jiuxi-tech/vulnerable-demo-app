#!/bin/bash
set -e

BISHENG_TOKEN="eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJ7XCJ1c2VyX2lkXCI6IDEsIFwidXNlcl9uYW1lXCI6IFwiMTgwNjk4NTM3NTNAMTYzLmNvbVwifSIsImV4cCI6MTc4NTkxNTMwNywiaXNzIjoiYmlzaGVuZyJ9.ThEhFvH8c4j-pEMtVsLmmvWrVDbrrSQ__JueG0Ro5S8"
WORKFLOW_ID="81cc804e1773457b82a0e7d929d901b8"
BASE_URL="http://121.196.152.255:3001"

echo "=== 步骤1: 初始化工作流 ==="
curl -s -X POST "${BASE_URL}/api/v2/workflow/invoke" \
  -H "Content-Type: application/json" \
  -b "access_token_cookie=${BISHENG_TOKEN}" \
  -d '{"workflow_id":"'${WORKFLOW_ID}'","stream":false}' > /tmp/resp1.json

SESSION_ID=$(cat /tmp/resp1.json | python3 -c "import sys,json; print(json.load(sys.stdin)['data']['session_id'])")
echo "session_id: ${SESSION_ID}"

# 提取 input 事件的 node_id 和 message_id
NODE_ID=$(cat /tmp/resp1.json | python3 -c "import sys,json; evs=json.load(sys.stdin)['data']['events']; inp=[e for e in evs if e.get('event')=='input']; print(inp[0]['node_id'] if inp else '')")
MSG_ID=$(cat /tmp/resp1.json | python3 -c "import sys,json; evs=json.load(sys.stdin)['data']['events']; inp=[e for e in evs if e.get('event')=='input']; print(inp[0]['message_id'] if inp else '')")

echo "input_node: ${NODE_ID}"
echo "message_id: ${MSG_ID}"

if [ -z "$NODE_ID" ] || [ -z "$MSG_ID" ]; then
    echo "❌ 未获取到 input 事件，工作流可能直接结束了"
    cat /tmp/resp1.json | jq .
    exit 1
fi

echo ""
echo "=== 步骤2: 传入扫描数据并执行 ==="

cat > /tmp/step2.json <<EOF
{
  "workflow_id": "${WORKFLOW_ID}",
  "stream": false,
  "session_id": "${SESSION_ID}",
  "message_id": "${MSG_ID}",
  "input": {
    "${NODE_ID}": {
      "scan_json": "{\"scan_id\":\"scan-001\",\"repo_target\":\"api-test\",\"bisheng_token\":\"${BISHENG_TOKEN}\",\"findings\":[{\"cwe\":\"CWE-89\",\"severity\":\"critical\",\"type\":\"dependency_vulnerability\",\"package\":\"lodash\",\"version\":\"4.17.19\",\"description\":\"SQL injection vulnerability in template parsing\"},{\"cwe\":\"CWE-94\",\"severity\":\"high\",\"type\":\"code_injection\",\"package\":\"express\",\"version\":\"4.18.2\",\"description\":\"Code injection via user input\"}]}",
      "scan_source": "auto",
      "negative_kb_id": "8",
      "base_url": "${BASE_URL}",
      "bisheng_token": "${BISHENG_TOKEN}"
    }
  }
}
EOF

curl -s -X POST "${BASE_URL}/api/v2/workflow/invoke" \
  -H "Content-Type: application/json" \
  -b "access_token_cookie=${BISHENG_TOKEN}" \
  -d @/tmp/step2.json | tee /tmp/resp2.json | jq .

echo ""
echo "=== 结果提取 ==="
cat /tmp/resp2.json | jq '.data.events[] | select(.event=="close") | .output_schema.message'
