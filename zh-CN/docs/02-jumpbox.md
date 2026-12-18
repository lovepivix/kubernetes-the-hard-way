# 配置跳板机（Jumpbox）

在本实验中，你将把四台机器中的一台配置为 `jumpbox`（跳板机）。在本教程的后续步骤中，你将使用这台机器来执行各种命令。虽然使用专用的机器是为了确保环境一致性，但这些命令实际上也可以在几乎任何机器上运行，包括你个人运行 macOS 或 Linux 的工作站。

你可以把 `jumpbox` 看作是从零开始搭建 Kubernetes 集群时使用的管理主机和大本营。在开始之前，我们需要安装一些命令行实用工具，并克隆 Kubernetes The Hard Way 的 Git 仓库，该仓库中包含本教程后续配置各个 Kubernetes 组件所需的额外配置文件。

登录到 `jumpbox`：

```bash
ssh root@jumpbox
```

所有命令都将以 `root` 用户身份运行。这样做是为了方便操作，并减少完成全部配置所需的命令数量。

> **提示**：如果你直接使用 Fedora 宿主机或个人工作站作为 `jumpbox`（非 `root` 用户），可以先执行 `sudo -i` 切换到 `root`，或在需要管理员权限的命令（安装软件包、复制 `kubectl` 到 `/usr/local/bin/`）前加上 `sudo`。

### 安装命令行工具

现在你已经以 `root` 用户身份登录到 `jumpbox` 机器上，接下来将安装本教程中用于执行各项任务的命令行工具。

**Debian：**

```bash
{
  apt-get update
  apt-get -y install wget curl vim openssl git
}
```

**Fedora：**

```bash
{
  dnf install -y wget curl vim openssl git
}
```

### 同步 GitHub 仓库

现在来下载本教程的副本，其中包含从零开始构建 Kubernetes 集群所需的配置文件和模板。使用 `git` 命令克隆 Kubernetes The Hard Way 的 Git 仓库：

```bash
git clone --depth 1 \
  https://github.com/kelseyhightower/kubernetes-the-hard-way.git
```

进入 `kubernetes-the-hard-way` 目录：

```bash
cd kubernetes-the-hard-way
```

这将是本教程剩余部分的工作目录。如果你在操作过程中迷失了当前路径，可以在 `jumpbox` 上运行 `pwd` 命令来确认自己是否处于正确目录中：

```bash
pwd
```

```text
/root/kubernetes-the-hard-way
```

### 下载二进制文件

在本节中，你将下载各个 Kubernetes 组件的二进制文件。这些二进制文件将保存在 `jumpbox` 上的 `downloads` 目录中，从而避免为 Kubernetes 集群中的每台机器重复下载二进制文件，节省完成本教程所需的网络带宽。

根据你的硬件架构，需要下载的二进制文件列在 `downloads-amd64.txt` 或 `downloads-arm64.txt` 文件中，你可以使用 `cat` 命令查看：

**Debian：**

```bash
cat downloads-$(dpkg --print-architecture).txt
```

**Fedora：**

Fedora 默认没有 `dpkg` 命令，可以通过 `uname -m` 映射出对应的架构名称（`x86_64` 对应 `amd64`，`aarch64` 对应 `arm64`）：

```bash
{
  ARCH=$(uname -m | sed -e 's/x86_64/amd64/' -e 's/aarch64/arm64/')
  cat downloads-${ARCH}.txt
}
```

使用 `wget` 命令将二进制文件下载到名为 `downloads` 的目录中：

**Debian：**

```bash
wget -q --show-progress \
  --https-only \
  --timestamping \
  -P downloads \
  -i downloads-$(dpkg --print-architecture).txt
```

**Fedora：**

```bash
{
  ARCH=$(uname -m | sed -e 's/x86_64/amd64/' -e 's/aarch64/arm64/')
  wget -q --show-progress \
    --https-only \
    --timestamping \
    -P downloads \
    -i downloads-${ARCH}.txt
}
```

