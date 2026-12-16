# kreaArchlinux 安装与启动故障排查

本文件适用于机械革命无界 14X 的 Windows + Arch Linux 双系统。

## 1. 安装 U 盘进入后不是 UEFI 模式

~~~bash
test -d /sys/firmware/efi/efivars && echo UEFI || echo Legacy
cat /sys/firmware/efi/fw_platform_size
~~~

如果没有 efivars 或文件不存在，重启并从启动菜单选择带 UEFI 前缀的 USB 项。

## 2. 看不到目标 NVMe SSD

~~~bash
lsblk
fdisk -l
dmesg | grep -Ei 'nvme|pcie|storage'
~~~

先确认 BIOS 是否识别 SSD、固件存储模式是否与 Windows 原设置一致。不要为了让 Linux 识别磁盘而盲目切换 RAID/AHCI 模式，否则 Windows 可能无法启动。

## 3. 找不到 Wi-Fi

~~~bash
lspci -nnk
rfkill list
dmesg | grep -Ei 'rtw89|8852|firmware'
~~~

RTL8852BE 使用 rtw89 系列驱动。优先检查内核驱动和固件，不要叠加多个第三方 DKMS 驱动。

## 4. GRUB 安装失败

~~~bash
findmnt /efi
lsblk -f
df -h /efi
ls /efi/EFI
~~~

确认 ESP 已挂载在 `/efi`、文件系统为 FAT32/vfat、有剩余空间，并且没有误挂载 Windows NTFS 分区。

## 5. GRUB 没有 Windows 菜单项

~~~bash
grep GRUB_DISABLE_OS_PROBER /etc/default/grub
findmnt /efi
lsblk -f
~~~

共享 ESP 布局下，检查 `/efi/EFI/Microsoft/Boot/bootmgfw.efi`。独立 ESP 布局下，Windows 启动文件位于 Windows 原 ESP；按主安装文档第 12.4 节将其临时只读挂载到 `/mnt/windows-esp` 后，再执行 `os-prober` 和 `grub-mkconfig`。若仍未出现 Windows 项，可按主安装文档配置手动 UEFI 链式启动项。先通过 UEFI 启动菜单确认 Windows Boot Manager 仍可独立启动；不要删除或格式化 Microsoft EFI 文件。

## 6. 开机直接进入 Windows

进入固件启动菜单，选择 KREAARCH/GRUB。如果没有启动项，从 Arch U 盘进入 Live 环境，检查 ESP 中是否有 `EFI/KREAARCH` 目录及其 EFI 文件。不要重建分区表或格式化 ESP。

## 7. KDE 登录失败

按 Ctrl+Alt+F3 切换到 TTY，登录后执行：

~~~bash
systemctl status plasmalogin
journalctl -b -u plasmalogin
journalctl -b -p err
lspci -nnk | grep -A4 -Ei 'VGA|Display'
~~~

检查登录管理器、Mesa 和内核日志。不要同时启用 SDDM 与 Plasma Login Manager。

## 8. Radeon 780M 使用软件渲染

~~~bash
glxinfo -B
lspci -nnk | grep -A4 -Ei 'VGA|Display'
journalctl -b -k | grep -Ei 'amdgpu|drm'
~~~

检查 amdgpu 内核驱动是否绑定，Mesa/RADV 包是否安装，完整升级后重启。不要安装 NVIDIA 驱动。

## 9. 提交问题时需要的脱敏信息

~~~bash
uname -a
lscpu
lspci -nnk
lsblk -o NAME,SIZE,TYPE,FSTYPE,MODEL,MOUNTPOINTS
systemctl --failed
journalctl -b -p warning
~~~

公开前删除序列号、完整 UUID、用户名私密路径、公网 IP、Wi-Fi SSID、密钥和任何认证信息。
