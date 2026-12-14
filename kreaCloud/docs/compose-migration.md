# Docker Compose 整理与迁移原则

## 原则：先审计，后整理，不重建现有服务

三个网站和邮件服务当前均被用户报告为运行中。迁移时必须保留现有容器数据、数据库、上传文件、监控历史、Portainer 数据、邮件队列和邮箱文件。

## 只读盘点命令

~~~bash
sudo docker ps -a --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
sudo docker compose ls
sudo docker network ls
~~~

查看挂载时不要输出容器环境变量：

~~~bash
for c in $(sudo docker ps -aq); do
  sudo docker inspect --format '{{.Name}} | {{.Config.Image}} | {{range .Mounts}}{{.Source}} -> {{.Destination}} ; {{end}}' "$c"
done
~~~

## 迁移步骤

1. 识别每个容器所属的 Compose 项目和源配置文件。
2. 确认所有 bind mount、named volume、数据库目录和网络。
3. 对云盘、数据库、监控和邮件数据分别做一致性备份。
4. 在不影响生产服务的目录中整理 Compose 文件。
5. 校验镜像、环境变量名称、端口和卷映射；秘密值仅存放在权限受限的本机环境文件或秘密管理系统中。
6. 在维护窗口内逐个项目迁移，不要同时停止所有服务。
7. 启动后核对健康检查、日志、文件读写、邮件收发和监控历史。
8. 保留回滚路径，确认新项目稳定后再清理旧定义。

## 网络建议

反向代理只负责 Web 服务入口。数据库和缓存通常不应发布宿主机端口。邮件服务使用独立的端口和网络策略；不能将 SMTP/IMAP 端口误配置为 HTTP 反向代理。

## 当前不提供生产 Compose

应用产品、镜像版本、容器端口、数据卷和现有代理尚未核验。此时生成一套假定 Nextcloud/Uptime Kuma/Caddy 的 Compose 可能与现状冲突，因此待盘点完成后再发布真实配置。
