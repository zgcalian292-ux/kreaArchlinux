# kreaArchlinux：依据 Shorin 安装路线的完整 Arch Linux 手动部署指南

> 本文是本仓库的主安装文档。安装路线以 [SHORiN-KiWATA/Shorin-ArchLinux-Guide 的《安装ArchLinux》](https://github.com/SHORiN-KiWATA/Shorin-ArchLinux-Guide/blob/main/wiki/archlinux/%E5%AE%89%E8%A3%85ArchLinux.md) 为主要参考，并针对机械革命无界 14X、Windows 双系统、现有个人数据和 24 GB 内存进行安全适配。
>
> **重要：本指南描述可复刻的安装流程，不代表已经读取过你当前 SSD 的真实分区表。** 分区设备名、EFI 分区大小和可用空间必须以现场检查为准。

## 0. 本机目标与安装路线

### 0.1 硬件目标

| 项目 | 配置 |
|---|---|
| 设备 | 机械革命无界 14X |
| CPU | AMD Ryzen 7 8845HS，8 核 16 线程 |
| GPU | AMD Radeon 780M，RDNA 3 |
| 内存 | 24 GB DDR5-5600 |
| SSD | 1 TB NVMe PCIe 4.0，已有 Windows 和个人文件 |
| Wi-Fi | Realtek RTL8852BE |
| Ethernet | Realtek RTL8125 |
| 目标系统 | Windows 11 + Arch Linux |
| 文件系统 | Btrfs |
| 桌面 | KDE Plasma（基础安装完成后单独安装） |

硬件规格来自用户提供的信息；PCI ID、固件版本、BIOS 选项和驱动绑定状态仍需本机检测。

### 0.2 采用的 Shorin 安装思路

- UEFI + GPT。
- 在 Windows 压缩产生的未分配空间中安装 Linux，不重建整盘 GPT。
- 本方案将 ESP 挂载到 `/efi`，`/boot` 保持在 Btrfs 根子卷内；GRUB 需要能够读取 Btrfs。不要把 ESP 误挂载到 `/boot`，否则会改变本指南的挂载布局。
- **优先为 Arch 创建独立的 512 MiB EFI System Partition（ESP）**，挂载到 `/efi`。这是参考项目的推荐路线。
- 其余本次释放出来的空间创建一个 Linux 根分区，格式化为 Btrfs。
- Btrfs 至少创建 `@` 和 `@home` 两个子卷。
- 24 GB 内存且不需要休眠到磁盘时，通常跳过独立硬盘 Swap 子卷，安装 ZRAM。
- GRUB 作为 UEFI 引导程序；NetworkManager 管理网络。
- KDE Plasma 属于后续桌面配置阶段，不属于最小基础系统安装的必需步骤。

### 0.3 与参考项目相比，本机必须增加的保护措施

参考项目的默认示例面向可重新分区的磁盘。你的 SSD 已有 Windows 和个人文件，因此：

1. 只在 Windows 磁盘管理压缩后显示的“未分配空间”中创建新分区。
2. 不执行 `cfdisk -z`，不创建新分区表，不格式化整块 NVMe。
3. 不删除 Windows EFI、MSR、NTFS、Recovery 或个人数据分区。
4. 新建独立 ESP 时，只格式化**刚刚创建的 ESP 分区**；若空间不足而选择复用 Windows ESP，则必须跳过 ESP 格式化，并遵循共享 ESP 的回退引导注意事项。
5. 不根据教程示例猜测 `/dev/nvme0n1p1` 等分区号。

> **推荐分区示意（仅表示结构，不是实际分区号）：**
>
> - 既有 Windows EFI：保留原样。
> - 既有 Windows/MSR/数据/恢复分区：保留原样。
> - 新建 Arch ESP：约 512 MiB，FAT32，挂载到 `/efi`。
> - 新建 Arch Linux 分区：使用剩余计划分配空间，Btrfs，包含 `@` 和 `@home`。
>
> 如果没有足够未分配空间同时创建独立 ESP 和 Linux 分区，不要擅自缩小其他分区或删除文件。停止并重新评估；可选共享 Windows ESP 方案见第 7.4 节。

---

## 1. Windows 11 安装前准备

**执行环境：Windows 11。**

### 1.1 备份

把重要文件备份到另一块物理磁盘或可靠云存储。仅把文件复制到同一块 SSD 的另一个分区，不算独立备份。

### 1.2 BitLocker / 设备加密

以管理员身份打开 PowerShell：

```powershell
manage-bde -status
```

如果系统盘启用了 BitLocker 或设备加密，确认恢复密钥可用并保存在安全位置。不要把恢复密钥上传到 GitHub。调整 UEFI 启动项后，Windows 可能要求恢复密钥。

### 1.3 关闭快速启动

控制面板 → 电源选项 → 选择电源按钮的功能 → 更改当前不可用的设置 → 取消“启用快速启动”。完成后执行完整关机。

### 1.4 压缩 Windows 分区

1. 按 `Win + X`，打开“磁盘管理”。
2. 找到 1 TB NVMe 所在磁盘，确认不是外接盘。
3. 选择有足够空闲容量的卷，右键“压缩卷”。
4. 根据个人文件实际占用情况决定容量。200–300 GiB 可作为规划参考，不是硬性要求。
5. 压缩后保留黑色的“未分配”区域。
6. 不要在这块空间中新建 NTFS 卷，不要分配盘符，不要格式化。

### 1.5 UEFI 设置

- 启动模式保持 UEFI，不切换 Legacy/CSM。
- 按官方 Arch ISO 的启动要求临时关闭 Secure Boot；不要随意更改 NVMe/RAID/AHCI 存储模式。
- 安装时连接电源适配器。

---

## 2. 下载 Arch ISO 并制作启动盘

**执行环境：Windows 11。**

1. 从 [Arch Linux 官方下载页](https://archlinux.org/download/) 下载当前 ISO。
2. 按官方说明核对校验和或签名。
3. 使用 Rufus 或 Ventoy 制作 U 盘。写入会清除 U 盘内容，确认目标设备是 U 盘。
4. PowerShell 校验 SHA-256：

```powershell
Get-FileHash .\archlinux-x86_64.iso -Algorithm SHA256
```

将文件名替换为实际下载名称，并与官方公布值比较。

---

## 3. 从 UEFI 启动 Arch Live 环境

**执行环境：Arch ISO Live。**

1. 插入 U 盘并开机进入启动菜单。
2. 选择带有 `UEFI:` 前缀的 USB 项。
3. 进入 Arch 安装环境。
4. 可选调大终端字体：

```bash
setfont ter-v32n
# 或
setfont -d
```

### 3.1 确认 UEFI

```bash
cat /sys/firmware/efi/fw_platform_size
```

预期输出 `64`。如果文件不存在，说明当前不是 UEFI 启动，重启后选择 UEFI USB 项，不要继续分区。

### 3.2 检查时间

```bash
timedatectl status
timedatectl set-ntp true
timedatectl status
```

确认系统时间合理、NTP 已启用。

---

## 4. Live 环境联网

优先使用有线网络或 USB 网络共享。检查：

```bash
ip -brief link
ip -brief address
ping -c 3 archlinux.org
```

### 4.1 使用 iwctl 连接 Wi-Fi

```bash
iwctl
```

在 iwctl 交互界面中，先用 `device list` 查看真实无线接口名，然后依次执行：

```text
device list
station <实际无线接口名> scan
station <实际无线接口名> get-networks
station <实际无线接口名> connect <Wi-Fi名称>
exit
```

回到 shell 后验证：

```bash
ip -brief address
ping -c 3 archlinux.org
```

不要假设接口一定叫 `wlan0`。RTL8852BE 在当前 ISO 中若未识别，可先用有线或 USB 网络共享完成安装，再在已安装系统中检查内核和固件。

### 4.2 镜像源（可选）

参考项目使用 Reflector 选择近期 HTTPS 镜像。先检查命令是否存在：

```bash
command -v reflector
```

如果可用，可按当前所在地和网络情况筛选镜像；例如在中国网络环境可选择中国镜像。不要机械照搬国家代码或把旧镜像列表长期固定。修改后查看：

```bash
cat /etc/pacman.d/mirrorlist
```

Arch 是滚动发行版，安装时避免先执行单独的 `pacman -Sy` 后长期不完整升级；使用当前官方 ISO，并保持软件包数据库与安装包版本一致。

---

## 5. 识别 SSD、Windows 分区和未分配空间

**执行环境：Arch ISO Live。本节只读。**

```bash
lsblk -pf
lsblk -e7 -o NAME,SIZE,TYPE,FSTYPE,FSVER,LABEL,PARTLABEL,UUID,MODEL,MOUNTPOINTS
fdisk -l
```

确认：

- 哪个设备是 1 TB NVMe 整盘，例如可能是 `/dev/nvme0n1`，但必须以本机输出为准。
- Windows EFI 分区（FAT32/vfat，类型 EFI System）。
- Windows MSR、NTFS、Recovery 和个人数据分区。
- Windows 磁盘管理释放出的未分配空间。

**Linux 命令通常不能直接显示“未分配空间”为分区。** 应将 `fdisk -l` 的扇区范围与 Windows 磁盘管理中的未分配容量相互核对。

如有任何分区无法辨认，停止。不要继续使用 cfdisk。

---

## 6. 在未分配空间创建 Arch 分区

**执行环境：Arch ISO Live。此步骤会写入分区表。**

### 6.1 打开目标磁盘

```bash
cfdisk /dev/<已确认的NVMe整盘设备>
```

注意：这里必须是整盘设备，不是某个分区。比如 NVMe 整盘通常形如 `/dev/nvme0n1`，分区通常形如 `/dev/nvme0n1pX`。

### 6.2 分区规划

只在 Windows 压缩后产生的 Free space 中创建：

| 新分区 | 建议大小 | 类型 | 文件系统 |
|---|---:|---|---|
| Arch ESP | 512 MiB | EFI System | FAT32 |
| Arch Root | 剩余计划空间 | Linux filesystem | Btrfs |

在 cfdisk 中：

1. 确认现有分区表为 GPT。若不是或无法判断，退出，不要转换。
2. 选中与 Windows 磁盘管理释放容量相符的 Free space。
3. 创建约 512 MiB 的新分区，类型设为 EFI System。
4. 在剩余 Free space 中创建 Linux filesystem 分区。
5. 逐项检查现有 Windows 分区仍然存在、大小未变化。
6. 选择 Write 并输入 `yes`，然后 Quit。

不要选择 Delete，不要创建新 GPT，不要对整个磁盘执行格式化。

### 6.3 重新识别分区号

```bash
lsblk -e7 -o NAME,SIZE,TYPE,FSTYPE,PARTTYPE,PARTLABEL,MODEL
fdisk -l /dev/<已确认的NVMe整盘设备>
```

根据实际输出记录两个变量。以下只是写法示例，必须替换：

```bash
ESP_PART=/dev/<刚创建的Arch-ESP分区>
ROOT_PART=/dev/<刚创建的Arch-Linux分区>
```

检查：

```bash
lsblk -f "$ESP_PART" "$ROOT_PART"
```

确认 ESP 是刚创建的约 512 MiB 分区，Root 是刚创建的 Linux 分区。若分区号或容量不匹配，停止。

---

## 7. 格式化分区与 Btrfs 子卷

**执行环境：Arch ISO Live。格式化会清除目标分区内容。**

### 7.1 格式化新建的 Arch ESP

再次确认 `ESP_PART` 是刚创建的空 ESP，而不是 Windows 原有 EFI：

```bash
lsblk -f "$ESP_PART"
```

确认无需要保留的数据后：

```bash
mkfs.fat -F 32 -n KREA_EFI "$ESP_PART"
```

### 7.2 格式化新建的 Linux Root

再次确认：

```bash
lsblk -f "$ROOT_PART"
```

只对新建的 Linux 分区执行：

```bash
mkfs.btrfs -L KREA_ROOT "$ROOT_PART"
```

### 7.3 创建 Btrfs 子卷

```bash
mount "$ROOT_PART" /mnt
btrfs subvolume create /mnt/@
btrfs subvolume create /mnt/@home
btrfs subvolume list /mnt
umount /mnt
```

- `@`：系统根目录。
- `@home`：用户目录。
- 两者是平级子卷，系统快照/回滚时可与用户文件分开处理。

### 7.4 如果无法创建独立 ESP：共享 Windows ESP 的替代方案

这是参考项目允许但不推荐的路线。只有在已确认 Windows ESP 有足够空间、且明确接受共享 EFI 风险时才考虑。

- 将 Windows 原 ESP 赋值给 `ESP_PART`。
- **跳过 7.1 的全部格式化命令。**
- 后续只挂载它，不格式化。
- 不要执行回退引导安装命令（`--removable`），因为它可能覆盖共享 ESP 中的通用回退启动文件。
- 安装 GRUB 前检查 `EFI/Microsoft` 和 `EFI/BOOT/BOOTX64.EFI` 是否存在。

如果不确定 EFI 内容或可用空间，停止并先备份/核实，不要删除 Windows 文件。

---

## 8. 正式挂载 Btrfs、Home 和 EFI

**执行环境：Arch ISO Live。**

### 8.1 挂载根子卷

```bash
mount -t btrfs -o subvol=/@,compress=zstd "$ROOT_PART" /mnt
```

### 8.2 挂载 Home 子卷

```bash
mount --mkdir -t btrfs -o subvol=/@home,compress=zstd "$ROOT_PART" /mnt/home
```

### 8.3 挂载 Arch EFI

```bash
mount --mkdir "$ESP_PART" /mnt/efi
```

### 8.4 检查挂载

```bash
findmnt /mnt
findmnt /mnt/home
findmnt /mnt/efi
df -h /mnt /mnt/home /mnt/efi
ls -la /mnt/efi
```

预期：

- `/mnt`：新建 Btrfs 分区的 `@` 子卷。
- `/mnt/home`：同一 Btrfs 分区的 `@home` 子卷。
- `/mnt/efi`：新建 Arch ESP（或明确选择的共享 Windows ESP）。

若挂载来源不正确，停止，不要执行 pacstrap。

---

## 9. 安装基础系统

**执行环境：Arch ISO Live。**

参考项目的基础包组为 base、linux、linux-firmware、btrfs-progs、networkmanager、vim、sudo 和 amd-ucode。本机可同时安装必要的诊断工具：

```bash
pacstrap -K /mnt \
  base linux linux-firmware amd-ucode \
  btrfs-progs dosfstools networkmanager sudo vim nano \
  grub efibootmgr os-prober fuse3 \
  man-db man-pages texinfo \
  pciutils usbutils
```

包用途：

- `base`：基础用户空间。
- `linux`：标准 Arch 内核。
- `linux-firmware`：硬件固件。
- `amd-ucode`：Ryzen 处理器微码。
- `btrfs-progs`：Btrfs 工具。
- `networkmanager`：系统联网。
- `sudo`：普通用户管理权限。
- `grub`、`efibootmgr`：UEFI 引导管理。
- `os-prober`、`fuse3`：检测其他操作系统。
- `pciutils`、`usbutils`：安装后硬件检查。

图形栈、音频、蓝牙和 KDE 可在基础系统启动后按本仓库 KDE 指南安装，便于区分基础安装与桌面配置。

---

## 10. 生成 fstab

**执行环境：Arch ISO Live。**

```bash
genfstab -U /mnt > /mnt/etc/fstab
cat /mnt/etc/fstab
```

确认至少有三个挂载项：

- Btrfs `@` 对应 `/`。
- Btrfs `@home` 对应 `/home`。
- ESP 对应 `/efi`。

如果挂载项错误，先修复挂载，再重新生成。不要使用 `>>` 重复追加。

---

## 11. 进入新系统并配置基本信息

**执行环境：Arch ISO Live，进入后转为新系统 chroot。**

```bash
arch-chroot /mnt
```

后续命令都在 chroot 内执行。

### 11.1 时区

中国时区示例：

```bash
ln -sf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime
hwclock --systohc
```

如果你实际使用其他时区，先通过 `ls /usr/share/zoneinfo` 或 ArchWiki 确认，再替换时区路径。

### 11.2 Locale

```bash
vim /etc/locale.gen
```

取消以下两行前面的注释：

```text
en_US.UTF-8 UTF-8
zh_CN.UTF-8 UTF-8
```

生成：

```bash
locale-gen
```

设置 TTY 默认英文，避免控制台中文字体缺失造成乱码：

```bash
cat > /etc/locale.conf <<'EOF'
LANG=en_US.UTF-8
EOF
```

### 11.3 键盘与主机名

```bash
cat > /etc/vconsole.conf <<'EOF'
KEYMAP=us
EOF

echo "kreaarchlinux" > /etc/hostname

cat > /etc/hosts <<'EOF'
127.0.0.1 localhost
::1       localhost
127.0.1.1 kreaarchlinux.localdomain kreaarchlinux
EOF
```

### 11.4 root 密码

```bash
passwd
```

密码输入时终端不会显示字符。不要把密码写入脚本或 GitHub。

### 11.5 建议创建普通用户

```bash
useradd -m -G wheel -s /bin/bash krea
passwd krea
EDITOR=vim visudo
```

在 visudo 中取消以下行的注释：

```text
%wheel ALL=(ALL:ALL) ALL
```

保存退出。visudo 会检查语法。以后日常使用普通用户，不要长期以 root 运行桌面会话。

---

## 12. 安装和配置 GRUB

**执行环境：Arch chroot。**

### 12.1 安装引导工具

```bash
pacman -S --needed grub efibootmgr os-prober fuse3
```

### 12.2 检查 ESP

```bash
findmnt /efi
df -h /efi
ls -la /efi
```

确认 `/efi` 是本次规划的 Arch ESP。独立 ESP 应为空或仅含本次创建的内容；共享 ESP 应能看到既有 Windows 文件。若挂载错了，不要继续。

### 12.3 安装 GRUB

```bash
grub-install --target=x86_64-efi --efi-directory=/efi --bootloader-id=KREAARCH
```

这会在 ESP 中创建独立的 `EFI/KREAARCH` 目录并尝试登记 UEFI 启动项。不要随意增加 `--removable`。

检查：

```bash
find /efi/EFI -maxdepth 3 -type f
efibootmgr -v
```

### 12.4 配置 Windows 检测与 GRUB 菜单

```bash
vim /etc/default/grub
```

确保以下配置存在且未被注释：

```text
GRUB_DISABLE_OS_PROBER=false
```

可选地按参考项目启用启动项记忆：

```text
GRUB_DEFAULT=saved
GRUB_SAVEDEFAULT=true
```

不建议盲目复制参考文档中所有内核参数（例如 watchdog 参数）；只有理解用途并确认设备需要时才添加。

**关键：独立 ESP 方案下，Windows Boot Manager 位于 Windows 自己的 ESP。** GRUB 的 os-prober 需要能访问该 ESP；不能只检查 Arch 的 `/efi`。

先在 Live 环境或 chroot 中用 `lsblk -f` / `blkid` 确认 Windows 原 ESP 的真实分区设备名。不要根据分区号猜测。

- **如果使用独立 Arch ESP**：在 chroot 中临时只读挂载 Windows 原 ESP：

```bash
mkdir -p /mnt/windows-esp
mount -o ro /dev/<Windows原ESP分区> /mnt/windows-esp
find /mnt/windows-esp/EFI -maxdepth 4 -iname 'bootmgfw.efi'
```

- **如果使用共享 Windows ESP**：它已经挂载在 `/efi`，不要再次挂载同一分区；直接检查：

```bash
find /efi/EFI -maxdepth 4 -iname 'bootmgfw.efi'
```

必须能看到 `EFI/Microsoft/Boot/bootmgfw.efi`，再执行：

```bash
os-prober
grub-mkconfig -o /boot/grub/grub.cfg
```

只有独立 ESP 方案执行以下卸载；共享 ESP 方案没有 `/mnt/windows-esp` 这个临时挂载，不要执行此命令，也不要卸载 `/efi`：

```bash
umount /mnt/windows-esp
```

如果 `os-prober` 仍未检测到 Windows，可在 `/etc/grub.d/40_custom` 末尾添加手动链式启动项。先取得 Windows ESP 的 UUID：

```bash
blkid -s UUID -o value /dev/<Windows原ESP分区>
```

将下方 `<Windows-ESP-UUID>` 替换为实际 UUID（不要保留尖括号）：

```bash
menuentry 'Windows Boot Manager (UEFI)' {
    insmod part_gpt
    insmod fat
    insmod chain
    search --no-floppy --fs-uuid --set=root <Windows-ESP-UUID>
    chainloader /EFI/Microsoft/Boot/bootmgfw.efi
}
```

然后重新生成配置：

```bash
grub-mkconfig -o /boot/grub/grub.cfg
```

不要复制、删除、改名或格式化 Microsoft EFI 文件。无论 GRUB 菜单是否包含 Windows，都应保留并测试固件中的 Windows Boot Manager。

### 12.5 初始化 GRUB saved-entry 环境块（可选）

参考项目提到 Btrfs 环境块与 GRUB 2.14 的关系。仅在需要启动项记忆、且当前 GRUB 版本支持时执行：

```bash
grub-set-default 0
grub-editenv - list
```

检查输出，不要将命令成功与否当作 Arch 是否能启动的唯一标准。

### 12.6 回退启动文件（可选，谨慎）

参考项目提供：

```bash
grub-install --target=x86_64-efi --efi-directory=/efi --removable --no-nvram
```

此命令会写入 ESP 的通用回退路径 `EFI/BOOT/BOOTX64.EFI`。**只有独立 Arch ESP 且确认该路径不会覆盖其他系统文件时才考虑。** 如果与 Windows 共享 ESP，跳过此步骤。

---

## 13. 配置 ZRAM（本机 24 GB 内存）

参考项目建议：若没有硬盘 Swap，应配置 ZRAM。你的设备有 24 GB 内存；如果不需要休眠到磁盘，可以先不创建 `@swap` 子卷和磁盘 Swap。

**执行环境：Arch chroot。**

安装：

```bash
pacman -S --needed zram-generator
```

创建配置：

```bash
cat > /etc/systemd/zram-generator.conf <<'EOF'
[zram0]
zram-size = ram/2
compression-algorithm = zstd
EOF
```

该配置将 ZRAM 逻辑容量设为物理内存的一半（本机 24 GB 内存约对应 12 GB 的 ZRAM 逻辑容量；并非开机即预留等量物理内存）。ZRAM 使用内存压缩，不等于磁盘 Swap，也不能单独满足休眠到磁盘需求。首次启动后用 `zramctl` 和 `swapon --show` 检查设备是否创建并启用。

参考项目还建议通过内核参数禁用 zswap。zswap 与 ZRAM 的组合取决于内核和系统策略；本指南不强制追加 `zswap.enabled=0`，如要采用该设置，应先理解影响并在 GRUB 配置修改后重新生成配置。

### 可选：硬盘 Swap

仅当确实需要休眠到磁盘或有明确工作负载需求时再规划。Btrfs Swapfile 有额外限制，不能把普通文件直接当作可休眠 Swap 使用。应按当前 ArchWiki Btrfs、Swap 与休眠文档单独配置并验证。本机默认安装不启用休眠。

---

## 14. 启用网络服务

**执行环境：Arch chroot。**

```bash
systemctl enable NetworkManager
```

NetworkManager 可在首次启动后用 `nmtui` 连接 Wi-Fi。

参考项目提供可选的 iwd 后端，但不是必需项。RTL8852BE 应先使用默认网络后端确认稳定性，不要同时运行多个网络管理服务。只有在确认需要切换且了解回退方法时，再单独配置 iwd。

---

## 15. 完成基础系统并重启

**执行环境：Arch chroot。**

检查：

```bash
cat /etc/fstab
pacman -Q linux linux-firmware amd-ucode btrfs-progs dosfstools grub networkmanager
systemctl is-enabled NetworkManager
ls -lh /boot/vmlinuz-linux /boot/initramfs-linux.img
```

`pacstrap` 安装 `linux` 时通常会通过包管理器钩子生成 initramfs；如果上述文件缺失或你修改过 mkinitcpio 配置，再检查 `/etc/mkinitcpio.conf` 并执行 `mkinitcpio -P`。不要在没有报错依据时反复重建 initramfs。

退出 chroot：

```bash
exit
```

回到 Live 环境后卸载：

```bash
umount -R /mnt
```

重启：

```bash
reboot
```

拔掉安装 U 盘。若未自动进入 Arch，进入 UEFI 启动菜单选择 KREAARCH/GRUB。Windows Boot Manager 应仍可从 UEFI 菜单启动。

---

## 16. 首次启动与网络验证

首次启动后登录 root，或使用已创建的普通用户。检查：

```bash
ip -brief address
ping -c 3 archlinux.org
nmtui
```

在 nmtui 中选择 Activate a connection，选中 Wi-Fi 并输入密码。确认网络可用后更新系统：

```bash
sudo pacman -Syu
```

Arch Linux 是滚动发行版，不要执行部分升级（例如单独 `pacman -Sy` 后安装软件）。

---

## 17. KDE Plasma 与本机驱动：后续阶段

Shorin 的这份《安装ArchLinux》文档主要完成基础系统和 GRUB、ZRAM、NetworkManager。桌面环境在参考项目的后续页面中继续配置。本仓库把 KDE 独立放在 [KDE Plasma 与硬件配置](kde-plasma.md)。

本机后续配置方向：

- KDE Plasma：按仓库 KDE 指南安装，并只启用一个显示管理器。
- Radeon 780M：内核 amdgpu + Mesa + RADV；不安装 NVIDIA 驱动。
- Ryzen 7 8845HS：amd-ucode。
- RTL8852BE：先核对 rtw89 内核驱动和固件，不要先装多个 DKMS 驱动。
- RTL8125：先使用内核驱动并检查链路。
- 蓝牙：BlueZ。
- 音频：PipeWire。
- 中文字体与输入法：Noto CJK、Fcitx5（按需要安装）。

详细命令、验证和故障排查见 [kde-plasma.md](kde-plasma.md) 与 [troubleshooting.md](troubleshooting.md)。

---

## 18. 安装验收清单

### 磁盘与文件系统

- [ ] Windows、个人文件和 Recovery 分区仍存在。
- [ ] 未重建整盘 GPT，未格式化 Windows 分区。
- [ ] Arch ESP 的实际挂载策略已记录（独立或共享）。
- [ ] `/` 使用 Btrfs `@` 子卷。
- [ ] `/home` 使用 Btrfs `@home` 子卷。
- [ ] `/efi` 正确挂载并写入 fstab。

### 引导与系统

- [ ] UEFI 菜单能启动 Arch。
- [ ] Windows Boot Manager 仍可启动 Windows。
- [ ] GRUB 配置文件已生成。
- [ ] NetworkManager 已启用。
- [ ] ZRAM 按计划启用（如采用该方案）。

### 硬件与桌面

- [ ] KDE Plasma 可正常登录。
- [ ] Radeon 780M 使用 amdgpu/Mesa，而不是软件渲染。
- [ ] Wi-Fi、蓝牙、有线网卡正常。
- [ ] 声音、亮度、触控板、睡眠唤醒经过测试。

---

## 19. 常见问题排查

### Live 环境没有 Wi-Fi

```bash
lspci -nnk
rfkill list
dmesg | grep -Ei 'rtw|firmware|wifi|wlan'
```

先用有线或 USB 网络共享完成安装，再在系统内排查。

### pacstrap 下载失败

```bash
ping -c 3 archlinux.org
cat /etc/pacman.d/mirrorlist
```

检查 DNS、网络和镜像可达性。不要混用过期镜像和当前软件包数据库。

### GRUB 找不到 EFI 目录

```bash
findmnt /efi
lsblk -f
df -h /efi
```

确认当前处于 UEFI 模式，并且 ESP 挂载到 `/efi`。

### GRUB 没有 Windows 项

检查 Windows ESP 的 `EFI/Microsoft/Boot/bootmgfw.efi`、os-prober 输出和 `GRUB_DISABLE_OS_PROBER=false`。如果使用独立 Arch ESP，确认 Windows ESP 在扫描时可访问。不要删除 Microsoft EFI 文件。

### 启动项消失

通过固件启动菜单检查是否仍有 KREAARCH 和 Windows Boot Manager。不要因启动项消失就重建分区表或格式化 ESP。

### RTL8852BE 不稳定

```bash
lspci -nnk
journalctl -b -k | grep -Ei 'rtw89|8852|firmware|aspm'
```

先确定驱动绑定和固件状态，再逐项排查；不要无证据地添加内核参数。

---

## 20. 参考资料与许可

- [Shorin-ArchLinux-Guide：安装ArchLinux](https://github.com/SHORiN-KiWATA/Shorin-ArchLinux-Guide/blob/main/wiki/archlinux/%E5%AE%89%E8%A3%85ArchLinux.md)
- [Arch Linux 官方安装指南](https://wiki.archlinux.org/title/Installation_guide)
- [ArchWiki GRUB](https://wiki.archlinux.org/title/GRUB)
- [ArchWiki Btrfs](https://wiki.archlinux.org/title/Btrfs)
- [ArchWiki ZRAM](https://wiki.archlinux.org/title/Zram)
- [ArchWiki NetworkManager](https://wiki.archlinux.org/title/NetworkManager)

本文是针对 kreaArchlinux 目标设备重新编写的适配文档。对参考项目的引用与衍生内容按仓库所声明的 CC BY-SA 4.0 条款处理，详见仓库 LICENSE。软件包和命令会随 Arch 滚动更新变化，执行前应查看官方文档。
