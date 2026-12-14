# kreaCloud

**运行在机械革命无界 14X 本机上的个人云服务与自托管服务记录。**

本目录作为 kreaArchlinux 的服务器部署子项目，记录 Arch Linux 主机、Docker Compose、域名入口、云服务、状态监控、Portainer、自建邮件服务、数据持久化和备份策略。

## 已知部署信息

- 服务器位置：机械革命无界 14X 本机。
- 目标宿主系统：Arch Linux（当前运行环境和版本仍需现场核验）。
- CPU：AMD Ryzen 7 8845HS。
- 内存：24 GB DDR5-5600。
- SSD：1 TB NVMe PCIe 4.0。
- 有线网卡：Realtek RTL8125 2.5GbE。
- 用户确认以下站点目前均可访问：
  - https://cloud.zgckrea.dpdns.org/
  - https://status.zgckrea.dpdns.org/dashboard/1
  - https://portainer.zgckrea.dpdns.org/
- 用户确认另有自建邮件服务器，使用域名邮箱。

## 重要：服务身份尚未全部核实

以上 URL 只能确认访问入口，不能仅凭路径断定 Cloud 是 Nextcloud、Status 是 Uptime Kuma，或确认反向代理产品。现有容器镜像、Compose 文件、数据卷、端口、邮件软件和网络拓扑尚未采集。

因此本项目暂不提供可直接覆盖现有服务的生产 Compose 文件。先执行只读盘点，再按实际容器和挂载目录整理 Compose，避免丢失云盘文件、监控历史、Portainer 配置或邮件数据。

## 文档

- [当前状态与已知/未知信息](docs/current-state.md)
- [网络与 DNS 诊断](docs/network-audit.md)
- [Compose 整理与迁移原则](docs/compose-migration.md)
- [安全与备份策略](docs/security-backup.md)

## 本机只读盘点

在服务器本机执行：

~~~bash
sudo bash scripts/inventory.sh
~~~

脚本仅输出系统摘要、容器名称/镜像/状态/端口、Compose 项目和 Docker 网络；不会输出容器环境变量或密码。运行结果请先脱敏，再用于 Issue 或讨论。

## 不要提交到 Git

- .env、密码、API token、Cookie、私钥。
- DKIM 私钥、TLS 私钥、邮件账号凭据。
- 数据库转储、邮件队列、邮箱文件和用户上传文件。
- 未脱敏的公网 IP、内网拓扑和日志。

## 当前阶段

本目录是文档与审计基线，不是已经验证完成的服务迁移包。只有在确认现有容器、卷、端口和网络后，才会生成与当前环境匹配的 Compose 文件。
