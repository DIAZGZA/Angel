#!/bin/bash
INPUT=$(echo "$1" | xargs)
PIN=$(echo "$INPUT" | awk '{print $1}')
COMMAND=$(echo "$INPUT" | cut -d' ' -f2-)
TOKEN=$(grep "assist_button_token" /srv/homeassistant/secrets.yaml | sed 's/.*: *//' | tr -d '"')

# submit job
SUBMIT=$(curl -s -X POST http://127.0.0.1:9999 \
  -H "Content-Type: application/json" \
  -d "{\"pin\": \"$PIN\", \"command\": \"$COMMAND\"}")

ERROR=$(echo "$SUBMIT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('error',''))" 2>/dev/null)
if [ -n "$ERROR" ]; then
    echo "❌ $ERROR"
    exit 1
fi

JOB_ID=$(echo "$SUBMIT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('job_id',''))")

# poll in background never block Asterisk
(
while true; do
    sleep 3
    STATUS=$(curl -s http://127.0.0.1:9999/job/$JOB_ID)
    STATE=$(echo "$STATUS" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('status',''))" 2>/dev/null)
    if [ "$STATE" = "done" ]; then
        OUTPUT=$(echo "$STATUS" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('output',''))")
        RESULT_FILE="/tmp/agent-${JOB_ID}.txt"
        echo "$OUTPUT" > "$RESULT_FILE"
        curl -s -X POST \
          -H "Authorization: Bearer $TOKEN" \
          -H "Content-Type: application/json" \
          http://127.0.0.1:8123/api/services/notify/your_phone \
          -d "{\"title\": \"✅ Agent Job ${JOB_ID} Ready\", \"message\": \"Run: Agent: PIN cat $RESULT_FILE\"}"
        break
    fi
done
) &

echo "⏳ Job ${JOB_ID} queued - notification when done"
