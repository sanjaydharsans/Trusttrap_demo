#!/usr/bin/env bash
set -euo pipefail
STUDENT_ID=$(printf '%02d' "${1:?Usage: $0 <student_id>}")
BASE_IMAGE="/home/sanjay/trusttrap/output/trusttrap_base.qcow2"
OVERLAY="student${STUDENT_ID}_overlay.qcow2"
ADMIN_PASS="Packer1234!"
HOST_WINRM_PORT="$((15985 + 10#$STUDENT_ID))"
PID_FILE="/tmp/trusttrap_s${STUDENT_ID}.pid"
VENV_PYTHON="$HOME/winrm-env/bin/python3"

[ -f "$BASE_IMAGE" ] || { echo "[!] Base image not found at $BASE_IMAGE. Run ./build.sh first."; exit 1; }
[ -f "$OVERLAY" ] && rm -f "$OVERLAY"

echo "[A] Creating student overlay from base image..."
qemu-img create -f qcow2 -b "$BASE_IMAGE" -F qcow2 "$OVERLAY"

echo "[B] Starting VM headlessly (WinRM -> localhost:$HOST_WINRM_PORT)..."
qemu-system-x86_64 \
    -m 4096 -smp 1 -machine pc -accel kvm \
    -drive "file=${OVERLAY},format=qcow2,if=ide" \
    -netdev "user,id=n0,hostfwd=tcp::${HOST_WINRM_PORT}-:5985" \
    -device e1000,netdev=n0 \
    -vnc "127.0.0.1:$((10#$STUDENT_ID))" \
    -daemonize -pidfile "$PID_FILE"
echo "    VM PID: $(cat $PID_FILE)"

echo "[C] Waiting 120s for Windows to boot..."
sleep 120

echo "[D] Running selector.py to inject flags..."
"$VENV_PYTHON" selector.py "$STUDENT_ID" "127.0.0.1" "$HOST_WINRM_PORT" "$ADMIN_PASS"

echo "[E] Waiting for VM to shut down (max 3 min)..."
for i in $(seq 1 36); do
    kill -0 "$(cat $PID_FILE 2>/dev/null)" 2>/dev/null || { echo "    VM stopped"; break; }
    sleep 5
done
kill "$(cat $PID_FILE 2>/dev/null)" 2>/dev/null || true
rm -f "$PID_FILE"

echo ""
echo "=========================================="
echo " Student $STUDENT_ID DONE!"
echo " Overlay:    $OVERLAY"
echo " Answer key: config_student${STUDENT_ID}.json"
echo "=========================================="
