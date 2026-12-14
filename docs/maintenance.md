# 系统维护与故障排查

## 日常更新

Arch Linux 是滚动更新发行版。执行完整系统升级，不要进行部分升级：

~~~bash
sudo pacman -Syu
~~~

更新前检查磁盘空间、重要服务状态，并阅读需要手动处理的包管理提示。

## 常用检查

~~~bash
systemctl --failed
journalctl -b -p warning
df -h
free -h
lsblk -f
ip -brief address
~~~

## 硬件信息

~~~bash
lspci -nnk
lsusb
lscpu
~~~

## 网络诊断

~~~bash
ip route
nmcli device status
rfkill list
~~~

若 Wi-Fi 异常，先核验 RTL8852BE 对应的内核驱动、固件和日志，不要同时安装多个来源不明的驱动包。

## 备份原则

- 至少保留一份与本机物理隔离的个人文件备份。
- 对系统配置和关键服务配置做版本化备份。
- Btrfs 快照不是独立备份，不能替代外部备份。
- 重要升级前确认恢复介质可用。

## 问题报告

提交 Issue 时附上复现步骤、内核版本和经过脱敏的日志。请勿公开序列号、完整磁盘 UUID、公网 IP、访问令牌或私人文件路径。
