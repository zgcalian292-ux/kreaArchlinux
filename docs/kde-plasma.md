# KDE Plasma 桌面环境

## 安装状态

此前给出的最新条件是“KDE 尚未安装”。本仓库将 KDE 视为目标桌面环境；是否已在本机完成安装，需要后续用系统命令核验。

## 安装前检查

~~~bash
pacman -Q plasma-desktop plasma-meta sddm 2>/dev/null
systemctl status display-manager
~~~

## 安装 KDE Plasma（尚未安装时）

先完整更新系统，再安装所需桌面组件。下面是一个常见的官方仓库安装起点，组件选择可按使用习惯调整：

~~~bash
sudo pacman -Syu
sudo pacman -S plasma-meta konsole dolphin sddm xorg-xwayland pipewire wireplumber
~~~

启用 SDDM 前，确认没有另一个显示管理器正在使用：

~~~bash
sudo systemctl enable sddm
~~~

如需立即切换图形登录，可在保存工作后重启；不要在远程会话或重要任务进行中盲目切换 display manager。

## AMD 核显

Radeon 780M 使用 Mesa/RADV 等开源图形栈。安装和核验应以 Arch Wiki 与官方仓库当前包名为准：

~~~bash
sudo pacman -S mesa vulkan-radeon libva-mesa-driver mesa-vdpau
vulkaninfo --summary
~~~

若某个可选诊断命令不存在，先安装对应诊断工具，不要据此判断显卡驱动失效。

## 验收

- KDE Plasma 会话能正常登录。
- Wayland/X11 按需选择并测试。
- 屏幕亮度、音量键、触控板手势、睡眠唤醒正常。
- 观察 journalctl -b -p warning 中与图形和电源相关的告警。
