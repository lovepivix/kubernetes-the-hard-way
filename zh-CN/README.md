# Kubernetes The Hard Way

本教程将带你以“艰难的方式”手动搭建 Kubernetes 集群。本指南并非面向寻找全自动工具来快速启动 Kubernetes 集群的读者。Kubernetes The Hard Way 专为学习而优化，这意味着我们会选择更漫长的手动路径，以确保你理解引导 Kubernetes 集群所需的每一项任务。

> 本教程的搭建结果不应被视为生产就绪（production ready），社区支持也可能有限，但这不应阻止你学习！

## 版权声明

<a rel="license" href="http://creativecommons.org/licenses/by-nc-sa/4.0/"><img alt="知识共享许可协议" style="border-width:0" src="https://i.creativecommons.org/l/by-nc-sa/4.0/88x31.png" /></a><br />本作品采用 <a rel="license" href="http://creativecommons.org/licenses/by-nc-sa/4.0/">知识共享署名-非商业性使用-相同方式共享 4.0 国际许可协议</a> 进行许可。


## 目标读者

本教程的目标读者是希望深入理解 Kubernetes 基础知识以及各核心组件如何协同工作的人。

## 集群详情

Kubernetes The Hard Way 将指导你搭建一个基础的 Kubernetes 集群：所有控制平面组件运行在单个节点上，并配备两个工作节点，这足以帮助你学习核心概念。

组件版本：

* [kubernetes](https://github.com/kubernetes/kubernetes) v1.32.x
* [containerd](https://github.com/containerd/containerd) v2.1.x
* [cni](https://github.com/containernetworking/cni) v1.6.x
* [etcd](https://github.com/etcd-io/etcd) v3.6.x

## 实验目录

本教程需要四（4）台位于同一网络中的 ARM64 或 AMD64 架构的虚拟机或物理机。

* [前置条件](docs/01-prerequisites.md)
* [配置跳板机（Jumpbox）](docs/02-jumpbox.md)
* [准备计算资源](docs/03-compute-resources.md)
* [准备 CA 并生成 TLS 证书](docs/04-certificate-authority.md)
* [生成用于身份认证的 Kubernetes 配置文件](docs/05-kubernetes-configuration-files.md)
* [生成数据加密配置和密钥](docs/06-data-encryption-keys.md)
* [搭建 etcd 集群](docs/07-bootstrapping-etcd.md)
* [搭建 Kubernetes 控制平面](docs/08-bootstrapping-kubernetes-controllers.md)
* [搭建 Kubernetes 工作节点](docs/09-bootstrapping-kubernetes-workers.md)
* [配置 kubectl 以进行远程访问](docs/10-configuring-kubectl.md)
* [配置 Pod 网络路由](docs/11-pod-network-routes.md)
* [冒烟测试](docs/12-smoke-test.md)
* [清理环境](docs/13-cleanup.md)
