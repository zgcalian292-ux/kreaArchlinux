# Portainer CE 部署指南（Arch Linux + Docker Compose）

> 本文记录当前 Portainer 实例的实际部署结构、维护命令和已知故障排查信息。  
> 适用主机：Arch Linux（机械革命无界 14X）  
> 访问域名：https://portainer.zgckrea.dpdns.org/  
> 文档状态：根据截至 2026-12-14 已确认的信息整理；未验证项目会单独标注。

## 1. 部署架构

~~~text
浏览器
  │ HTTPS
  ▼
portainer.zgckrea.dpdns.org
  │ Cloudflare Tunnel（正在使用；具体 ingress 配置尚未核实）
  ▼
Arch Linux 主机 :9000
  │ Docker 端口映射
  ▼
Portainer CE 容器 :9000
  │ /var/run/docker.sock
  ▼
Docker Engine
~~~

说明：

- Portainer 以 Docker 容器方式运行，由 Docker Compose 管理。
- 浏览器使用 HTTPS 域名访问；当前 Compose 发布的是容器 HTTP 端口 9000。
- Cloudflare Tunnel 的实际 Public Hostname、服务目标地址和协议，需要以本机 cloudflared 配置为准。不要仅凭本文推断 Tunnel 一定指向某个地址。
- 不要把 Docker 管理端口或 Portainer 管理界面直接暴露到不受信任的公网。

## 2. 当前部署参数

| 项目 | 已确认值 |
|---|---|
| 操作系统 | Arch Linux |
| 部署方式 | Docker Compose |
| 项目目录 | /srv/docker/portainer |
| Compose 文件 | /srv/docker/portainer/docker-compose.yml |
| Compose 项目名 | portainer |
| Service | portainer |
| 容器名 | portainer |
| 镜像 | portainer/portainer-ce:latest |
| 容器端口 | 9000/tcp |
| 主机端口映射 | 9000:9000 |
| 重启策略 | always |
| Docker Socket | /var/run/docker.sock:/var/run/docker.sock |
| Compose 逻辑卷 | portainer_data |
| 实际 Docker 卷名 | portainer_portainer_data |
| 实际卷数据目录 | /var/lib/docker/volumes/portainer_portainer_data/_data |
| Docker 网络 | portainer_default |

> Docker 卷名包含 Compose 项目前缀。若以后更改 Compose 项目名，实际卷名可能随之变化；操作前应使用 docker volume ls 和 docker inspect 核对，避免误操作数据卷。

## 3. 目录结构

~~~text
/srv/docker/portainer/
└── docker-compose.yml
~~~

## 4. Docker Compose 配置

当前已确认的配置如下：

~~~yaml
services:
  portainer:
    image: portainer/portainer-ce:latest
    container_name: portainer
    restart: always
    ports:
      - "9000:9000"
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
      - portainer_data:/data

volumes:
  portainer_data:
~~~

配置要点：

- /var/run/docker.sock 让 Portainer 管理宿主机 Docker Engine。拥有该 Socket 访问权限的容器具有很高的宿主机管理权限，应只部署可信镜像并保护管理入口。
- portainer_data:/data 持久化 Portainer 用户、环境和应用配置等数据。删除容器不等于删除该卷。
- restart: always 使容器在 Docker 服务恢复后自动尝试启动。
- latest 会跟随最新镜像标签。生产环境更建议在确认升级兼容性后使用明确版本标签，并在升级前备份数据。

## 5. 首次部署或重新创建

### 5.1 检查 Docker

~~~bash
sudo systemctl status docker
sudo docker version
sudo docker compose version
~~~

### 5.2 创建目录并写入 Compose 文件

~~~bash
sudo mkdir -p /srv/docker/portainer
sudo nano /srv/docker/portainer/docker-compose.yml
~~~

将第 4 节的 YAML 写入文件并保存。

### 5.3 校验并启动

