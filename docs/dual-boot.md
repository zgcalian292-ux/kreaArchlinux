# Windows + Arch Linux 双系统分区规划（kreaArchlinux）

## 设备和约束

- 设备：机械革命无界 14X。
- SSD：1 TB NVMe PCIe 4.0。
- SSD 当前已有 Windows 和个人文件。
- 目标：保留 Windows、个人文件和 Windows 恢复环境，安装 Arch Linux。
- 目标引导：UEFI + GRUB。
- 目标文件系统：新建 Linux 分区使用 Btrfs，创建 `@` 和 `@home` 子卷。

本文件不假设用户磁盘的实际分区号、EFI 分区大小或空闲容量。

## 1. 推荐方案

**主方案：复用 Windows EFI 分区，但不格式化；Arch 只在 Windows 压缩产生的未分配空间内创建 Linux 分区。**

| 分区 | 文件系统/用途 | 操作 |
|---|---|---|
| Windows ESP | FAT32，保存 Windows Boot Manager | 保留原状，挂载到 Arch 的 `/efi`，不格式化 |
| MSR | Windows 内部用途 | 不动 |
| Windows 系统卷 | NTFS | 由 Windows 磁盘管理压缩，不在 Arch 中缩小 |
| 个人数据卷 | NTFS/其他 | 不动 |
| Recovery | Windows 恢复 | 不动 |
| 新 Linux 分区 | Btrfs | 在未分配空间创建并格式化 |

建议预留 200–300 GiB 给 Arch（以实际空闲容量为准）。容量不够时宁可减小 Linux 预留，也不要删除个人文件。

## 2. Windows 中释放空间

1. 先把重要文件备份到其他物理设备。
2. 执行 `manage-bde -status`，确认 BitLocker 状态并保存恢复密钥。
3. 关闭 Windows 快速启动。
4. 打开“磁盘管理”，压缩有足够可用空间的 Windows 分区。
5. 保留压缩后出现的“未分配”空间，不要新建 NTFS 卷。

## 3. 安装介质确认磁盘

从 Arch ISO 以 UEFI 模式启动后：

~~~bash
cat /sys/firmware/efi/fw_platform_size
lsblk -e7 -o NAME,SIZE,TYPE,FSTYPE,FSVER,LABEL,PARTLABEL,UUID,MODEL,MOUNTPOINTS
sudo fdisk -l
~~~

必须确认 1 TB NVMe 的设备路径、Windows ESP、Windows NTFS 和 Recovery 分区。

## 4. EFI 分区策略

### 4.1 复用 Windows ESP（主方案）

挂载前可只读检查：

~~~bash
mkdir -p /mnt/esp-check
mount -o ro /dev/<实际ESP分区> /mnt/esp-check
df -h /mnt/esp-check
find /mnt/esp-check/EFI -maxdepth 2 -type f
umount /mnt/esp-check
~~~

确认有足够空间（建议至少 50 MiB 可用）且存在 `EFI/Microsoft`。安装时将其挂载到 `/mnt/efi`，绝不运行 mkfs。

### 4.2 ESP 空间不足时

停止主方案，不删除 Microsoft 文件，也不要格式化现有 ESP。可考虑在 Windows 释放的未分配空间中额外创建一个约 1 GiB 的独立 EFI System Partition，再把它挂载到 `/efi`。这需要在分区工具中准确设置 EFI System 类型，并只格式化新建的 EFI 分区。若不能明确识别分区，先不要继续。

## 5. Linux 根分区

在确认 GPT 分区表和未分配空间后，只在 Free space 中创建一个 Linux filesystem 分区。示例操作：

~~~bash
cfdisk /dev/<实际NVMe整盘设备>
~~~

- 不要对现有分区执行 Delete。
- 不要创建新 GPT。
- 只在 Free space 创建新分区。
- 写入后使用 `lsblk -f` 重新确认新分区路径。

格式化仅针对新 Linux 分区：

~~~bash
mkfs.btrfs -L KREA_ROOT /dev/<新建Linux分区>
~~~

然后创建子卷：

~~~bash
mount /dev/<新建Linux分区> /mnt
btrfs subvolume create /mnt/@
btrfs subvolume create /mnt/@home
umount /mnt
~~~

## 6. 挂载布局

~~~bash
mount -o noatime,compress=zstd:3,subvol=@ /dev/<新建Linux分区> /mnt
mkdir -p /mnt/home /mnt/efi
mount -o noatime,compress=zstd:3,subvol=@home /dev/<新建Linux分区> /mnt/home
mount /dev/<Windows现有ESP或新建ESP> /mnt/efi
findmnt /mnt /mnt/home /mnt/efi
~~~

`/mnt/efi` 应显示 vfat/FAT32 EFI 分区；不要格式化它。

## 7. 安装后的 fstab 验证

在 Live 环境执行：

~~~bash
genfstab -U /mnt > /mnt/etc/fstab
cat /mnt/etc/fstab
~~~

必须看到根、home、EFI 三类挂载项。进入系统后还可以：

~~~bash
findmnt /
findmnt /home
findmnt /efi
~~~

## 8. GRUB 与 Windows

在 chroot 中安装 GRUB：

~~~bash
grub-install --target=x86_64-efi --efi-directory=/efi --bootloader-id=KREAARCH
~~~

启用 Windows 检测：

~~~bash
nano /etc/default/grub
~~~

确保有：

~~~text
GRUB_DISABLE_OS_PROBER=false
~~~

然后：

~~~bash
os-prober
grub-mkconfig -o /boot/grub/grub.cfg
~~~

若 GRUB 没有列出 Windows，先检查 `/efi/EFI/Microsoft/Boot/bootmgfw.efi` 和 `os-prober` 输出。Windows Boot Manager 也可通过 UEFI 启动菜单单独启动。

## 9. 重要停止条件

- 不知道哪个是 ESP：停止。
- 不确定哪个分区是新建 Linux 分区：停止。
- Windows 文件未备份：停止。
- BitLocker 恢复密钥不可用：停止。
- EFI 空间不足：停止并规划独立 ESP。
- 发现磁盘分区表不是预期 GPT：不要尝试转换或重建。

分区号以现场 `lsblk` 输出为准，网上示例的 `nvme0n1p1` 不一定是你的 EFI 分区。
