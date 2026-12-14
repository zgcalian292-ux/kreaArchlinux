# kreaArchlinux：机械革命无界 14X 安装 Arch Linux（Windows 双系统）

> **目标**：在机械革命无界 14X 的 1 TB NVMe SSD 上保留现有 Windows 和个人文件，在 Windows 磁盘管理释放的未分配空间中安装 Arch Linux，使用 Btrfs、GRUB、NetworkManager 和 KDE Plasma。
>
> **适用状态**：Windows 已安装；SSD 含个人文件；KDE 尚未安装；CPU 为 AMD Ryzen 7 8845HS，核显 Radeon 780M，内存 24 GB。
>
> **本指南采用手动安装**。每个步骤均标注执行环境、目的、命令和检查结果。命令中的设备名必须按本机输出替换，禁止盲目复制示例分区号。

---

## 0. 先看清楚本指南的磁盘方案

### 0.1 目标磁盘布局

主方案是**复用 Windows 已有 EFI 系统分区（ESP），但绝不格式化它**；只在 Windows 压缩后产生的未分配空间中创建一个新的 Linux Btrfs 分区。

| 分区 | 典型用途 | 本次操作 |
|---|---|---|
| EFI System Partition（FAT32） | Windows Boot Manager 和 KREAARCH 的 GRUB 文件 | 保留原样，挂载到 `/efi`，不格式化 |
| Microsoft Reserved（MSR） | Windows 内部用途 | 不动 |
| Windows NTFS | Windows 系统 | 不动 |
| Windows 数据/个人文件分区 | 个人资料 | 不动 |
| Windows Recovery | Windows 恢复环境 | 不动 |
| 新建 Linux 分区 | Arch 根文件系统及 Btrfs 子卷 | 只在未分配空间创建并格式化 |

**重要**：1 TB 是磁盘标称容量，不代表有 1 TB 可用于 Arch。具体可分配容量必须由 Windows 磁盘管理和 `lsblk` 实测。建议给 Arch 预留约 200–300 GiB（如果实际剩余空间不足，可按实际情况缩小）；不要为了达到这个数字而删除个人文件。

### 0.2 什么时候不能继续

出现以下任一情况就停止：
- 看不清哪块磁盘是 1 TB NVMe SSD。
- 不确定哪个分区是 Windows EFI 分区。
- Windows 与安装 U 盘启动模式不一致（本指南要求 UEFI）。
- 重要个人文件没有独立备份。
- BitLocker/设备加密恢复密钥没有妥善保存。
- Windows 压缩后没有出现未分配空间。
- 不能明确区分新建 Linux 分区和现有 NTFS 分区。

本指南不会使用 `wipefs`、`mkfs` 格式化整块磁盘，也不会创建新 GPT 分区表。

---

## 1. Windows 安装前准备

**执行环境：Windows 11。**

### 1.1 备份个人数据

将桌面、文档、下载、项目文件、浏览器资料以及重要配置备份到另一块物理磁盘或可靠的云存储。不要只把备份放在同一块 1 TB SSD 的另一个分区里。

### 1.2 检查 BitLocker / 设备加密

以管理员身份打开 PowerShell：

```powershell
manage-bde -status
```

记录 Windows 系统盘是否启用了 BitLocker/设备加密，并确认自己能取得恢复密钥。调整启动项或 EFI 启动环境后，Windows 可能要求输入恢复密钥。

如果启用了 BitLocker，先在 Windows 的“管理 BitLocker”界面确认恢复密钥已保存，并按组织/设备策略暂时暂停保护。不要在没有恢复密钥的情况下继续，也不要把恢复密钥上传到 GitHub。

### 1.3 关闭 Windows 快速启动

进入：

“控制面板” → “硬件和声音” → “电源选项” → “选择电源按钮的功能” → “更改当前不可用的设置” → 取消“启用快速启动”。

保存后执行完整关机，不要使用休眠状态进入安装介质。

### 1.4 从 Windows 磁盘管理压缩分区

1. 按 `Win + X`，打开“磁盘管理”。
2. 找到确认属于 1 TB NVMe 的磁盘。
3. 选择有足够空闲容量的 Windows 分区，右键“压缩卷”。
4. 输入希望释放给 Arch 的空间（例如 200–300 GiB，按实际空间调整）。
5. 压缩完成后，确认出现黑色标记的“未分配”空间。
6. **不要把未分配空间新建成 NTFS 卷，不要分配盘符，不要格式化。**

