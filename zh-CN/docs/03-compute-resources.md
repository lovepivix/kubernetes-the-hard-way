# 准备计算资源

Kubernetes 需要一组机器来托管 Kubernetes 控制平面以及最终运行容器的工作节点。在本实验中，你将准备搭建 Kubernetes 集群所需的机器。

## 机器数据库

本教程将使用一个文本文件作为“机器数据库”，用来存储配置 Kubernetes 控制平面和工作节点所需的各项机器属性。以下格式表示机器数据库中的条目，每行一条：

```text
IPV4_ADDRESS FQDN HOSTNAME POD_SUBNET
```

每一列分别对应机器的 IP 地址 `IPV4_ADDRESS`、完全限定域名 `FQDN`、主机名 `HOSTNAME` 以及 IP 子网 `POD_SUBNET`。Kubernetes 为每个 `pod` 分配一个 IP 地址，而 `POD_SUBNET` 表示分配给集群中每台机器用于此目的的唯一 IP 地址范围。

下面是一个与编写本教程时所用类似的机器数据库示例。注意其中的 IP 地址已被隐藏。只要各台机器之间以及它们与 `jumpbox` 之间能够互相连通，你可以为机器分配任意 IP 地址。

```bash
cat machines.txt
```

```text
XXX.XXX.XXX.XXX server.kubernetes.local server
XXX.XXX.XXX.XXX node-0.kubernetes.local node-0 10.200.0.0/24
XXX.XXX.XXX.XXX node-1.kubernetes.local node-1 10.200.1.0/24

192.168.122.11 server.kubernetes.local server
192.168.122.12 node-0.kubernetes.local node-0 10.200.0.0/24
192.168.122.13 node-1.kubernetes.local node-1 10.200.1.0/24

```

现在轮到你创建一个 `machines.txt` 文件，填入你将用于构建 Kubernetes 集群的三台机器的详细信息。参照上面的机器数据库示例，填入你自己机器的信息。

## 配置 SSH 访问

本教程将通过 SSH 来配置集群中的各个机器。请验证你对机器数据库中列出的每台机器都具有 `root` SSH 访问权限。你可能需要通过更新 `sshd_config` 文件并重启 SSH 服务，在每个节点上启用 `root` SSH 登录。

### 启用 root SSH 访问

如果你的每台机器都已经启用了 `root` SSH 访问，可以跳过本节。

默认情况下，全新安装的 `debian` 系统会禁用 `root` 用户的 SSH 访问。这是出于安全考虑，因为 `root` 用户对类 Unix 系统拥有完全的管理控制权。如果在连接到互联网的机器上使用了弱密码，那么机器落入他人之手只是时间问题。如前所述，为了简化本教程的步骤，我们将启用通过 SSH 进行 `root` 访问。安全是一种权衡，在这里我们优先考虑操作便利性。使用你的普通用户账号通过 SSH 登录每台机器，然后使用 `su` 命令切换到 `root` 用户：

```bash
su - root
```

编辑 `/etc/ssh/sshd_config` SSH 守护进程配置文件，将 `PermitRootLogin` 选项设置为 `yes`：

```bash
sed -i \
  's/^#*PermitRootLogin.*/PermitRootLogin yes/' \
  /etc/ssh/sshd_config
```

重启 `sshd` SSH 服务，使更新后的配置文件生效：

```bash
systemctl restart sshd
```

### 生成并分发 SSH 密钥

在本节中，你将生成一对 SSH 密钥并将其分发到 `server`、`node-0` 和 `node-1` 机器上，本教程后续步骤将使用该密钥在这些机器上执行命令。请在 `jumpbox` 机器上运行以下命令。

生成一个新的 SSH 密钥：

```bash
ssh-keygen
```

```text
Generating public/private rsa key pair.
Enter file in which to save the key (/root/.ssh/id_rsa):
Enter passphrase (empty for no passphrase):
Enter same passphrase again:
Your identification has been saved in /root/.ssh/id_rsa
Your public key has been saved in /root/.ssh/id_rsa.pub
```

将 SSH 公钥复制到每台机器：

```bash
while read IP FQDN HOST SUBNET; do
  ssh-copy-id root@${IP}
done < machines.txt
```

添加完每个密钥后，验证 SSH 公钥免密登录是否正常工作：

```bash
while read IP FQDN HOST SUBNET; do
  ssh -n root@${IP} hostname
done < machines.txt
```

```text
server
node-0
node-1
```

## 主机名

