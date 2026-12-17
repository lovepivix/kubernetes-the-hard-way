# 前置条件

在本实验中，你将确认学习本教程所需的机器配置要求。

## 虚拟机或物理机

本教程需要四（4）台运行 Debian 12 (bookworm) 的 ARM64 或 AMD64 架构虚拟机或物理机。下表列出了这四台机器及其 CPU、内存和存储要求。

| 名称    | 说明               | CPU | 内存  | 存储 |
|---------|--------------------|-----|-------|------|
| jumpbox | 管理主机（跳板机） | 1   | 512MB | 10GB |
| server  | Kubernetes 服务器  | 1   | 2GB   | 20GB |
| node-0  | Kubernetes 工作节点 | 1   | 2GB   | 20GB |
| node-1  | Kubernetes 工作节点 | 1   | 2GB   | 20GB |

如何准备这些机器完全取决于你，唯一的要求是每台机器都满足上述系统要求，包括硬件规格和操作系统版本。当你准备好全部四台机器后，通过查看 `/etc/os-release` 文件来验证操作系统版本是否符合要求：

```bash
cat /etc/os-release
```

你应该会看到类似以下的输出：

```text
PRETTY_NAME="Debian GNU/Linux 12 (bookworm)"
NAME="Debian GNU/Linux"
VERSION_ID="12"
VERSION="12 (bookworm)"
VERSION_CODENAME=bookworm
ID=debian
```

下一步：[配置跳板机（Jumpbox）](02-jumpbox.md)
