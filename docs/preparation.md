# kreaArchlinux 安装前准备清单

本清单适用于机械革命无界 14X 的 Windows + Arch Linux 双系统。安装路线参考 Shorin 手动安装方案：UEFI/GPT、独立 Arch ESP（优先）、Btrfs、GRUB、ZRAM、NetworkManager。

## 设备目标

- CPU：AMD Ryzen 7 8845HS（8 核 16 线程）。
- GPU：AMD Radeon 780M（RDNA 3）。
- 内存：24 GB DDR5-5600。
- SSD：1 TB NVMe PCIe 4.0，已有 Windows 和个人文件。
- Wi-Fi：Realtek RTL8852BE Wi-Fi 6。
- Ethernet：Realtek RTL8125。
- Bluetooth：5.2。
- 目标系统：Arch Linux + Windows 双系统，KDE Plasma 后续安装。

## A. Windows 内准备

- [ ] 重要个人文件已备份到另一块物理设备或可靠云存储。
- [ ] 已运行 `manage-bde -status` 检查 BitLocker/设备加密。
- [ ] 已安全保存 BitLocker 恢复密钥，且没有上传到 GitHub。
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
- [ ] 按安装介质要求临时处理 Secure Boot。
- [ ] 未随意切换存储控制器模式。
- [ ] 安装时接入电源。

## D. Live 环境只读检查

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
- [ ] 识别出 Windows 原 EFI 分区，并记录设备路径、UUID 和容量。
- [ ] 确认 Windows EFI 文件 `EFI/Microsoft/Boot/bootmgfw.efi` 存在；仅检查，不修改。
- [ ] 识别出 Windows NTFS/MSR/Recovery 分区。
- [ ] 识别出 Windows 释放的未分配空间。
- [ ] 网络正常。

## E. Arch 分区规划

主方案是在未分配空间中新建两个分区：

- [ ] 约 512 MiB 的 Arch 独立 ESP，类型 EFI System，FAT32，挂载到 `/efi`。
- [ ] 剩余计划空间作为 Linux Root，类型 Linux filesystem，Btrfs。
- [ ] Btrfs 中创建 `@` 与 `@home` 子卷。
- [ ] 明确记录新建 ESP 和 Root 的真实设备路径。
- [ ] 共享 Windows ESP 仅作为空间不足时的备选；共享时绝不格式化，并跳过回退引导写入。

## F. 允许继续的条件

只有当你能明确区分新建 Arch ESP、Linux Root 和 Windows 原有分区，并且有独立备份与 BitLocker 恢复密钥时，才继续格式化新分区。

任何分区号、分区类型或未分配空间位置不确定时停止，不要猜测。