Windows 磁盘管理只负责压缩 Windows 卷；后面由 Arch 安装介质在这块未分配空间创建 Linux 分区。

### 1.5 BIOS/UEFI 检查

重启进入固件设置（具体按键以机械革命机型提示为准）：

- 启动模式保持 UEFI，不要切换成 Legacy/CSM。
- 安装官方 Arch ISO 时，Secure Boot 需要关闭；完成后如需重新启用，必须另行配置受信任的引导链。
- 不要随意切换 SATA/NVMe/RAID 模式。
- 保存现有设置并退出。

---

## 2. 制作 Arch Linux 安装 U 盘

**执行环境：Windows 11。**

1. 从 [Arch Linux 官方下载页](https://archlinux.org/download/) 下载最新 ISO。
2. 下载时优先使用官方 HTTPS 镜像，并按官方说明核对签名或校验和。
3. 使用 Rufus 或 Ventoy 制作启动 U 盘。写入会清除 U 盘数据，确认目标是 U 盘而不是电脑内置 SSD。
4. 在 Windows PowerShell 中可计算 ISO 的 SHA-256：

```powershell
Get-FileHash .\archlinux-x86_64.iso -Algorithm SHA256
```

将结果与 Arch 官方下载页公布的 SHA-256 对比。文件名可能随版本变化，请替换成实际下载文件名。

参考：[Arch Linux 下载页](https://archlinux.org/download/)。

---

## 3. 从 U 盘启动 Arch 安装环境

1. 插入安装 U 盘。
2. 开机打开启动菜单，选择带有 `UEFI:` 前缀的 USB 启动项。
3. 在 Arch ISO 菜单选择安装介质并进入命令行。
4. 插入电源适配器，安装期间保持供电。

### 3.1 确认 UEFI 启动模式

**执行环境：Arch ISO Live。**

```bash
cat /sys/firmware/efi/fw_platform_size
```

预期输出：

```text
64
```

如果提示文件不存在，说明安装 U 盘可能以 Legacy/CSM 模式启动。重启并从 UEFI USB 项重新进入，不要继续。

### 3.2 检查键盘、时间和磁盘

```bash
loadkeys us
timedatectl status
lsblk -e7 -o NAME,SIZE,TYPE,FSTYPE,FSVER,LABEL,MODEL,MOUNTPOINTS
sudo fdisk -l
```

Arch ISO 默认通常已使用美式键盘。若需要临时切换键盘布局，可用 `localectl list-keymaps` 查看可用布局，再用 `loadkeys` 设置。

### 3.3 启用网络时间同步

```bash
timedatectl set-ntp true
timedatectl status
```

检查输出中的系统时钟和 NTP 状态。

---

## 4. 在 Live 环境连接网络

机械革命无界 14X 使用 Realtek RTL8852BE Wi-Fi 6 无线网卡。安装介质是否能立即识别，取决于当前 ISO 内核和固件状态。

### 4.1 优先使用有线网络

如果有线网络可用，插入网线后检查：

```bash
ip -brief link
ip -brief address
ping -c 3 archlinux.org
```

### 4.2 使用 iwctl 连接 Wi-Fi

```bash
iwctl
```

进入交互界面后逐条执行：

```text
device list
station <无线网卡名称> scan
station <无线网卡名称> get-networks
station <无线网卡名称> connect <Wi-Fi名称>
```

将尖括号中的内容替换为实际设备名称和 Wi-Fi 名称。设备名不一定是 `wlan0`，先用 `device list` 查看。输入 Wi-Fi 密码时按提示输入。

连接成功后：

```text
exit
```

回到 shell 后验证：

```bash
ip -brief address
ping -c 3 archlinux.org
```

若域名无法解析但 IP 可连通，检查 DNS；若无线设备不存在，先运行 `lspci -nnk` 检查 RTL8852BE 是否被识别，不要急着安装第三方驱动。

### 4.3 网络不通时

```bash
rfkill list
lspci -nnk
dmesg | grep -Ei 'rtw|firmware|wifi|wlan'
```

如果 Live 环境无法连接 Wi-Fi，可临时使用 USB 网络共享或有线网络完成安装。不要在没有网络的情况下执行后续软件安装命令。

---

## 5. 确认目标磁盘和现有 EFI 分区

**执行环境：Arch ISO Live。此步骤只读，不修改磁盘。**

运行：

```bash
lsblk -e7 -o NAME,SIZE,TYPE,FSTYPE,FSVER,LABEL,PARTLABEL,UUID,MODEL,MOUNTPOINTS
sudo fdisk -l
```

通常 NVMe 磁盘名称形如 `/dev/nvme0n1`，分区形如 `/dev/nvme0n1p1`。这只是命名示例，必须以你的输出为准。

需要确认：
- 1 TB NVMe 设备的完整磁盘路径。
- Windows EFI 分区：文件系统通常为 FAT32/vfat，分区类型为 EFI System。
- Windows NTFS、MSR 和 Recovery 分区。
- Windows 磁盘管理刚刚释放的未分配空间。

**不要把整个磁盘（例如 `/dev/nvme0n1`）当成新 Linux 分区。**

### 5.1 检查 Windows EFI 分区内容和剩余空间

把下面的 ESP 示例设备路径替换为你确认的 EFI 分区：

```bash
mkdir -p /mnt/esp-check
mount -o ro /dev/nvme0n1p1 /mnt/esp-check
df -h /mnt/esp-check
find /mnt/esp-check/EFI -maxdepth 2 -type f
umount /mnt/esp-check
```

上面的 `/dev/nvme0n1p1` 仅为示例。必须替换为真实 ESP。

本方案复用 ESP，不会格式化它。建议确认至少有约 50 MiB 可用空间，并确认 Windows 的 `EFI/Microsoft` 目录存在。如果空间明显不足，停止并改用“在未分配空间新建独立 ESP”的方案，不要删除 Windows EFI 文件腾空间。

---

## 6. 在未分配空间创建 Linux 分区

**执行环境：Arch ISO Live。此步骤会修改分区表。**

### 6.1 再次确认磁盘

```bash
lsblk -o NAME,SIZE,TYPE,FSTYPE,MODEL,MOUNTPOINTS
```

### 6.2 使用 cfdisk 创建一个 Linux 分区

将磁盘路径替换成刚刚确认的 NVMe 磁盘（不是分区）：

```bash
cfdisk /dev/nvme0n1
```

在 cfdisk 中：

1. 确认分区表已经是 GPT。Windows UEFI 安装通常使用 GPT；如果显示 MBR 或无法确认，退出，不要转换分区表。
2. 找到容量与 Windows 磁盘管理中释放空间相符的 `Free space`。
3. 只选中这块 Free space，选择 `New`。
4. 输入希望给 Arch 的容量，例如 `200G`（仅当确有这么多未分配空间时）。
5. 将新分区类型设为 `Linux filesystem`。
6. 检查分区列表：Windows EFI、MSR、NTFS、Recovery 等原有分区必须保持原样。
7. 选择 `Write`，输入 `yes` 确认写入。
8. 选择 `Quit` 退出。

**绝对不要选择 `Delete` 删除现有 Windows 分区；不要选择 `New GPT`、不要清空磁盘。**

### 6.3 确认新分区号

```bash
lsblk -e7 -o NAME,SIZE,TYPE,FSTYPE,PARTLABEL,MODEL
sudo fdisk -l /dev/nvme0n1
```

记下新创建的 Linux 分区和原有 ESP 分区的实际路径。后面命令中的 `ROOT_PART`、`ESP_PART` 必须替换成这两个真实路径。

例如（仅为变量赋值示意，不能照抄分区号）：

```bash
ROOT_PART=/dev/nvme0n1pX
ESP_PART=/dev/nvme0n1pY
```

核验变量：

```bash
lsblk -f "$ROOT_PART" "$ESP_PART"
```

确认 `ROOT_PART` 是刚刚新建的 Linux 分区，`ESP_PART` 是原 Windows EFI FAT32 分区。若不是，立即停止。

---

## 7. 格式化 Linux 分区并创建 Btrfs 子卷

**执行环境：Arch ISO Live。此步骤会清空 ROOT_PART 中的数据。**

本指南只格式化刚刚创建的 Linux 分区，不格式化 ESP。

### 7.1 格式化新 Linux 分区

最后核对一次：

```bash
lsblk -f "$ROOT_PART"
```

确认它是新建的空分区，且不包含任何需要保留的数据，然后执行：

```bash
mkfs.btrfs -L KREA_ROOT "$ROOT_PART"
```

不要对 `ESP_PART` 执行 `mkfs.fat`、`mkfs.vfat` 或任何格式化命令。

### 7.2 创建 Btrfs 子卷

```bash
mount "$ROOT_PART" /mnt
btrfs subvolume create /mnt/@
btrfs subvolume create /mnt/@home
btrfs subvolume list /mnt
umount /mnt
```

说明：
- `@`：系统根目录。
- `@home`：普通用户文件。
- 两者分开，方便日后只回滚系统文件而保留用户数据。
- 本方案不创建磁盘 Swap 分区；24 GB 内存优先使用 ZRAM。若未来要启用休眠到磁盘，需要另行规划并测试 Swap 与 Btrfs 的休眠恢复配置。

---

## 8. 正式挂载根分区、Home 和 EFI

**执行环境：Arch ISO Live。**

### 8.1 挂载根子卷

```bash
mount -o noatime,compress=zstd:3,subvol=@ "$ROOT_PART" /mnt
```

### 8.2 挂载 Home 子卷

```bash
mkdir -p /mnt/home
mount -o noatime,compress=zstd:3,subvol=@home "$ROOT_PART" /mnt/home
```

### 8.3 挂载现有 Windows EFI 分区

```bash
mkdir -p /mnt/efi
mount "$ESP_PART" /mnt/efi
```

这里只是挂载，不会格式化。挂载后检查：

```bash
findmnt /mnt
findmnt /mnt/home
findmnt /mnt/efi
df -h /mnt/efi
ls /mnt/efi/EFI
```

预期：
- `/mnt` 来源是新建的 Btrfs Linux 分区。
- `/mnt/home` 来源是同一 Btrfs 分区的 `@home` 子卷。
- `/mnt/efi` 来源是原 Windows EFI 分区。
- `/mnt/efi/EFI/Microsoft` 仍然存在。

若挂载结果与预期不同，停止，不要执行 pacstrap。

---

## 9. 安装 Arch Linux 基础系统

**执行环境：Arch ISO Live。**

安装基础系统、AMD 微码、固件、Btrfs 工具、网络、GRUB 和诊断工具：

```bash
pacstrap -K /mnt \
  base linux linux-firmware amd-ucode \
  btrfs-progs \
  networkmanager sudo nano vim git \
  man-db man-pages texinfo \
  grub efibootmgr os-prober fuse3 ntfs-3g \
  pciutils usbutils ethtool \
  bluez bluez-utils \
  pipewire pipewire-alsa pipewire-pulse wireplumber \
  sof-firmware alsa-ucm-conf \
  mesa vulkan-radeon libva-mesa-driver mesa-vdpau \
  vulkan-tools libva-utils mesa-utils
```

用途：
- `base`、`linux`：基本用户空间和标准内核。
- `linux-firmware`：常见设备固件。
- `amd-ucode`：AMD CPU 微码。
- `btrfs-progs`：Btrfs 管理工具。
- `networkmanager`：新系统网络管理。
- `grub`、`efibootmgr`：UEFI 引导。
- `os-prober`、`fuse3`：帮助 GRUB 检测 Windows。
- `pciutils`、`usbutils`：硬件诊断。
- `mesa`、`vulkan-radeon`：AMD 开源图形栈。
- PipeWire、SOF 和 ALSA 配置：音频支持。

若 pacstrap 报告某个包名不存在，先检查官方仓库当前包名和镜像状态，不要通过随机第三方脚本替换安装流程。

---

## 10. 生成 fstab 并检查挂载配置

**执行环境：Arch ISO Live。**

```bash
genfstab -U /mnt > /mnt/etc/fstab
cat /mnt/etc/fstab
```

这里使用单个 `>` 生成新文件，避免重复执行时把相同挂载条目追加多次。

检查是否包含：
- 根目录 `/` 对应 Btrfs 的 `subvol=@`。
- `/home` 对应 Btrfs 的 `subvol=@home`。
- `/efi` 对应原 EFI 分区。

如果缺少某一项，先检查 `findmnt` 和挂载操作，再重新生成 fstab。不要在挂载错误时继续。

---

## 11. 进入新系统（arch-chroot）

**执行环境：Arch ISO Live。**

```bash
arch-chroot /mnt
```

成功后，后续命令都在新安装的 Arch 系统内部执行，直到退出 chroot。此时不要再使用 `/mnt/etc` 路径，直接配置 `/etc`。

---

## 12. 配置时区、语言和主机名

### 12.1 设置时区

本示例使用中国标准时间：

```bash
ln -sf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime
hwclock --systohc
```

如果你使用其他时区，将 `Asia/Shanghai` 替换为实际区域，例如可通过 `timedatectl list-timezones` 查看。注意 chroot 内部分 timedatectl 子命令依赖运行中的系统服务，不必在 chroot 里调用它设置时区。

### 12.2 设置 locale

```bash
nano /etc/locale.gen
```

找到以下两行并删除行首的 `#`：

```text
en_US.UTF-8 UTF-8
zh_CN.UTF-8 UTF-8
```

保存后运行：

```bash
locale-gen
```

创建系统语言配置：

```bash
cat > /etc/locale.conf <<'EOF'
LANG=en_US.UTF-8
EOF
```

这里让 TTY 默认使用英文，避免没有中文字体时终端显示乱码。进入 KDE 后再设置简体中文界面。

### 12.3 设置键盘布局

```bash
cat > /etc/vconsole.conf <<'EOF'
KEYMAP=us
EOF
```

### 12.4 设置主机名

项目名称是 `kreaArchlinux`，Linux 主机名建议使用小写：

```bash
echo "kreaarchlinux" > /etc/hostname
```

配置 hosts：

```bash
cat > /etc/hosts <<'EOF'
127.0.0.1 localhost
::1       localhost
127.0.1.1 kreaarchlinux.localdomain kreaarchlinux
EOF
```

---

## 13. 设置 root 密码并创建普通用户

### 13.1 设置 root 密码

```bash
passwd
```

输入两次密码。终端不会显示输入字符，这是正常行为。请使用独立、强度足够的密码，不要把密码写进仓库或截图。

### 13.2 创建普通用户

本指南以用户名 `krea` 为示例。如果你希望使用其他用户名，请在所有后续命令中保持一致：

```bash
useradd -m -G wheel -s /bin/bash krea
passwd krea
```

### 13.3 配置 sudo

```bash
EDITOR=nano visudo
```

找到这一行：

```text
# %wheel ALL=(ALL:ALL) ALL
```

删除最前面的 `#`，变成：

```text
%wheel ALL=(ALL:ALL) ALL
```

保存并退出。visudo 会检查语法；如果检测到错误，按提示返回修正，不要强行保存错误配置。

---

## 14. 启用网络、蓝牙和电源管理服务

**执行环境：Arch chroot。**

```bash
systemctl enable NetworkManager
systemctl enable bluetooth
```

安装电源模式管理：

```bash
pacman -S --needed power-profiles-daemon
systemctl enable power-profiles-daemon
```

说明：这里使用 NetworkManager 统一管理 Wi-Fi 和有线网，不要同时启用多个相互冲突的网络管理服务。

---

## 15. 安装并配置 GRUB（Windows + Arch 双系统）

**执行环境：Arch chroot。**

### 15.1 再次检查 EFI 挂载点

```bash
findmnt /efi
ls /efi/EFI
df -h /efi
```

确认 `/efi` 是 Windows EFI 分区，且 `/efi/EFI/Microsoft` 存在。若不存在，先退出检查挂载，不能继续安装 GRUB。

### 15.2 安装 GRUB 到 EFI 分区

```bash
grub-install --target=x86_64-efi --efi-directory=/efi --bootloader-id=KREAARCH
```

该命令会在 EFI 分区创建独立的 `EFI/KREAARCH` 目录，不应覆盖 `EFI/Microsoft`。不要加 `--removable`，以免覆盖共享 ESP 上的通用回退启动文件。

检查：

```bash
find /efi/EFI -maxdepth 2 -type f
efibootmgr -v
```

应能看到 KREAARCH 相关 EFI 文件和启动项（某些固件可能不显示或不保留启动项；此时需要使用固件启动菜单排查）。

### 15.3 允许 GRUB 检测 Windows

编辑：

```bash
nano /etc/default/grub
```

找到或添加：

```text
GRUB_DISABLE_OS_PROBER=false
```

保存后执行：

```bash
os-prober
grub-mkconfig -o /boot/grub/grub.cfg
```

如果输出中检测到 Windows Boot Manager，说明 GRUB 找到了 Windows 启动环境。

如果没有检测到 Windows：
1. 确认 Windows EFI 分区确实挂载在 `/efi`。
2. 检查 `/efi/EFI/Microsoft/Boot/bootmgfw.efi` 是否存在。
3. 确认 `GRUB_DISABLE_OS_PROBER=false` 已生效。
4. 重新运行 `os-prober` 和 `grub-mkconfig`。
5. 即使 GRUB 菜单没有 Windows 项，也可在 UEFI 启动菜单选择 Windows Boot Manager。不要删除 Windows 启动文件。

### 15.4 检查生成的 GRUB 配置

```bash
grep -E "menuentry|Windows|KREAARCH" /boot/grub/grub.cfg
```

---

## 16. 安装 KDE Plasma 桌面环境

**执行环境：Arch chroot。**

此前你的条件是 KDE 尚未安装。现在安装完整 Plasma 桌面和常用 KDE 应用：

```bash
pacman -S --needed plasma-meta konsole dolphin kate ark firefox xorg-xwayland
```

说明：
- `plasma-meta`：KDE Plasma 元软件包，安装 Plasma 桌面组件。
- `konsole`：KDE 终端。
- `dolphin`：文件管理器。
- `kate`：文本编辑器。
- `ark`：压缩文件管理器。
- `firefox`：浏览器。
- `xorg-xwayland`：为 Wayland 桌面运行 X11 应用提供兼容层。

当前 Arch Plasma 提供 Plasma Login Manager。由于 `plasma-meta` 会安装其所需组件，启用：

```bash
systemctl enable plasmalogin.service
```

只启用一个显示管理器。如果你决定改用 SDDM，则安装 `sddm` 并启用 `sddm.service`，不要同时启用两个登录管理器。

---

## 17. 为 Radeon 780M 安装和验证图形栈

机械革命无界 14X 使用 AMD Ryzen 7 8845HS 集成的 Radeon 780M（RDNA 3）。不需要安装 NVIDIA 驱动。

确认以下包存在：

```bash
pacman -S --needed mesa vulkan-radeon libva-mesa-driver mesa-vdpau vulkan-tools libva-utils mesa-utils
```

如果以后需要运行 32 位游戏或 Steam，再启用 multilib 并安装相应的 32 位 Mesa/Vulkan 包；本次基础桌面安装不要求开启 multilib。

---

## 18. 配置 ZRAM（24 GB 内存建议）

本机有 24 GB 内存，若不需要休眠到磁盘，可先使用 ZRAM，不必为 Swap 预留固定磁盘分区。

安装：

```bash
pacman -S --needed zram-generator
```

创建配置：

```bash
mkdir -p /etc/systemd
cat > /etc/systemd/zram-generator.conf <<'EOF'
[zram0]
zram-size = ram / 2
compression-algorithm = zstd
swap-priority = 100
EOF
```

该设置将 ZRAM 逻辑容量设为物理内存的一半。ZRAM 是压缩内存交换设备，不等同于休眠文件。**本指南不配置休眠到磁盘**；若以后需要休眠，必须另外配置可恢复的磁盘 Swap 和 resume 参数，并验证 Btrfs 限制。

---

## 19. 生成最终配置并准备首次启动

**执行环境：Arch chroot。**

检查 fstab：

```bash
cat /etc/fstab
```

检查关键包：

```bash
pacman -Q linux linux-firmware amd-ucode grub networkmanager plasma-meta
```

检查服务是否已设置开机启动：

```bash
systemctl is-enabled NetworkManager
systemctl is-enabled bluetooth
systemctl is-enabled power-profiles-daemon
systemctl is-enabled plasmalogin
```

如果没有报错，退出 chroot：

```bash
exit
```

回到 Live 环境后卸载目标系统：

```bash
umount -R /mnt
```

重启：

```bash
reboot
```

电脑开始重启时拔掉安装 U 盘。若固件没有自动进入 GRUB，打开启动菜单，选择 KREAARCH/Arch Linux；Windows 仍可从 Windows Boot Manager 启动。

---

## 20. 首次启动和 KDE 登录

GRUB 菜单出现后选择 Arch Linux。第一次启动可能需要等待服务初始化。

在登录 TTY 中使用：
- 用户名：`krea`（如果你创建时使用了其他用户名，就输入自己的用户名）
- 密码：创建普通用户时设置的密码

进入 KDE 登录界面后选择 Plasma（Wayland）会话并登录。

### 20.1 首次联网

打开 Konsole：

```bash
nmcli device status
nmtui
```

在 nmtui 中选择 Activate a connection，选中 Wi-Fi 并输入密码。连接后检查：

```bash
ping -c 3 archlinux.org
ip route
```

### 20.2 更新系统

```bash
sudo pacman -Syu
```

Arch Linux 不支持部分升级。不要单独执行 `pacman -Sy` 后就安装某个包。

---

## 21. KDE 简体中文、字体和中文输入法

### 21.1 安装常用字体

```bash
sudo pacman -S --needed noto-fonts noto-fonts-cjk noto-fonts-emoji ttf-jetbrains-mono-nerd
```

### 21.2 设置 KDE 中文界面

打开“系统设置” → “区域与语言（Region & Language）” → 语言，添加简体中文并调整优先级。注销后重新登录。

如果中文语言未显示，确认此前已在 `/etc/locale.gen` 启用 `zh_CN.UTF-8 UTF-8` 并运行过 `locale-gen`。

### 21.3 可选：Fcitx5 中文输入法

```bash
sudo pacman -S --needed fcitx5-im fcitx5-chinese-addons fcitx5-configtool
```

在 KDE 的输入法设置中选择 Fcitx 5，添加拼音或 Rime 输入方案，注销并重新登录后测试。

---

## 22. 本机硬件验证

### 22.1 CPU、内存和磁盘

```bash
lscpu
free -h
lsblk -f
df -h
```

### 22.2 显卡和驱动

```bash
lspci -nnk | grep -A4 -Ei 'VGA|Display'
glxinfo -B
vulkaninfo --summary
vainfo
```

预期显卡信息能识别 AMD Radeon 780M，OpenGL/Vulkan 渲染器应为 AMD/Mesa，而不是软件渲染器。若命令不存在，检查对应诊断包是否安装。

### 22.3 RTL8852BE 无线网卡

```bash
lspci -nnk | grep -A4 -i network
ip -brief link
rfkill list
journalctl -b -k | grep -Ei 'rtw89|8852|firmware'
```

RTL8852BE 属于 rtw89 系列支持范围。优先使用内核自带驱动和官方固件，不要一开始就安装第三方 DKMS 驱动。

如果连接不稳定，先收集日志并确认驱动确实是 rtw89，再参考 ArchWiki 的 RTW89 故障排查选项。只有在确认是 ASPM/省电相关问题后，才考虑单独创建 modprobe 配置并逐项测试；不要直接套用不匹配设备的参数。

### 22.4 RTL8125 有线网卡

```bash
lspci -nnk | grep -A4 -i ethernet
ethtool <有线网卡接口名>
```

先观察内核当前绑定的驱动和链路协商情况。不要在没有故障证据时安装 AUR 的替代驱动。

### 22.5 蓝牙

```bash
systemctl status bluetooth
rfkill list
bluetoothctl list
```

确认服务运行、无线开关未屏蔽，并在 KDE 蓝牙设置中配对设备。

### 22.6 ZRAM

```bash
swapon --show
zramctl
systemctl status systemd-zram-setup@zram0.service
```

如果没有出现 zram0，查看 `journalctl -b` 中 zram-generator 的报错。

### 22.7 系统失败服务

```bash
systemctl --failed
journalctl -b -p warning
```

---

## 23. Windows 与 Arch 双系统验收

逐项完成后再认为安装成功：

- [ ] Windows 可以从 GRUB 或 UEFI 启动菜单启动。
- [ ] Arch Linux 可以从 GRUB 启动。
- [ ] Windows 原有 NTFS 分区和个人文件仍完整。
- [ ] Windows EFI 的 `EFI/Microsoft` 目录仍存在。
- [ ] `/efi` 已正确挂载，重启后仍自动挂载。
- [ ] KDE Plasma 可以正常登录。
- [ ] Radeon 780M 使用 Mesa/RADV，而不是 llvmpipe 软件渲染。
- [ ] Wi-Fi、蓝牙、有线网卡可用。
- [ ] 声音、亮度调节、触控板、睡眠唤醒经过测试。
- [ ] 已建立独立于本机 SSD 的数据备份。

---

## 24. 安装过程中常见问题

### A. 安装器看不到 Wi-Fi

先用 `lspci -nnk` 确认无线网卡是否被识别，再检查 `dmesg` 固件错误。尝试 USB 网络共享或有线网络完成安装。不要安装来源不明的驱动脚本。

### B. pacstrap 下载速度很慢

检查网络和镜像列表：

```bash
ping -c 3 archlinux.org
cat /etc/pacman.d/mirrorlist
```

优先使用官方镜像列表中可正常访问的 HTTPS 镜像。镜像调整后再重试 pacstrap。

### C. grub-install 提示找不到 EFI 目录

```bash
findmnt /efi
lsblk -f
```

确认 ESP 已挂载在 `/efi`，并且当前是在 UEFI 模式启动。不要通过格式化 EFI 分区解决挂载问题。

### D. GRUB 菜单没有 Windows

```bash
find /efi/EFI -maxdepth 3 -iname 'bootmgfw.efi'
grep GRUB_DISABLE_OS_PROBER /etc/default/grub
os-prober
grub-mkconfig -o /boot/grub/grub.cfg
```

如果仍然未检测到，使用固件启动菜单中的 Windows Boot Manager。不要删除或重建 Microsoft EFI 文件夹。

### E. 重启后直接进入 Windows

进入固件启动菜单，选择 KREAARCH/GRUB。若没有启动项，使用 Arch U 盘重新启动，检查 ESP 是否仍有 `EFI/KREAARCH` 文件，再按 GRUB 官方文档修复。不要重建 GPT 或格式化 ESP。

### F. KDE 黑屏或登录循环

切换到 TTY（通常 Ctrl+Alt+F3），登录后查看：

```bash
systemctl status plasmalogin
journalctl -b -u plasmalogin
journalctl -b -p err
```

先更新完整系统并确认 AMD Mesa 包完整，再排查会话日志。不要同时安装多个显示管理器。

### G. RTL8852BE 连接断开

```bash
lspci -k
journalctl -b -k | grep -Ei 'rtw89|8852|firmware|aspm'
```

先确定模块、固件和内核版本。参考 [ArchWiki Wireless configuration - RTW89](https://wiki.archlinux.org/title/Network_configuration/Wireless#RTW89) 逐项测试。

---

## 25. 后续维护

### 系统升级

```bash
sudo pacman -Syu
```

### 清理孤立包（先查看）

```bash
pacman -Qtdq
```

确认输出后再决定是否清理，不要直接自动删除未知依赖。

### 查看启动日志

```bash
journalctl -b -p warning
systemctl --failed
```

### 备份

Btrfs 快照适合快速回滚系统状态，但不能替代外置硬盘或异机备份。Windows 个人文件、Arch 的 `/home`、Docker 数据和邮件数据都要有独立备份。

---

## 参考资料

- [Arch Linux 官方安装指南](https://wiki.archlinux.org/title/Installation_guide)
- [ArchWiki GRUB](https://wiki.archlinux.org/title/GRUB)
- [ArchWiki Btrfs](https://wiki.archlinux.org/title/Btrfs)
- [ArchWiki KDE](https://wiki.archlinux.org/title/KDE)
- [ArchWiki Wireless configuration / RTW89](https://wiki.archlinux.org/title/Network_configuration/Wireless#RTW89)
- [SHORiN-KiWATA/Shorin-ArchLinux-Guide](https://github.com/SHORiN-KiWATA/Shorin-ArchLinux-Guide)

本指南根据上述公开资料重新组织，并针对 kreaArchlinux 的硬件和 Windows 双系统约束编写；具体设备分区号和安装结果必须以本机核验为准。
