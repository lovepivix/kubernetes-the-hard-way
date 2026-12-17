# 生成数据加密配置和密钥

Kubernetes 存储着各种数据，包括集群状态、应用配置以及 Secret。Kubernetes 支持对集群数据进行[静态加密](https://kubernetes.io/docs/tasks/administer-cluster/encrypt-data)（encrypt cluster data at rest）。

在本实验中，你将生成一个加密密钥以及一份适用于加密 Kubernetes Secret 的[加密配置](https://kubernetes.io/docs/tasks/administer-cluster/encrypt-data/#understanding-the-encryption-at-rest-configuration)。

## 加密密钥

生成一个加密密钥：

```bash
export ENCRYPTION_KEY=$(head -c 32 /dev/urandom | base64)
```

## 加密配置文件

创建 `encryption-config.yaml` 加密配置文件：

```bash
envsubst < configs/encryption-config.yaml \
  > encryption-config.yaml
```

将 `encryption-config.yaml` 加密配置文件复制到控制平面节点：

```bash
scp encryption-config.yaml root@server:~/
```

下一步：[搭建 etcd 集群](07-bootstrapping-etcd.md)