~~~bash
cd /srv/docker/portainer
sudo docker compose config -q
sudo docker compose pull
sudo docker compose up -d
~~~

### 5.4 检查运行状态

~~~bash
sudo docker ps --filter name=portainer
sudo docker logs --tail 100 portainer
sudo docker inspect portainer
sudo docker volume ls
~~~

正常情况下应能看到名为 portainer 的运行中容器，以及对应的数据卷。

## 6. 日常维护命令

在项目目录中执行：

~~~bash
cd /srv/docker/portainer

# 查看容器状态
sudo docker compose ps

# 查看最近日志
sudo docker compose logs --tail 100 portainer

# 持续跟踪日志
sudo docker compose logs -f portainer

# 重启服务
sudo docker compose restart portainer

# 停止服务
sudo docker compose stop portainer

# 启动服务
sudo docker compose start portainer

# 拉取镜像并按 Compose 配置更新容器
sudo docker compose pull
sudo docker compose up -d
~~~

谨慎使用：

- docker compose down 会删除 Compose 创建的容器和网络，但默认不会删除命名卷。
- 不要随意执行 docker compose down -v、docker volume rm 或清理 Docker 卷的命令；这些操作可能删除 Portainer 持久化数据。
- 不要在没有备份的情况下删除 portainer_portainer_data。

## 7. 备份与恢复

### 7.1 备份 Portainer 数据卷

当前已确认实际卷名为 portainer_portainer_data。执行：

~~~bash
sudo tar -czf "$HOME/portainer-backup-$(date +%F-%H%M%S).tar.gz" \
  -C /var/lib/docker/volumes/portainer_portainer_data/_data .
~~~

查看备份文件：

~~~bash
ls -lh "$HOME"/portainer-backup-*.tar.gz
~~~

重要：备份文件包含 Portainer 的持久化管理数据，应妥善保管，不要上传到公开 GitHub 仓库。

### 7.2 恢复原则

恢复前先停止 Portainer，并再次备份当前卷。确认卷名和备份内容后，才将备份数据恢复到对应卷目录。不要把恢复命令直接用于未经核对的卷路径。

## 8. 忘记管理员密码时的重置记录

本实例曾使用 Portainer 官方密码重置辅助镜像完成管理员密码重置，工具输出确认：

~~~text
Password successfully updated for user: admin
~~~

已执行的操作流程：

1. 备份 portainer_portainer_data 数据卷。
2. 拉取 portainer/helper-reset-password。
3. 停止 portainer 容器。
4. 将数据卷挂载到辅助容器并运行重置工具。
5. 重新启动 Portainer 容器。
6. 使用新凭据登录，并立即设置新的强密码。

参考命令（执行前再次确认卷名和备份状态）：

~~~bash
sudo docker pull portainer/helper-reset-password
sudo docker stop portainer

sudo docker run --rm \
  -v portainer_portainer_data:/data \
  portainer/helper-reset-password

sudo docker start portainer
~~~

安全提醒：

- 重置工具会在终端输出临时/重置后的凭据。不要将该输出粘贴到公开仓库、Issue、截图或日志中。
- 如果凭据曾出现在聊天记录或其他不受控位置，应将其视为已暴露：成功登录后立即更换为全新强密码。
- 不要把密码、Cookie、API Token、Cloudflare Tunnel Token 或其他密钥写进 Compose 文件的公开版本或 Git 仓库。

## 9. Cloudflare Tunnel 与 HTTPS 访问

当前已知外部访问域名：

https://portainer.zgckrea.dpdns.org/

当前 Portainer Compose 发布的是主机端口 9000，容器端口也是 9000。Portainer 官方文档将 9000 作为传统 HTTP Web 端口；官方当前推荐的 HTTPS Web UI 默认端口为 9443。此实例是否应继续由 Cloudflare Tunnel 回源到 HTTP 9000，取决于实际 Tunnel 所在位置和配置。