在本节中，你将为 `server`、`node-0` 和 `node-1` 机器分配主机名。从 `jumpbox` 向各台机器执行命令时会用到这些主机名，同时主机名在集群内部也起着重要作用。Kubernetes 客户端将使用 `server` 主机名（而不是 IP 地址）向 Kubernetes API Server 发送命令。每个工作节点（`node-0` 和 `node-1`）在向 Kubernetes 集群注册时也会使用各自的主机名。

要为每台机器配置主机名，请在 `jumpbox` 上运行以下命令。

为 `machines.txt` 文件中列出的每台机器设置主机名：

```bash
while read IP FQDN HOST SUBNET; do
    CMD="sed -i 's/^127.0.0.1.*/127.0.0.1\t${FQDN} ${HOST}/' /etc/hosts"
    ssh -n root@${IP} "$CMD"
    ssh -n root@${IP} hostnamectl set-hostname ${HOST}
    ssh -n root@${IP} systemctl restart systemd-hostnamed
done < machines.txt
```

验证每台机器上的主机名均已正确设置：

```bash
while read IP FQDN HOST SUBNET; do
  ssh -n root@${IP} hostname --fqdn
done < machines.txt
```

```text
server.kubernetes.local
node-0.kubernetes.local
node-1.kubernetes.local
```

## 主机解析表

在本节中，你将生成一个 `hosts` 文件，并将其追加到 `jumpbox` 以及本教程使用的全部三台集群成员机器的 `/etc/hosts` 文件中。这样每台机器都可以通过诸如 `server`、`node-0` 或 `node-1` 之类的主机名进行访问。

创建一个新的 `hosts` 文件，并添加一个注释头以标识即将添加的机器：

```bash
echo "" > hosts
echo "# Kubernetes The Hard Way" >> hosts
```

为 `machines.txt` 文件中的每台机器生成一条主机记录并追加到 `hosts` 文件中：

```bash
while read IP FQDN HOST SUBNET; do
    ENTRY="${IP} ${FQDN} ${HOST}"
    echo $ENTRY >> hosts
done < machines.txt
```

查看 `hosts` 文件中的主机条目：

```bash
cat hosts
```

```text

# Kubernetes The Hard Way
XXX.XXX.XXX.XXX server.kubernetes.local server
XXX.XXX.XXX.XXX node-0.kubernetes.local node-0
XXX.XXX.XXX.XXX node-1.kubernetes.local node-1
```

## 将 `/etc/hosts` 条目添加到本地机器

在本节中，你将把 `hosts` 文件中的主机解析条目追加到 `jumpbox` 机器本地的 `/etc/hosts` 文件中。

将 `hosts` 中的条目追加到 `/etc/hosts`：

```bash
cat hosts >> /etc/hosts
```

验证 `/etc/hosts` 文件已更新：

```bash
cat /etc/hosts
```

```text
127.0.0.1       localhost
127.0.1.1       jumpbox

# The following lines are desirable for IPv6 capable hosts
::1     localhost ip6-localhost ip6-loopback
ff02::1 ip6-allnodes
ff02::2 ip6-allrouters

# Kubernetes The Hard Way
XXX.XXX.XXX.XXX server.kubernetes.local server
XXX.XXX.XXX.XXX node-0.kubernetes.local node-0
XXX.XXX.XXX.XXX node-1.kubernetes.local node-1
```

此时，你应该能够使用主机名 SSH 连接到 `machines.txt` 文件中列出的每台机器。

```bash
for host in server node-0 node-1
   do ssh root@${host} hostname
done
```

```text
server
node-0
node-1
```

## 将 `/etc/hosts` 条目添加到远程机器

在本节中，你将把 `hosts` 中的主机条目追加到 `machines.txt` 文件中列出的每台机器的 `/etc/hosts` 文件中。

将 `hosts` 文件复制到每台机器，并将其内容追加到 `/etc/hosts`：

```bash
while read IP FQDN HOST SUBNET; do
  scp hosts root@${HOST}:~/
  ssh -n \
    root@${HOST} "cat hosts >> /etc/hosts"
done < machines.txt
```

至此，无论是从 `jumpbox` 机器，还是从 Kubernetes 集群中的任意三台机器连接其他节点时，都可以直接使用主机名。你不再需要使用 IP 地址，而是可以直接使用 `server`、`node-0` 或 `node-1` 等主机名来连接各台机器。

下一步：[准备 CA 并生成 TLS 证书](04-certificate-authority.md)
