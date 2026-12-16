# kreaArchlinux：KDE Plasma 安装与初始配置

适用设备：机械革命无界 14X，AMD Ryzen 7 8845HS、Radeon 780M、24 GB DDR5-5600。此章节假设 Arch 基础系统已安装，网络可用，并已创建具有 sudo 权限的普通用户。

## 1. 完整更新系统

~~~bash
sudo pacman -Syu
~~~

Arch Linux 不支持部分升级。不要单独执行 `pacman -Sy` 后安装新包。

## 2. 安装 KDE Plasma

~~~bash
sudo pacman -S --needed plasma-meta konsole dolphin kate ark firefox xorg-xwayland
~~~

`plasma-meta` 安装完整 Plasma 桌面组件。当前 Plasma 版本提供 Plasma Login Manager；启用它：

~~~bash
sudo systemctl enable plasmalogin.service
~~~

重启后进入登录管理器：

~~~bash
sudo reboot
~~~

在登录界面选择普通用户，桌面会话优先选择 Plasma (Wayland)。

**显示管理器只能启用一个。** 如果希望使用 SDDM，则安装 `sddm` 并启用 `sddm.service`，不要同时启用 SDDM 和 Plasma Login Manager。

## 3. AMD Radeon 780M 图形栈

Radeon 780M 是 RDNA 3 集成显卡，使用内核 amdgpu 与 Mesa/RADV 开源图形栈。无需 NVIDIA 驱动。

~~~bash
sudo pacman -S --needed mesa vulkan-radeon libva-mesa-driver mesa-vdpau vulkan-tools libva-utils mesa-utils
~~~

重启后验证：

~~~bash
lspci -nnk | grep -A4 -Ei 'VGA|Display'
glxinfo -B
vulkaninfo --summary
vainfo
~~~

如果 `glxinfo` 或 `vulkaninfo` 不存在，检查 `mesa-utils`、`vulkan-tools` 是否安装。若 OpenGL renderer 显示 llvmpipe，说明当前可能使用软件渲染，需要进一步检查内核驱动和 Mesa 日志。

不建议为 Radeon 780M 安装来源不明的闭源驱动或 NVIDIA 驱动。

## 4. Realtek RTL8852BE Wi-Fi 6

RTL8852BE 属于 rtw89 驱动支持的设备系列。先检查：

~~~bash
lspci -nnk | grep -A4 -i network
ip -brief link
rfkill list
journalctl -b -k | grep -Ei 'rtw89|8852|firmware'
~~~

优先使用官方内核驱动和官方固件。不要一开始就从 AUR 安装多个 DKMS 驱动。

如果无线连接反复掉线，先确认实际模块、内核版本和日志，再参考 [ArchWiki RTW89](https://wiki.archlinux.org/title/Network_configuration/Wireless#RTW89) 排查。禁用 ASPM 或省电参数属于故障诊断步骤，不是所有 RTL8852BE 设备都必须设置。

## 5. Realtek RTL8125 有线网卡

~~~bash
lspci -nnk | grep -A4 -i ethernet
ip -brief link
~~~

先观察内核绑定的驱动和链路速率。内核自带驱动正常工作时不需要额外安装第三方驱动。

## 6. 蓝牙

~~~bash
sudo pacman -S --needed bluez bluez-utils
sudo systemctl enable --now bluetooth.service
bluetoothctl list
~~~

如果蓝牙设备未出现，检查 `rfkill list` 和 `journalctl -b -u bluetooth`。

## 7. 音频

~~~bash
sudo pacman -S --needed pipewire pipewire-audio pipewire-alsa pipewire-pulse wireplumber sof-firmware alsa-ucm-conf
~~~

用户会话启动后检查：

~~~bash
systemctl --user status pipewire pipewire-pulse wireplumber
wpctl status
~~~

`pipewire-audio` 提供 PipeWire 音频处理支持；`pipewire-alsa` 和 `pipewire-pulse` 分别提供 ALSA 与 PulseAudio 兼容层。PipeWire 通常由用户会话自动启动，不需要把用户服务错误地作为系统级服务启用。

## 8. 性能模式

~~~bash
sudo pacman -S --needed power-profiles-daemon
sudo systemctl enable --now power-profiles-daemon.service
powerprofilesctl
~~~

KDE 电源设置可切换性能、平衡和省电模式。先使用系统自带电源管理，不建议同时启用多个相互冲突的调频/省电守护程序。

## 9. 中文字体和输入法

~~~bash
sudo pacman -S --needed noto-fonts noto-fonts-cjk noto-fonts-emoji ttf-jetbrains-mono-nerd
~~~

在“系统设置 → 区域与语言”中添加简体中文并注销重新登录。

可选安装 Fcitx5：

~~~bash
sudo pacman -S --needed fcitx5-im fcitx5-chinese-addons fcitx5-configtool
~~~

在 KDE 输入法设置中选 Fcitx 5 并添加中文输入方案。

## 10. 常见验证命令

~~~bash
uname -r
lscpu
free -h
lsblk -f
systemctl --failed
journalctl -b -p warning
~~~

图形：

~~~bash
glxinfo -B
vulkaninfo --summary
vainfo
~~~

无线：

~~~bash
nmcli device status
rfkill list
journalctl -b -k | grep -Ei 'rtw89|8852|firmware'
~~~

---

## 参考资料

- [ArchWiki KDE](https://wiki.archlinux.org/title/KDE)
- [ArchWiki AMDGPU](https://wiki.archlinux.org/title/AMDGPU)
- [ArchWiki Wireless configuration / RTW89](https://wiki.archlinux.org/title/Network_configuration/Wireless#RTW89)
