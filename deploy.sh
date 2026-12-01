#!/usr/bin/env bash
set -euo pipefail
STUDENT_ID=$(printf '%02d' "${1:?Usage: $0 <student_id>}")
OVERLAY="student${STUDENT_ID}_overlay.qcow2"
VNC_DISPLAY="$((10#$STUDENT_ID))"
HOST_WINRM_PORT="$((15985 + 10#$STUDENT_ID))"
PID_FILE="/tmp/trusttrap_deploy_s${STUDENT_ID}.pid"

[ -f "$OVERLAY" ] || { echo "[!] Overlay not found. Run ./generate_student.sh $STUDENT_ID first."; exit 1; }

echo "[*] Deploying student $STUDENT_ID VM..."
qemu-system-x86_64 \
    -m 4096 -smp 1 -machine pc -accel kvm \
    -drive "file=${OVERLAY},format=qcow2,if=ide" \
    -netdev "user,id=n0,hostfwd=tcp::${HOST_WINRM_PORT}-:5985" \
    -device e1000,netdev=n0 \
    -vnc "127.0.0.1:${VNC_DISPLAY}" \
    -daemonize -pidfile "$PID_FILE"

echo "[+] VM running! PID: $(cat $PID_FILE)"
echo "    WinRM port:  $HOST_WINRM_PORT"
echo "    VNC:         vncviewer 127.0.0.1:$((5900 + VNC_DISPLAY))"
echo "    Stop VM:     kill \$(cat $PID_FILE)"
