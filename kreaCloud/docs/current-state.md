# 当前部署状态

## 用户已确认

| 项目 | 状态 |
|---|---|
| 服务器位置 | 机械革命无界 14X 本机 |
| 三个网站 | 用户确认均已运行 |
| 邮件 | 用户确认是自建邮件服务器 |
| 网络类型 | 尚不确定 |
| 目标宿主系统 | Arch Linux 部署方案 |
| 容器运行时 | 尚待核验 |
| 反向代理 | 尚待核验 |
| DNS 服务商/记录 | 尚待核验 |

## 站点入口

- Cloud：cloud.zgckrea.dpdns.org
- Status：status.zgckrea.dpdns.org
- Portainer：portainer.zgckrea.dpdns.org

站点名称不等于应用产品名称。请从容器镜像、标签、运行进程或现有 Compose 文件核实应用身份。

## 需要采集的内容

1. docker ps -a：容器名称、镜像、状态、端口。
2. docker compose ls：Compose 项目。
3. docker network ls：网络。
4. 容器挂载信息：宿主机路径与容器路径。
5. 当前反向代理类型和配置文件位置。
6. 邮件服务器软件、服务端口、数据目录和备份方式。
7. 主机系统版本、Docker 版本、网络出口类型。

不要通过公开仓库提交环境变量或凭据。
