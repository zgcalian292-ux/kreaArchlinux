# 机械革命无界 14X 硬件清单与 Arch Linux 适配

## 设备规格（用户提供）

| 部件 | 规格 |
|---|---|
| 机型 | 机械革命无界 14X |
| CPU | AMD Ryzen 7 8845HS，Phoenix，4 nm，8 核 16 线程，最高 5.1 GHz |
| 核显 | AMD Radeon 780M，RDNA 3，12 CU，最高 2.7 GHz，共享系统内存 |
| 内存 | 24 GB（12 GB × 2）DDR5-5600 |
| SSD | 1 TB NVMe，M.2 2280，PCIe 4.0 |
| Wi-Fi | Realtek RTL8852BE，Wi-Fi 6，双频 2.4/5 GHz |
| 有线网卡 | Realtek RTL8125，2.5GbE |
| 蓝牙 | Bluetooth 5.2，与无线网卡集成 |

以上来自用户提供的设备配置截图，尚未代表 Linux 实测结果。

## 驱动适配方向

### AMD Ryzen 7 8845HS

- 使用标准 Arch `linux` 内核。
- 安装 `amd-ucode`。
- 使用内核自带 AMD CPU 电源管理和调度支持。
- 不需要额外安装 AMD CPU 闭源驱动。

### AMD Radeon 780M

- 内核驱动：amdgpu。
- OpenGL：Mesa。
- Vulkan：RADV（`vulkan-radeon`）。
- 视频加速：Mesa VA-API 支持。
- 不安装 NVIDIA 驱动。
- 可用 `glxinfo -B`、`vulkaninfo --summary`、`vainfo` 验证。

### Realtek RTL8852BE

- 对应内核驱动属于 rtw89 系列。
- 先用 `lspci -nnk` 确认实际绑定模块。
- 优先使用官方内核和官方固件；Arch 的 `linux-firmware` 默认元包包含 `linux-firmware-realtek`，其中提供 rtw89 固件文件。
- 不要在未确认模块状态前叠加 AUR/DKMS 驱动。
- 不稳定时收集内核日志，再按 ArchWiki RTW89 章节逐项排查。

### Realtek RTL8125

- 先检查内核自带驱动绑定及协商速率。
- 没有故障证据时不安装替代驱动。
- 通过 `lspci -nnk`、`ip link` 和 `ethtool` 检查。

### Bluetooth 5.2

- 使用 BlueZ。
- 安装 `bluez`、`bluez-utils`，启用 `bluetooth.service`。
- 用 `bluetoothctl list` 验证控制器。

## 本机采集命令

~~~bash
lscpu
lspci -nnk
lsusb
free -h
lsblk -o NAME,SIZE,TYPE,FSTYPE,MODEL,MOUNTPOINTS
sudo dmidecode -t system -t bios
~~~

公开输出前请移除序列号、UUID、网络标识和其他隐私信息。

## 验证记录

| 日期 | 内核 | Mesa | Wi-Fi | Ethernet | Bluetooth | 备注 |
|---|---|---|---|---|---|---|
| 待填写 | 待填写 | 待填写 | 待验证 | 待验证 | 待验证 | 等待本机实测 |
