# 配置

## 配置 flake

[config/flake.nix](../../config/flake.nix) 是仓库自己的主机配置 flake：引用根设备 flake，并引入 `nixpkgs`、`nixpkgs-unstable`、`nix-flatpak`、`qtengine`。完整主机入口是 [config/configuration.nix](../../config/configuration.nix)，它导入功能模块以及三个值文件；[config/minimal.nix](../../config/minimal.nix) 是只启用 TTY、NetworkManager 和 SSH 的精简入口。

[config/system.nix](../../config/system.nix)、[config/desktop.nix](../../config/desktop.nix)、[config/apps.nix](../../config/apps.nix) 是配置值文件；模块实现仍在 `modules/`。不要把实现写进这三个文件。

## 配置特色与边界

- **设备专用镜像**：不是通用 NixOS 安装器；启动链是 ABL → `boot_a` U-Boot → `super` 上的 systemd-boot → raw 内核/initrd/DTB。`nixos-rebuild switch` 不更新 `boot_a`；改动启动链或镜像布局要走 `images/` 制作并刷写。
- **内核**：预编译 Linux 7.4，启用 BTF、sched_ext、Lenovo Sys-Temp/Thermal Control；默认运行 `scx_loader`，调度器为 `scx_lavd`。维护细节见[内核](../maintainer/kernel.md) 和[经验记录](../maintainer/experience.md)。
- **热管理是近似实现**：Sys-Temp 监听主线温区而非原厂 ADC 通道，`thermal_control` 只是接口；没有原厂热策略 HAL，不能声称有完整官方热管理。
- **触控**：只保留手指触摸，不启用 `novatek,pen-support` 和手写笔 MP 测试参数。
- **桌面与应用**：登录由 greetd 的 UMBRIEL greeter 完成（UMBRIEL compositor + 本地补丁的 Noctalia Greeter，触摸键盘由客户端内置），登录后启动 UMBRIEL/Noctalia 会话。登录界面的会话菜单按已安装的 Wayland 会话生成（当前有 Umbriel、Denial），并带电源/重启按钮。另含 Droidloom Android 应用、AntiMicroX、独立屏幕键盘和 Noctalia 锁屏键盘插件；系统相机栈已接入，但画质目前只达到扫码水平，推荐 GNOME Camera，Denial Camera 仍通过 Phonewave 提供且没有 TB321FU 镜头校准。
- **内存**：可见内存约 13.63 GiB，启用 100% MemTotal 的 zram；zram 不会增加物理内存。
- **已知缺口**：官方 ADC 热区/热策略未移植，NFC 未接入，官方传感器栈未完成；GUF296 传感器数据和触觉固件仍受其上游许可约束。更多内容见[限制](../user/limitations.md)。

## flake 与配置层

- 根 [flake.nix](../../flake.nix)：最小设备模块，不含 `config/`、桌面、应用和 flatpak/qtengine。
- config flake：主机配置、功能模块、三个值文件、镜像入口。
- 配置值修改见[定制](../user/customize.md)；模块清单和选项见[模块清单](modules.md)；两层 flake 的输入输出见[flake](flake.md)。

`config/flake.nix` 的 `nixpkgs` 跟随根 flake 的 `tb321fu/nixpkgs`；这保证内核 derivation 和预编译缓存与主机配置使用同一 nixpkgs。不要在更新主机 nixpkgs 时忘了同步内核缓存。