根据你的网络速度，下载超过 `500` MB 的二进制文件可能需要一些时间。下载完成后，可以使用 `ls` 命令列出它们：

```bash
ls -oh downloads
```

从发布压缩包中解压各组件二进制文件，并将其整理到 `downloads` 目录下。

**Debian：**

```bash
{
  ARCH=$(dpkg --print-architecture)
  mkdir -p downloads/{client,cni-plugins,controller,worker}
  tar -xvf downloads/crictl-v1.32.0-linux-${ARCH}.tar.gz \
    -C downloads/worker/
  tar -xvf downloads/containerd-2.1.0-beta.0-linux-${ARCH}.tar.gz \
    --strip-components 1 \
    -C downloads/worker/
  tar -xvf downloads/cni-plugins-linux-${ARCH}-v1.6.2.tgz \
    -C downloads/cni-plugins/
  tar -xvf downloads/etcd-v3.6.0-rc.3-linux-${ARCH}.tar.gz \
    -C downloads/ \
    --strip-components 1 \
    etcd-v3.6.0-rc.3-linux-${ARCH}/etcdctl \
    etcd-v3.6.0-rc.3-linux-${ARCH}/etcd
  mv downloads/{etcdctl,kubectl} downloads/client/
  mv downloads/{etcd,kube-apiserver,kube-controller-manager,kube-scheduler} \
    downloads/controller/
  mv downloads/{kubelet,kube-proxy} downloads/worker/
  mv downloads/runc.${ARCH} downloads/worker/runc
}
```

**Fedora：**

```bash
{
  ARCH=$(uname -m | sed -e 's/x86_64/amd64/' -e 's/aarch64/arm64/')
  mkdir -p downloads/{client,cni-plugins,controller,worker}
  tar -xvf downloads/crictl-v1.32.0-linux-${ARCH}.tar.gz \
    -C downloads/worker/
  tar -xvf downloads/containerd-2.1.0-beta.0-linux-${ARCH}.tar.gz \
    --strip-components 1 \
    -C downloads/worker/
  tar -xvf downloads/cni-plugins-linux-${ARCH}-v1.6.2.tgz \
    -C downloads/cni-plugins/
  tar -xvf downloads/etcd-v3.6.0-rc.3-linux-${ARCH}.tar.gz \
    -C downloads/ \
    --strip-components 1 \
    etcd-v3.6.0-rc.3-linux-${ARCH}/etcdctl \
    etcd-v3.6.0-rc.3-linux-${ARCH}/etcd
  mv downloads/{etcdctl,kubectl} downloads/client/
  mv downloads/{etcd,kube-apiserver,kube-controller-manager,kube-scheduler} \
    downloads/controller/
  mv downloads/{kubelet,kube-proxy} downloads/worker/
  mv downloads/runc.${ARCH} downloads/worker/runc
}
```

```bash
rm -rf downloads/*gz
```

为二进制文件赋予可执行权限。

```bash
{
  chmod +x downloads/{client,cni-plugins,controller,worker}/*
}
```

### 安装 kubectl

在本节中，你将在 `jumpbox` 机器上安装 Kubernetes 官方客户端命令行工具 `kubectl`。在后续教程中搭建好集群后，你将使用 `kubectl` 与 Kubernetes 控制平面进行交互。

将 `kubectl` 二进制文件复制到 `/usr/local/bin/` 目录（并确保其可执行）：

```bash
{
  cp downloads/client/kubectl /usr/local/bin/
}
```

至此 `kubectl` 已安装完成，可以通过运行 `kubectl` 命令进行验证：

```bash
kubectl version --client
```

```text
Client Version: v1.32.3
Kustomize Version: v5.5.0
```

至此，`jumpbox` 已经配置好了完成本教程所有实验所需的全部命令行工具和实用程序。

下一步：[准备计算资源](03-compute-resources.md)
