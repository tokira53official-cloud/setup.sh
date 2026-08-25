#!/usr/bin/env bash
set -e

RAM_MB=32768
VCPUS=8
DISK_SIZE=160G
VM_NAME="win10-vps"
ISO="/var/lib/libvirt/images/windows10.iso"
DISK="/var/lib/libvirt/images/${VM_NAME}.qcow2"

echo "=== Windows 10 VPS Setup ==="

if [ ! -f "$ISO" ]; then
    echo "Windows 10 ISO missing:"
    echo "$ISO"
    echo
    echo "Upload your Windows 10 ISO to that path and run this script again."
    exit 1
fi

apt-get update
apt-get install -y \
    qemu-kvm \
    libvirt-daemon-system \
    libvirt-clients \
    virtinst \
    bridge-utils \
    ovmf

systemctl enable --now libvirtd

if [ ! -e "$DISK" ]; then
    qemu-img create -f qcow2 "$DISK" "$DISK_SIZE"
fi

if virsh dominfo "$VM_NAME" >/dev/null 2>&1; then
    echo "VM already exists: $VM_NAME"
    echo "Starting existing VM..."
    virsh start "$VM_NAME" 2>/dev/null || true
    exit 0
fi

virt-install \
    --name "$VM_NAME" \
    --memory "$RAM_MB" \
    --vcpus "$VCPUS" \
    --cpu host-passthrough \
    --disk "path=$DISK,format=qcow2,bus=virtio" \
    --cdrom "$ISO" \
    --network network=default,model=virtio \
    --graphics vnc,listen=0.0.0.0 \
    --os-variant win10 \
    --boot uefi \
    --noautoconsole

echo
echo "Windows VM created successfully."
echo "VM: $VM_NAME"
echo "RAM: 32 GB"
echo "CPU: $VCPUS cores"
echo "Disk: $DISK_SIZE"
echo
echo "The disk is persistent. Rebooting the VPS will NOT delete the VM."
