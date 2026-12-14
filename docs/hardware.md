# 硬件清单与适配记录

## 已知硬件

| 组件 | 用户提供的规格 | 本机核验 |
|---|---|---|
| 机型 | 机械革命无界 14X | 待补充 DMI 信息 |
| CPU | AMD Ryzen 7 8845HS，Phoenix，4 nm，8C/16T，最高 5.1 GHz | 待核验 |
| GPU | AMD Radeon 780M，RDNA 3，12 CU，共享内存 | 待核验 PCI ID |
| 内存 | 24 GB（12 GB × 2）DDR5-5600 | 待核验实际频率 |
| SSD | 1 TB NVMe，M.2 2280，PCIe 4.0 | 待核验型号与分区 |
| Wi-Fi | Realtek RTL8852BE，Wi-Fi 6，2.4/5 GHz | 待核验驱动/固件 |
| Ethernet | Realtek RTL8125，2.5GbE | 待核验驱动 |
| Bluetooth | 5.2，与无线模块集成 | 待核验 |

## 本机采集命令

~~~bash
lscpu
lspci -nnk
lsusb
free -h
lsblk -o NAME,SIZE,TYPE,FSTYPE,MODEL,MOUNTPOINTS
sudo dmidecode -t system -t bios
~~~

上述输出可能包含设备标识、序列号或磁盘布局。公开 Issue 前请先检查并删除敏感字段。

## 驱动方向

- AMD Radeon 780M：优先使用 Arch 官方内核、Mesa 和 Linux firmware 软件包；不要安装 NVIDIA 驱动。
- Realtek RTL8852BE：先检查内核是否绑定对应驱动，再核对 linux-firmware；不要在未确认内核状态前叠加多个 DKMS 驱动。
- Realtek RTL8125：先检查内核模块绑定情况和链路协商速率。
- Bluetooth：确认 BlueZ 服务、rfkill 状态和固件日志。

## 验证记录模板

| 日期 | 内核 | Mesa | Wi-Fi | 有线网络 | 蓝牙 | 备注 |
|---|---|---|---|---|---|---|
| 待填写 | 待填写 | 待填写 | 待验证 | 待验证 | 待验证 | 尚无完整实测记录 |
