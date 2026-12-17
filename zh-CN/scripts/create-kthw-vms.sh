#!/usr/bin/env bash
set -euo pipefail

# 可按需修改的参数
ROOT_PASS="${ROOT_PASS:-kthw1234}"       # 各 VM 的 root 密码（供 Lab 03 ssh-copy-id 使用）
INCLUDE_JUMPBOX="${INCLUDE_JUMPBOX:-0}" # 1=创建4台(含jumpbox), 0=只创建3台集群节点
IMG_DIR="/var/lib/libvirt/images/kthw"  # 放在 libvirt 默认目录，自动适配 Fedora SELinux
CI_BASE="/tmp/kthw-cloudinit"

# 自动识别架构
case "$(uname -m)" in
  x86_64)  ARCH="amd64" ;;
  aarch64) ARCH="arm64" ;;
  *) echo "不支持的架构: $(uname -m)" >&2; exit 1 ;;
esac

BASE_IMG="${IMG_DIR}/debian-12-generic-${ARCH}.qcow2"
IMG_URL="https://cloud.debian.org/images/cloud/bookworm/latest/debian-12-generic-${ARCH}.qcow2"

mkdir -p "${IMG_DIR}" "${CI_BASE}"

# 1. 下载 Debian 12 官方完整内核云镜像（支持 IPv6）
if [[ ! -f "${BASE_IMG}" ]]; then
  echo ">>> 正在下载 Debian 12 (${ARCH}) 云镜像..."
  wget --show-progress -O "${BASE_IMG}.tmp" "${IMG_URL}"
  mv "${BASE_IMG}.tmp" "${BASE_IMG}"
  chmod 644 "${BASE_IMG}"
fi

# 自动读取当前用户（或 root）的 SSH 公钥，方便宿主机免密登录各 VM
HOST_PUBKEY=""
for key in "${HOME}/.ssh/id_ed25519.pub" "${HOME}/.ssh/id_rsa.pub" /root/.ssh/id_ed25519.pub /root/.ssh/id_rsa.pub; do
  if [[ -f "${key}" ]]; then
    HOST_PUBKEY="$(cat "${key}")"
    break
  fi
done

# 2. 定义虚拟机列表: 名称|FQDN|vCPU|内存MB|磁盘GB|MAC|固定IPv4
VMS=()
if [[ "${INCLUDE_JUMPBOX}" == "1" ]]; then
  VMS+=("jumpbox|jumpbox.kubernetes.local|1|1024|10|52:54:00:10:00:10|192.168.122.10")
fi
VMS+=(
  "server|server.kubernetes.local|2|2048|20|52:54:00:10:00:11|192.168.122.11"
  "node-0|node-0.kubernetes.local|2|2048|20|52:54:00:10:00:12|192.168.122.12"
  "node-1|node-1.kubernetes.local|2|2048|20|52:54:00:10:00:13|192.168.122.13"
)

for entry in "${VMS[@]}"; do
  IFS='|' read -r NAME FQDN VCPUS RAM_MB DISK_GB MAC IP <<< "${entry}"

  if virsh dominfo "${NAME}" >/dev/null 2>&1; then
    echo ">>> 虚拟机 ${NAME} 已存在，跳过。"
    continue
  fi

  echo ">>> 正在创建虚拟机: ${NAME} (${VCPUS}C / ${RAM_MB}MB / ${DISK_GB}G / ${IP})"

  # 绑定静态 DHCP 租约（不依赖 VM 内网卡名）
  virsh net-update default delete ip-dhcp-host "<host mac='${MAC}'/>" --live --config 2>/dev/null || true
  virsh net-update default add-last ip-dhcp-host \
    "<host mac='${MAC}' name='${NAME}' ip='${IP}'/>" --live --config

  # 基于基础镜像创建写时复制（CoW）系统盘
  VM_DISK="${IMG_DIR}/${NAME}.qcow2"
  qemu-img create -f qcow2 -F qcow2 -b "${BASE_IMG}" "${VM_DISK}" "${DISK_GB}G" >/dev/null

  # 生成 cloud-init 配置（已开启 root SSH 登录，Lab 03 可直接跳过手动改 sshd_config）
  CI_DIR="${CI_BASE}/${NAME}"
  mkdir -p "${CI_DIR}"

  cat > "${CI_DIR}/meta-data" <<EOF
instance-id: ${NAME}
local-hostname: ${NAME}
EOF

  cat > "${CI_DIR}/user-data" <<EOF
#cloud-config
hostname: ${NAME}
fqdn: ${FQDN}
manage_etc_hosts: false
disable_root: false
ssh_pwauth: true
chpasswd:
  expire: false
  list: |
    root:${ROOT_PASS}
write_files:
  - path: /etc/ssh/sshd_config.d/99-kthw.conf
    content: |
      PermitRootLogin yes
      PasswordAuthentication yes
runcmd:
  - systemctl reload ssh || systemctl restart ssh
EOF

  if [[ -n "${HOST_PUBKEY}" ]]; then
    cat >> "${CI_DIR}/user-data" <<EOF
users:
  - name: root
    ssh_authorized_keys:
      - ${HOST_PUBKEY}
EOF
  fi

  # 修复 SELinux 标签
  restorecon -RF "${IMG_DIR}" >/dev/null 2>&1 || true

  # 创建并启动虚拟机
  virt-install \
    --name "${NAME}" \
    --memory "${RAM_MB}" \
    --vcpus "${VCPUS}" \
    --disk "path=${VM_DISK},format=qcow2,bus=virtio" \
    --os-variant debian12 \
    --network "network=default,model=virtio,mac=${MAC}" \
    --graphics none \
    --console pty,target_type=serial \
    --import \
    --cloud-init "user-data=${CI_DIR}/user-data,meta-data=${CI_DIR}/meta-data" \
    --noautoconsole >/dev/null
done

echo ""
echo "=== 全部虚拟机已启动，等待约 20~30 秒完成首次 cloud-init 初始化 ==="
virsh list --all
echo ""
echo "默认 root 密码: ${ROOT_PASS}"
echo "登录跳板机:     ssh root@192.168.122.10"
echo ""
echo "在 Lab 03 中，你的 machines.txt 可直接写入："
cat <<'EOF'
192.168.122.11 server.kubernetes.local server
192.168.122.12 node-0.kubernetes.local node-0 10.200.0.0/24
192.168.122.13 node-1.kubernetes.local node-1 10.200.1.0/24
EOF
