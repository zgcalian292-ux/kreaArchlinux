# 项目状态

最后更新：2026-12-16

## 已知设备信息

- 设备：机械革命无界 14X。
- CPU：AMD Ryzen 7 8845HS。
- GPU：AMD Radeon 780M（集成显卡）。
- 内存：24 GB DDR5-5600（12 GB × 2）。
- SSD：1 TB NVMe PCIe 4.0。
- 无线：Realtek RTL8852BE Wi-Fi 6。
- 有线：Realtek RTL8125 2.5GbE。
- 蓝牙：Bluetooth 5.2。
- 目标：Windows + Arch Linux 双系统，KDE Plasma 桌面。

## 安装路线

主安装文档已按用户实际参考的 [SHORiN-KiWATA/Shorin-ArchLinux-Guide《安装ArchLinux》](https://github.com/SHORiN-KiWATA/Shorin-ArchLinux-Guide/blob/main/wiki/archlinux/%E5%AE%89%E8%A3%85ArchLinux.md) 重新整理，覆盖：

- UEFI/GPT 与 Live 环境检查。
- Windows 压缩卷和未分配空间保护。
- 优先创建独立 512 MiB Arch ESP 并挂载到 `/efi`。
- Btrfs `@`、`@home` 子卷。
- pacstrap、fstab、arch-chroot。
- GRUB、os-prober、NetworkManager。
- 24 GB 内存设备的 ZRAM 方案。
- KDE Plasma 与硬件适配作为后续阶段。

共享 Windows ESP 是备选路径；不得格式化 Windows ESP，也不得在共享 ESP 上盲目写入通用回退启动文件。

## 2026-12-16 文档复核记录

已对照当前 Arch Linux 官方安装文档、GRUB 文档、Btrfs 文档、ZRAM 文档及 Arch 软件包信息，修订以下内容：

- 增加 `dosfstools`，并明确 `linux-firmware` 元包包含 Realtek 固件子包。
- 明确 ESP 挂载点为 `/efi`，`/boot` 留在 Btrfs 根子卷内，保持 GRUB 方案前后一致。
- 修正独立 ESP 下 Windows Boot Manager 不在 Arch ESP 的检测步骤：要求 Windows 原 ESP 可访问，提供只读临时挂载和手动 UEFI 链式启动项备用方案；共享 ESP 不重复挂载。
- 补充 initramfs 文件验收与 ZRAM 首次启动检查。
- KDE 音频组件增加 `pipewire-audio`。
- 故障排查与准备清单同步更新。

本次属于静态文档审查与官方资料核对，**没有在这台电脑上执行分区、格式化、安装、重启或双系统启动测试**。因此项目不能标记为“已实机验证”或承诺无条件完美部署。

## 尚待本机验证

本仓库文档根据用户提供的设备信息与参考安装路线编写，以下项目尚未由本机命令输出确认：

- 实际 GPT 分区布局、Windows ESP 与 Arch ESP 的设备号。
- 当前 Arch ESP 是独立分区还是与 Windows 共享。
- 实际 Btrfs 子卷和挂载选项。
- BIOS/UEFI 版本和 Secure Boot 状态。
- 内核版本、PCI ID、固件与驱动绑定。
- KDE Plasma 是否已安装并能正常登录。
- Wi-Fi、蓝牙、休眠唤醒、音频和触控板。
- ZRAM 是否实际启用。

## 发布说明

本仓库当前发布的是安装指南和核验清单，不代表所有硬件项目均已完成实测。请在提供脱敏的本机检查结果后，再把实际分区与驱动状态写入验证记录。
