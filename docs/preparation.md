# kreaArchlinux 安装前准备清单

本清单适用于机械革命无界 14X 的 Windows + Arch Linux 双系统部署。安装前逐项确认，不要跳过备份和磁盘识别。

## 设备目标

- CPU：AMD Ryzen 7 8845HS（8 核 16 线程）。
- GPU：AMD Radeon 780M（RDNA 3，12 CU）。
- 内存：24 GB（12 GB × 2）DDR5-5600。
- SSD：1 TB NVMe PCIe 4.0，已有 Windows 和个人文件。
- Wi-Fi：Realtek RTL8852BE Wi-Fi 6。
- Ethernet：Realtek RTL8125。
- Bluetooth：5.2。
- 目标系统：Arch Linux + KDE Plasma。

## A. Windows 内准备

- [ ] 重要个人文件已备份到另一块物理设备或可靠云存储。
- [ ] 已运行 `manage-bde -status` 检查 BitLocker/设备加密。
- [ ] 已保存 BitLocker 恢复密钥，且没有上传到 GitHub。
- [ ] 已关闭 Windows 快速启动。
- [ ] 已在磁盘管理压缩目标卷。
- [ ] 已确认出现未分配空间，而不是新建 NTFS 卷。
- [ ] 已记录 Windows 当前可正常启动。

## B. 安装 U 盘

- [ ] 从 Arch 官方下载页获取 ISO。
- [ ] 核对 ISO SHA-256 或官方签名。
- [ ] 使用 Rufus/Ventoy 制作启动盘。
- [ ] 确认写入目标是 U 盘，U 盘资料已备份。

## C. BIOS/UEFI

- [ ] UEFI 启动模式。
- [ ] Secure Boot 为安装介质临时关闭状态。
- [ ] 未随意切换存储控制器模式。
- [ ] 安装时接入电源。

## D. Live 环境检查

运行：

~~~bash
cat /sys/firmware/efi/fw_platform_size
lsblk -e7 -o NAME,SIZE,TYPE,FSTYPE,PARTLABEL,UUID,MODEL,MOUNTPOINTS
fdisk -l
ip -brief address
ping -c 3 archlinux.org
~~~

- [ ] UEFI 输出为 64。
- [ ] 识别出 1 TB NVMe 目标盘。
- [ ] 识别出 Windows EFI 分区。
- [ ] 识别出 Windows NTFS/Recovery 分区。
- [ ] 识别出 Windows 释放的未分配空间。
- [ ] 网络正常。
- [ ] 已明确记下 ROOT_PART 和 ESP_PART 的真实路径。

## E. 允许继续的条件

只有当你能明确区分“新建 Linux 分区”和“Windows EFI/NTFS/Recovery 分区”，并且有可用备份和 BitLocker 恢复密钥时，才继续执行格式化命令。

任何分区号不确定时停止，不要猜测。
