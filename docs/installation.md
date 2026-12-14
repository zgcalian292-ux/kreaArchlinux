# Arch Linux 安装流程与检查点

本文面向 Windows + Arch Linux 双系统。分区前先阅读双系统分区规划。

## 1. 安装前准备

- 备份个人文件到另一块设备或可信存储。
- 确认 Windows 恢复密钥可用。
- 记录 BIOS/UEFI 当前设置。
- 制作官方 Arch Linux 安装介质，并校验下载文件。
- 连接稳定电源和网络。
- 确认安装介质以 UEFI 模式启动。

## 2. 安装介质检查

~~~bash
timedatectl status
ip link
ping -c 3 archlinux.org
lsblk -f
~~~

如果网络或磁盘识别异常，先排查，不要继续分区。

## 3. 分区与挂载

只在 Windows 压缩后产生的未分配空间中创建 Arch 分区。保留 Windows NTFS、恢复分区和 EFI 分区。文件系统创建命令会清除目标分区原有数据，执行前必须逐项核对设备名和分区类型。

完成分区后，按实际文件系统和挂载方案挂载根分区；如复用 ESP，将其挂载到目标系统的 EFI 目录，不要格式化 ESP。

## 4. 基础系统安装（示例）

以下命令假设已正确挂载根文件系统到 /mnt，并且目标分区已由操作者核验：

~~~bash
pacstrap -K /mnt base linux linux-firmware amd-ucode networkmanager sudo vim nano git
genfstab -U /mnt >> /mnt/etc/fstab
arch-chroot /mnt
~~~

## 5. 系统基础配置

在 chroot 环境中按实际地区设置时区、locale、主机名、用户和引导程序。不要直接照抄示例主机名或用户名；安装前确认引导方案与现有 Windows UEFI 启动方式兼容。

启用 NetworkManager：

~~~bash
systemctl enable NetworkManager
~~~

## 6. 首次启动验证

~~~bash
uname -r
lscpu
lspci -nnk
ip -brief address
lsblk -f
systemctl --failed
~~~

## 7. 验收清单

- Windows Boot Manager 仍可启动。
- Arch Linux 可独立启动。
- Windows 用户文件完整。
- 网络、音频、蓝牙、触控板、休眠/唤醒经过测试。
- 更新前已建立可恢复的备份或快照。
