#!/bin/bash
nohup agent-message.sh "$1" > /tmp/agent-wrapper-out.txt 2>&1 &
echo "⏳ Job submitted - notification when done"
