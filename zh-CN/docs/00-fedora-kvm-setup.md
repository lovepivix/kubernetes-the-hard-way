# 基于 Fedora 45 (KVM/libvirt) 准备实验环境

本指南用于在 **Fedora 45（32G 内存 / 1TB SSD）** 宿主机上，通过 KVM/libvirt + Debian 12 官方云镜像一键创建本教程所需的 4 台 Debian 12 虚拟机，并为每台虚拟机分配同一虚拟局域网内的固定 IPv4 地址。

## 为什么全部部署在 Fedora 45 的虚拟机中？

1. **避免影响已有业务机器**：2 核 4G / 50G 的 Ubuntu 云服务器内存余量有限，直接在其上安装 Kubernetes 组件（修改 `/etc/hosts`、`sysctl`、`iptables`、关闭 swap）容易干扰原有服务。
2. **满足同网段 IPv4 互通前提**：[准备计算资源](03-compute-resources.md) 与 [配置 Pod 网络路由](11-pod-network-routes.md) 依赖 `server`、`node-0`、`node-1` 在同一 IPv4 子网内直连路由（`ip route add 10.200.x.0/24 via <节点IPv4>`）。全部开在同一个 libvirt 虚拟网桥（`192.168.122.0/24`）下可零配置直接互通。
3. **100% 兼容教程环境且易于清理**：教程全程基于 Debian 12（`apt-get`、`dpkg`），使用 Debian 12 虚拟机可避开 Fedora 的 `dnf` / SELinux / `firewalld` 差异，实验结束后一键销毁即可（对应 [清理环境](13-cleanup.md)）。

## 资源分配方案

| 节点名 | 建议分配 | 操作系统 | 虚拟内网 IPv4 | MAC 地址 | Pod 子网 | 说明 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `jumpbox` | 1C / 1G / 10G | Debian 12 | `192.168.122.10` | `52:54:00:10:00:10` | - | 管理跳板机（可选） |
| `server` | 2C / 2G / 20G | Debian 12 | `192.168.122.11` | `52:54:00:10:00:11` | - | 控制平面 + etcd |
| `node-0` | 2C / 2G / 20G | Debian 12 | `192.168.122.12` | `52:54:00:10:00:12` | `10.200.0.0/24` | 工作节点 0 |
| `node-1` | 2C / 2G / 20G | Debian 12 | `192.168.122.13` | `52:54:00:10:00:13` | `10.200.1.0/24` | 工作节点 1 |

> 只要 Fedora 45 宿主机本身具备 IPv4 上网能力（私网/NAT 出口即可），libvirt 默认的 `default` NAT 网络就能让内部虚拟机直接访问互联网（GitHub、Docker Hub 等），**无需再借用 Ubuntu 云服务器中转**。

## 运行前检查（确认网段不冲突）

在 Fedora 45 上执行 `ip -4 route`，确认宿主机自身的私网 IPv4 网段与以下三个网段**不重叠**：
- `192.168.122.0/24`（libvirt `default` 虚拟机内网）
- `10.200.0.0/16`（教程 Pod CIDR）
- `10.32.0.0/24`（教程 Service CIDR）

绝大多数情况下不会冲突，可直接继续下一步。

---

## 第一步：在 Fedora 45 上安装虚拟化组件

```bash
sudo dnf install -y \
  qemu-kvm \
  libvirt-daemon-kvm \
  libvirt-daemon-config-network \
  libvirt-client \
  virt-install \
  qemu-img \
  wget

sudo systemctl enable --now virtqemud.socket virtnetworkd.socket virtstoraged.socket
sudo virsh net-autostart default
sudo virsh net-start default 2>/dev/null || true
```

---

## 第二步：一键创建 Debian 12 虚拟机

创建脚本已独立保存至：[create-kthw-vms.sh](../scripts/create-kthw-vms.sh)（自动下载 Debian 12 官方 `generic` 完整内核镜像、绑定静态 DHCP IPv4、配置 `cloud-init` 开启 root SSH 登录并适配 Fedora SELinux）。

将脚本传到 Fedora 45 后执行：

```bash
# 创建全部 4 台（含 jumpbox，默认 root 密码 kthw1234）
sudo INCLUDE_JUMPBOX=1 bash create-kthw-vms.sh

# 如需自定义 root 密码（把环境变量写在 sudo 后面，避免被 sudo 清除）
sudo ROOT_PASS="your-password" bash create-kthw-vms.sh

# 若只创建 3 台集群节点（不含 jumpbox）
sudo INCLUDE_JUMPBOX=0 bash create-kthw-vms.sh
```

等待约 20~30 秒完成 `cloud-init` 后，登录 `jumpbox` 开始实验：

```bash
sudo virsh console server #查看虚拟机运行情况
sudo virsh net-dhcp-leases default
ssh root@192.168.122.10
```

在 [准备计算资源](03-compute-resources.md) 中，可直接跳过“启用 root SSH 访问”一节，并写入以下 `machines.txt`：

```text
192.168.122.11 server.kubernetes.local server
192.168.122.12 node-0.kubernetes.local node-0 10.200.0.0/24
192.168.122.13 node-1.kubernetes.local node-1 10.200.1.0/24
```

---

## 第三步（推荐）：在本机配置 SSH `ProxyJump` 直连跳板机

既然本机已通过 IPv6 SSH 连接 Fedora 45，可以在**本机**的 `~/.ssh/config` 中添加跳板配置，实现一条命令直接登录 `jumpbox`：

```sshconfig
Host fedora
  HostName <你的Fedora_IPv6地址>
  User <你的Fedora用户名>

Host kthw-jumpbox
  HostName 192.168.122.10
  User root
  ProxyJump fedora
```

配置完成后，在本机终端直接执行：

```bash
ssh kthw-jumpbox
```

在 [冒烟测试](12-smoke-test.md) 阶段如果想在本机浏览器或终端直接访问 `kubectl port-forward` 转发出来的 `8080` 端口，也可以顺手加上本地端口转发：

```bash
ssh -L 8080:127.0.0.1:8080 kthw-jumpbox
```

> **提示**：如遇 GitHub 或 Docker Hub 访问缓慢，也可按需在 `jumpbox` 导出 `http_proxy`/`https_proxy`，或在 `node-0`/`node-1` 的 `/etc/systemd/system/containerd.service.d/http-proxy.conf` 中配置代理（并记得将 `192.168.122.0/24,10.200.0.0/16,10.32.0.0/24` 加入 `NO_PROXY`）。

---

## 第四步：实验结束一键清理

清理脚本已独立保存至：[cleanup-kthw-vms.sh](../scripts/cleanup-kthw-vms.sh)（对应 [清理环境](13-cleanup.md)）：

```bash
sudo bash cleanup-kthw-vms.sh
```

---

下一步：[前置条件](01-prerequisites.md) 或直接开始 [配置跳板机（Jumpbox）](02-jumpbox.md)
实际地址注意机器连通性探查：尤其内网