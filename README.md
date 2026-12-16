# kreaArchlinux

**机械革命无界 14X 上的 Arch Linux 双系统部署与维护记录。**

本仓库记录目标硬件、Windows + Arch Linux 双系统规划、安装检查、KDE Plasma、AMD Radeon 780M、Realtek 网络设备以及日常维护方法。文档区分了**已知硬件信息、计划配置和待验证事项**，不会把尚未实测的配置写成成功结论。

## 设备概况

| 项目 | 配置 |
|---|---|
| 设备 | 机械革命无界 14X |
| CPU | AMD Ryzen 7 8845HS，8 核 16 线程 |
| 核显 | AMD Radeon 780M，RDNA 3，12 CU |
| 内存 | 24 GB（12 GB × 2）DDR5-5600 |
| SSD | 1 TB NVMe，PCIe 4.0 |
| 无线网卡 | Realtek RTL8852BE，Wi-Fi 6 |
| 有线网卡 | Realtek RTL8125，2.5GbE |
| 蓝牙 | Bluetooth 5.2（与无线模块集成） |
| 目标系统 | Arch Linux + Windows 双系统 |
| 目标桌面 | KDE Plasma |

> 以上硬件规格来自设备资料和用户提供的信息；具体 PCI ID、固件版本、BIOS 选项及驱动运行状态仍应在本机核验。

## 文档导航

- [安装前准备清单](docs/preparation.md)
- [硬件清单与适配](docs/hardware.md)
- [Windows + Arch 双系统分区规划](docs/dual-boot.md)
- [完整手动安装教程：依据 Shorin 安装路线](docs/installation.md)
- [KDE Plasma、AMD 核显与网络配置](docs/kde-plasma.md)
- [安装与启动故障排查](docs/troubleshooting.md)
- [维护与故障排查](docs/maintenance.md)
- [项目状态与验证记录](PROJECT_STATUS.md)
- [kreaCloud 私有云子项目](kreaCloud/README.md)

## 安装路线说明

主安装流程参考 [SHORiN-KiWATA/Shorin-ArchLinux-Guide](https://github.com/SHORiN-KiWATA/Shorin-ArchLinux-Guide) 的手动安装路线：UEFI/GPT、独立 ESP 挂载到 `/efi`、Btrfs 的 `@` 与 `@home` 子卷、GRUB、ZRAM 和 NetworkManager。针对本机已有 Windows 和个人文件的情况，指南额外加入了 Windows 压缩卷、仅在未分配空间创建新分区、识别 ESP 和格式化前复核等保护步骤。

## 安装文档核验说明

2026-12-16 对主安装流程进行了命令与前后依赖复核，重点补充了 Windows 原 ESP 在 GRUB/os-prober 检测时的可访问性、共享 ESP 与独立 ESP 的分支、当前 PipeWire 音频组件和首次启动验收。该核验是文档与官方资料层面的检查，不代表已在本机重新分区、安装或实测启动；实际磁盘布局和硬件兼容仍须按检查清单验证。

## 重要安全约定

1. Windows 和个人文件所在分区必须保留；安装前先完成独立备份。
2. 不格式化 Windows EFI 分区，不根据示例猜测磁盘设备名。
3. 分区操作前使用 `lsblk -f`、`blkid` 和安装介质确认实际磁盘。
4. 不将密码、令牌、私钥、邮件凭据、数据库转储或个人网络配置提交到 Git。
5. 命令执行前核对设备名、挂载点和目标分区；破坏性操作必须由操作者再次确认。

## 参考资料与许可

本项目是针对上述设备整理的独立实践记录。双系统和 Arch 桌面使用主题参考了 [SHORiN-KiWATA/Shorin-ArchLinux-Guide](https://github.com/SHORiN-KiWATA/Shorin-ArchLinux-Guide)。参考项目采用 CC BY-SA 4.0；本仓库相关文档按 CC BY-SA 4.0 发布，具体见 [LICENSE](LICENSE)。

## 贡献与修订

欢迎提交 Issue 或 Pull Request。请在报告中提供命令、完整错误信息和环境版本；发布前请移除公网 IP、序列号、邮箱凭据及其他敏感信息。
