# Windows + Arch Linux 双系统分区规划

## 当前约束

- 1 TB NVMe SSD 已有 Windows 和个人文件。
- 目标是在同一块 SSD 上保留 Windows，并为 Arch Linux 腾出空间。
- 不允许为了安装 Arch 而删除或格式化 Windows、个人文件分区。
- 实际分区表、EFI 分区大小、BitLocker 状态和可用空间尚未采集，因此本指南不指定固定分区号或固定容量。

## 推荐规划原则

1. 在 Windows 中完成重要文件的独立备份。
2. 检查 Windows 是否启用 BitLocker/设备加密，并妥善保存恢复密钥。
3. 使用 Windows 磁盘管理从 Windows 分区压缩出未分配空间；不要在 Arch 安装器中缩小 Windows NTFS 分区。
4. 保留现有 GPT 分区表和 Windows EFI System Partition（ESP）。
5. Arch 使用单独的 Linux 分区或在未分配空间中创建分区。
6. 如复用现有 ESP，只挂载到 Arch 的 EFI 挂载点，绝不格式化。
7. 根文件系统可考虑 Btrfs；是否单独划分 home 取决于快照、空间和维护需求。

## 分区示意（逻辑用途，不代表固定大小）

| 分区 | 用途 | 操作 |
|---|---|---|
| Windows EFI System Partition | Windows Boot Manager 与 Arch 引导文件 | 保留；复用时不格式化 |
| Windows MSR / Recovery | Windows 系统用途 | 保留 |
| Windows NTFS | Windows 与个人文件 | 保留 |
| Arch Linux root | Arch 系统 | 在未分配空间中创建 |
| Swap（可选） | 交换空间/休眠规划 | 根据内存与休眠需求决定 |

## 安装前必须核验

~~~bash
lsblk -e7 -o NAME,SIZE,TYPE,FSTYPE,FSVER,LABEL,UUID,PARTLABEL,MOUNTPOINTS
sudo fdisk -l
test -d /sys/firmware/efi/efivars && echo UEFI || echo Legacy
~~~

## 停止条件

如果看不清哪个分区属于 Windows、ESP 或个人文件，立即停止分区操作。不要根据网上示例复制 /dev/nvme0n1pX 等设备名；设备名必须以本机实时输出为准。
