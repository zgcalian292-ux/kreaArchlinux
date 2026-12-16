# Windows + Arch Linux 双系统分区规划（kreaArchlinux）

## 设备和约束

- 设备：机械革命无界 14X。
- SSD：1 TB NVMe PCIe 4.0。
- SSD 当前已有 Windows 和个人文件。
- 目标：保留 Windows、个人文件和 Windows 恢复环境，安装 Arch Linux。
- 目标引导：UEFI + GRUB。
- 目标文件系统：Btrfs，创建 `@` 和 `@home` 子卷。
- 主安装路线参考 Shorin：优先创建独立 512 MiB Arch ESP，挂载到 `/efi`。

## 1. 推荐布局

只使用 Windows 磁盘管理压缩后产生的未分配空间。不要重建整盘 GPT，也不要删除现有分区。

| 分区 | 用途 | 操作 |
|---|---|---|
| Windows ESP | Windows Boot Manager | 保留原样，不格式化 |
| MSR | Windows 内部用途 | 不动 |
| Windows NTFS 系统卷 | Windows | 仅由 Windows 磁盘管理压缩 |
| 个人数据卷 | 个人文件 | 不动 |
| Recovery | Windows 恢复 | 不动 |
| 新 Arch ESP | Arch GRUB EFI 文件 | 约 512 MiB，FAT32，挂载到 `/efi` |
| 新 Arch Root | Arch 系统和 Home | 剩余计划空间，Btrfs |

200–300 GiB 可作为 Linux 空间规划参考，但要根据实际磁盘空闲容量和个人数据决定。容量不足时停止，不要删除文件来凑容量。

## 2. Windows 中释放空间

1. 将重要文件备份到另一块物理设备或可靠云存储。
2. 运行 `manage-bde -status`，检查 BitLocker/设备加密并安全保存恢复密钥。
3. 关闭 Windows 快速启动。
4. 打开“磁盘管理”，压缩有足够空间的卷。
5. 保留“未分配”空间，不要新建 NTFS 卷。

## 3. Live 环境只读识别

```bash
cat /sys/firmware/efi/fw_platform_size
lsblk -e7 -o NAME,SIZE,TYPE,FSTYPE,PARTLABEL,UUID,MODEL,MOUNTPOINTS
fdisk -l
```

确认目标 NVMe、Windows ESP、MSR、NTFS、Recovery 和 Windows 释放出的未分配空间。分区号不可照抄教程示例。

## 4. 创建独立 Arch ESP 与 Root

```bash
cfdisk /dev/<实际NVMe整盘设备>
```

只在 Free space 中创建：

- 约 512 MiB，类型 EFI System。
- 其余计划空间，类型 Linux filesystem。

本仓库主方案将 Arch ESP 挂载到 `/efi`，`/boot` 留在 Btrfs 根子卷中；不要把它改挂载到 `/boot`。

确认 Windows 原有分区没有被删除或改动后再 Write。重新用 `lsblk -f` 和 `fdisk -l` 记录新分区设备名。

格式化仅针对新建分区：

```bash
mkfs.fat -F 32 -n KREA_EFI /dev/<新建Arch-ESP>
mkfs.btrfs -L KREA_ROOT /dev/<新建Arch-Root>
```

**不要对 Windows ESP、NTFS、MSR 或 Recovery 分区运行 mkfs。**

## 5. Btrfs 子卷与挂载

```bash
mount /dev/<新建Arch-Root> /mnt
btrfs subvolume create /mnt/@
btrfs subvolume create /mnt/@home
btrfs subvolume list /mnt
umount /mnt

mount -t btrfs -o subvol=/@,compress=zstd /dev/<新建Arch-Root> /mnt
mount --mkdir -t btrfs -o subvol=/@home,compress=zstd /dev/<新建Arch-Root> /mnt/home
mount --mkdir /dev/<新建Arch-ESP> /mnt/efi

findmnt /mnt
findmnt /mnt/home
findmnt /mnt/efi
```

确认挂载来源正确后再执行 pacstrap。

## 6. 共享 Windows ESP 的备选方案

Shorin 参考项目允许共享 Windows ESP，但不推荐。仅当未分配空间不足以创建独立 ESP、且 Windows ESP 有足够可用空间时才考虑。

共享时：

- 将 Windows 原 ESP 挂载到 `/mnt/efi`。
- **绝不格式化 Windows ESP。**
- 检查 `EFI/Microsoft` 和 `EFI/BOOT/BOOTX64.EFI`。
- 安装 GRUB 时使用独立的 bootloader ID。
- 不执行 `grub-install --removable`，避免覆盖共享 ESP 的通用回退文件。

不确定 ESP 内容或剩余空间时停止，不要删除 Windows EFI 文件。

## 7. GRUB 与 Windows

在 chroot 中确认 `/efi` 挂载正确后：

```bash
grub-install --target=x86_64-efi --efi-directory=/efi --bootloader-id=KREAARCH
```

启用 Windows 检测：

```bash
nano /etc/default/grub
```

确保：

```text
GRUB_DISABLE_OS_PROBER=false
```

**独立 ESP 方案必须额外让 os-prober 能访问 Windows 原 ESP。** 在 chroot 中按实际设备名只读挂载：

```bash
mkdir -p /mnt/windows-esp
mount -o ro /dev/<Windows原ESP分区> /mnt/windows-esp
find /mnt/windows-esp/EFI -maxdepth 4 -iname 'bootmgfw.efi'
os-prober
grub-mkconfig -o /boot/grub/grub.cfg
umount /mnt/windows-esp
```

如果使用共享 Windows ESP，它已经挂载在 `/efi`，不要重复挂载同一分区，改为检查 `find /efi/EFI -maxdepth 4 -iname 'bootmgfw.efi'` 后执行 `os-prober` 和 `grub-mkconfig`。如果仍未检测到，按主安装文档第 12.4 节配置 `/etc/grub.d/40_custom` 的 Windows UEFI 链式启动项，并重新运行 `grub-mkconfig`。不要把临时挂载写入 fstab。无论 GRUB 菜单是否出现 Windows，固件启动菜单中的 Windows Boot Manager 都应保留并单独测试。

## 8. 24 GB 内存与 Swap

按 Shorin 方案，24 GB 内存且不需要休眠到磁盘时，可跳过 `@swap` 子卷和硬盘 Swap，使用 ZRAM。若需要休眠，必须单独规划 Btrfs 兼容的 Swapfile、resume 参数和恢复测试，不要直接照搬通用 Swapfile 命令。

## 9. 停止条件

- 目标磁盘或分区无法明确识别。
- Windows 个人文件没有独立备份。
- BitLocker 恢复密钥不可用。
- 未分配空间容量不足或位置不明确。
- 不确定 ESP 是新建的还是 Windows 原有的。
- cfdisk 中发现 Windows 分区会被删除或改变。

遇到以上任一情况，不要格式化或写入分区表。
