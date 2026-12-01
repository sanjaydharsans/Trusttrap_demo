#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

echo "======================================"
echo " TrustTrap — Packer Build"
echo " Est. time: 90-120 minutes"
echo " WSUS step: 30-45 minutes alone"
echo "======================================"

# Pre-flight checks
command -v packer              >/dev/null 2>&1 || { echo "ERROR: packer not found"; exit 1; }
command -v qemu-system-x86_64  >/dev/null 2>&1 || { echo "ERROR: qemu not found"; exit 1; }
[ -f "iso/windows.iso" ]       || { echo "ERROR: iso/windows.iso missing"; exit 1; }
[ -f "iso/virtio-win.iso" ]    || { echo "ERROR: iso/virtio-win.iso missing"; exit 1; }
[ -c "/dev/kvm" ]              || { echo "ERROR: /dev/kvm missing — run: sudo modprobe kvm-intel"; exit 1; }

echo "Pre-flight: OK"
echo ""

# Clean previous output if it exists
if [ -d "output" ]; then
    echo "Removing old output directory..."
    rm -rf output/
fi

# Init plugin (once only — safe to re-run)
packer init trusttrap.pkr.hcl

# Run the build
packer build -force \
    -var "cpus=1" \
    -var "memory=4096" \
    trusttrap.pkr.hcl

echo ""
echo "======================================"
echo " BUILD COMPLETE!"
echo " Output: output/trusttrap_base.qcow2"
echo "======================================"
