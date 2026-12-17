#!/usr/bin/env bash
set -euo pipefail

for NAME in jumpbox server node-0 node-1; do
  if virsh dominfo "${NAME}" >/dev/null 2>&1; then
    virsh destroy "${NAME}" 2>/dev/null || true
    virsh undefine "${NAME}" --remove-all-storage --nvram 2>/dev/null || virsh undefine "${NAME}" --remove-all-storage
  fi
done

for MAC in 52:54:00:10:00:10 52:54:00:10:00:11 52:54:00:10:00:12 52:54:00:10:00:13; do
  virsh net-update default delete ip-dhcp-host "<host mac='${MAC}'/>" --live --config 2>/dev/null || true
done

rm -rf /tmp/kthw-cloudinit
echo ">>> 全部实验虚拟机已清理完毕（基础镜像保留在 /var/lib/libvirt/images/kthw 供下次复用）。"
