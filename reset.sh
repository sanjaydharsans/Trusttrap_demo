#!/usr/bin/env bash
set -euo pipefail

STUDENT_ID=$(printf '%02d' "${1:?Usage: $0 <student_id>}")
OVERLAY="student${STUDENT_ID}_overlay.qcow2"
PID_FILE="/tmp/trusttrap_deploy_s${STUDENT_ID}.pid"

echo "[1] Stopping VM if running..."
[ -f "$PID_FILE" ] && kill "$(cat $PID_FILE)" 2>/dev/null; rm -f "$PID_FILE"

echo "[2] Archiving old answer key..."
mkdir -p archive
[ -f "config_student${STUDENT_ID}.json" ] && \
    mv "config_student${STUDENT_ID}.json" "archive/config_student${STUDENT_ID}_$(date +%s).json"

echo "[3] Deleting old overlay..."
rm -f "$OVERLAY"

echo "[4] Regenerating fresh student VM..."
./generate_student.sh "$STUDENT_ID"
