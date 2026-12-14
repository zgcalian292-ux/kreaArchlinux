# 项目状态

最后更新：2026-12-14

## 已知信息

- 设备：机械革命无界 14X。
- CPU：AMD Ryzen 7 8845HS。
- GPU：AMD Radeon 780M（集成显卡）。
- 内存：24 GB DDR5-5600（12 GB × 2）。
- SSD：1 TB NVMe PCIe 4.0。
- 无线：Realtek RTL8852BE Wi-Fi 6。
- 有线：Realtek RTL8125 2.5GbE。
- 蓝牙：Bluetooth 5.2。
- 目标：Windows + Arch Linux 双系统，KDE Plasma 桌面。

## 规划约束

- SSD 已有 Windows 和个人文件，必须保留。
- KDE 在最近一次安装条件说明中为尚未安装。
- 不预设固定分区号、固定 ESP 大小或 Windows 分区容量。

## 尚待本机验证

- BIOS/UEFI 版本和设置。
- GPT 分区布局、BitLocker 状态、ESP 实际位置。
- 内核版本、PCI ID、固件和驱动绑定情况。
- KDE Plasma 是否已安装并能正常登录。
- Wi-Fi、蓝牙、休眠唤醒、音频、触控板。
- 实际 Btrfs 子卷、快照和备份策略。

## 发布说明

本仓库当前提交的是部署指南和核验清单，不代表所有硬件项目均已完成实测。请通过后续验证记录逐项更新状态。