需要在本机核对的内容：

- Cloudflare Tunnel 的 Public Hostname 是否为 portainer.zgckrea.dpdns.org。
- Tunnel 的 Service URL 是否指向正确主机和端口。
- 回源协议是否与 Portainer 实际监听协议一致。
- 是否存在额外的反向代理层，以及它传递的 Host、Origin、Referer 和 X-Forwarded-Proto 请求头。

不要公开粘贴 Tunnel Token、凭据 JSON 或其他秘密配置。分享配置用于排障时，应先遮挡密钥字段。

## 10. 已知登录问题：Origin invalid

此前登录时，Portainer 日志出现过以下信息：

~~~text
Failed to validate Origin or Referer
error="origin invalid"
origin=https://portainer.zgckrea.dpdns.org
x_forwarded_proto=http
trusted_origins=[]
~~~

这说明请求的 Origin/Referer 校验未通过。日志还显示 Portainer 收到的转发协议值为 http，并且当时 trusted_origins 为空。这是反向代理链路相关问题的线索，但不能仅凭这一段日志断定只有一个原因。

建议按顺序核查：

1. 确认 Cloudflare Tunnel 和可能存在的反向代理实际回源地址、协议及请求头。
2. 检查当前 Portainer 版本支持的 CLI 参数和环境变量。
3. Portainer CLI 文档提供了 --trusted-origins 配置项；此前也查到 Portainer 代码中存在 TRUSTED_ORIGINS 环境变量映射。可在确认当前版本支持后，将准确的域名加入可信来源配置。
4. 修改 Compose 后先执行 sudo docker compose config -q，再重建 Portainer 容器。
5. 使用 docker inspect 确认配置已进入容器，并查看最新日志、重新测试 HTTPS 登录。

检查命令：

~~~bash
sudo docker inspect portainer --format '{{range .Config.Env}}{{println .}}{{end}}'
sudo docker logs --tail 100 portainer
~~~

此前讨论过的候选环境变量写法如下，但当前尚无证据证明已经应用或验证修复成功：

~~~yaml
environment:
  - TRUSTED_ORIGINS=portainer.zgckrea.dpdns.org
~~~

不要把“添加环境变量”当作已完成修复。应以当前安装版本的官方 CLI/配置文档、容器实际环境变量和最新日志为准。

## 11. 当前状态清单

| 项目 | 状态 |
|---|---|
| Arch Linux 本机 Docker 部署 | 已确认 |
| Docker Compose 项目和目录 | 已确认 |
| Portainer 容器及 9000 端口映射 | 已确认 |
| Docker Socket 与数据卷挂载 | 已确认 |
| 数据卷备份 | 已执行过一次 |
| 官方密码重置辅助工具 | 曾成功执行 |
| Cloudflare Tunnel 具体回源配置 | 尚未核实 |
| Origin invalid 问题 | 已发现日志线索，修复未验证 |
| HTTPS 域名登录最终状态 | 尚待验证 |
| 新管理员密码是否已更换 | 尚待用户确认 |

## 12. 官方参考资料

- [Portainer CE - Install Portainer CE with Docker on Linux](https://docs.portainer.io/start/install-ce/server/docker/linux)
- [Portainer CLI configuration options](https://docs.portainer.io/advanced/cli)
- [Portainer - Deploying behind an nginx reverse proxy](https://docs.portainer.io/advanced/reverse-proxy/nginx)

---

## 维护原则

1. 先备份数据卷，再升级或调整持久化配置。
2. 修改 Compose 后先运行 docker compose config -q 校验。
3. 保留 portainer_data 命名卷，不要把容器生命周期和数据生命周期混为一谈。
4. 管理入口只允许可信用户访问；保护 Docker Socket 和管理员凭据。
5. 对尚未验证的 Tunnel、代理头和 Origin 修复，不要在文档或运维记录中标记为已完成。
