# 搭建 Kubernetes 控制平面

在本实验中，你将搭建 Kubernetes 控制平面。以下组件将被安装到 `server` 机器上：Kubernetes API Server、Scheduler（调度器）和 Controller Manager（控制器管理器）。

## 前置条件

连接到 `jumpbox`，将 Kubernetes 二进制文件、配置文件和 systemd 单元文件复制到 `server` 机器：

```bash
scp \
  downloads/controller/kube-apiserver \
  downloads/controller/kube-controller-manager \
  downloads/controller/kube-scheduler \
  downloads/client/kubectl \
  units/kube-apiserver.service \
  units/kube-controller-manager.service \
  units/kube-scheduler.service \
  configs/kube-scheduler.yaml \
  configs/kube-apiserver-to-kubelet.yaml \
  root@server:~/
```

本实验中的命令必须在 `server` 机器上运行。使用 `ssh` 命令登录到 `server` 机器，例如：

```bash
ssh root@server
```

## 部署 Kubernetes 控制平面

创建 Kubernetes 配置目录：

```bash
mkdir -p /etc/kubernetes/config
```

### 安装 Kubernetes 控制平面二进制文件

安装 Kubernetes 二进制文件：

```bash
{
  mv kube-apiserver \
    kube-controller-manager \
    kube-scheduler kubectl \
    /usr/local/bin/
}
```

### 配置 Kubernetes API Server

```bash
{
  mkdir -p /var/lib/kubernetes/

  mv ca.crt ca.key \
    kube-api-server.key kube-api-server.crt \
    service-accounts.key service-accounts.crt \
    encryption-config.yaml \
    /var/lib/kubernetes/
}
```

配置 `kube-apiserver.service` systemd 单元文件：

```bash
mv kube-apiserver.service \
  /etc/systemd/system/kube-apiserver.service
```

### 配置 Kubernetes Controller Manager

将 `kube-controller-manager` 的 kubeconfig 文件移动到指定目录：

```bash
mv kube-controller-manager.kubeconfig /var/lib/kubernetes/
```

配置 `kube-controller-manager.service` systemd 单元文件：

```bash
mv kube-controller-manager.service /etc/systemd/system/
```

### 配置 Kubernetes Scheduler

将 `kube-scheduler` 的 kubeconfig 文件移动到指定目录：

```bash
mv kube-scheduler.kubeconfig /var/lib/kubernetes/
```

配置 `kube-scheduler.yaml` 配置文件：

```bash
mv kube-scheduler.yaml /etc/kubernetes/config/
```

配置 `kube-scheduler.service` systemd 单元文件：

```bash
mv kube-scheduler.service /etc/systemd/system/
```

### 启动控制平面服务

```bash
{
  systemctl daemon-reload

  systemctl enable kube-apiserver \
    kube-controller-manager kube-scheduler

  systemctl start kube-apiserver \
    kube-controller-manager kube-scheduler
}
```

> 请等待最多 10 秒钟，让 Kubernetes API Server 完成初始化。

你可以使用 `systemctl` 命令检查任意控制平面组件是否处于活动状态。例如，要检查 `kube-apiserver` 是否已完成初始化并正常运行，可以运行以下命令：

```bash
systemctl is-active kube-apiserver
```

如需查看包含额外进程信息和日志消息的更详细状态检查，请使用 `systemctl status` 命令：

```bash
systemctl status kube-apiserver
```

如果遇到任何错误，或者想要查看任意控制平面组件的日志，请使用 `journalctl` 命令。例如，查看 `kube-apiserver` 的日志：

```bash
journalctl -u kube-apiserver
```

### 验证

至此，Kubernetes 控制平面组件应该已经启动并运行。使用 `kubectl` 命令行工具进行验证：

```bash
kubectl cluster-info \
  --kubeconfig admin.kubeconfig
```

```text
Kubernetes control plane is running at https://127.0.0.1:6443
```

## 用于 Kubelet 授权的 RBAC

在本节中，你将配置 RBAC 权限，以允许 Kubernetes API Server 访问每个工作节点上的 Kubelet API。获取监控指标、查看日志以及在 Pod 中执行命令都需要访问 Kubelet API。

> 本教程将 Kubelet 的 `--authorization-mode` 参数设置为 `Webhook`。Webhook 模式使用 [SubjectAccessReview](https://kubernetes.io/docs/reference/access-authn-authz/authorization/#checking-api-access) API 来判定授权结果。

本节中的命令将作用于整个集群，只需在 `server` 机器上运行即可。

```bash
ssh root@server
```

创建 `system:kube-apiserver-to-kubelet` [ClusterRole](https://kubernetes.io/docs/reference/access-authn-authz/rbac/#role-and-clusterrole)（及其绑定），授予访问 Kubelet API 以及执行大多数常见 Pod 管理任务的权限：

```bash
kubectl apply -f kube-apiserver-to-kubelet.yaml \
  --kubeconfig admin.kubeconfig
```

### 验证

至此，Kubernetes 控制平面已经启动并正常运行。请在 `jumpbox` 机器上运行以下命令以验证其工作状态：

发起 HTTP 请求以获取 Kubernetes 版本信息：

```bash
curl --cacert ca.crt \
  https://server.kubernetes.local:6443/version
```

```text
{
  "major": "1",
  "minor": "32",
  "gitVersion": "v1.32.3",
  "gitCommit": "32cc146f75aad04beaaa245a7157eb35063a9f99",
  "gitTreeState": "clean",
  "buildDate": "2025-03-11T19:52:21Z",
  "goVersion": "go1.23.6",
  "compiler": "gc",
  "platform": "linux/arm64"
}
```

下一步：[搭建 Kubernetes 工作节点](09-bootstrapping-kubernetes-workers.md)
