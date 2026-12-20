# 配置特色与边界

- **设备专用镜像**：不是通用 NixOS 安装器；启动链是 ABL → `boot_a` U-Boot → `super` 上的 systemd-boot → raw 内核/initrd/DTB。`nixos-rebuild switch` 不更新 `boot_a`；改动启动链或镜像布局要走 `images/` 制作并刷写。
- **文件持久化**：见 [README](../README.md#文件持久化impermanence) 的 Mech 风格 impermanence（来自 aohg-nixos）；理解白名单是使用这台设备的前提。
- **内核**：预编译 Linux 7.3.9，启用 BTF、sched_ext、Lenovo Sys-Temp/Thermal Control；默认运行 `scx_loader`，调度器为 `scx_lavd`。维护细节见 `AGENTS.md` 和 `docs/experience.md`。
- **热管理是近似实现**：Sys-Temp 监听主线温区而非原厂 ADC 通道，`thermal_control` 只是接口；没有原厂热策略 HAL，不能声称有完整官方热管理。
- **触控**：只保留手指触摸，不启用 `novatek,pen-support` 和手写笔 MP 测试参数。
- **桌面与应用**：登录由 greetd 的 UMBRIEL greeter 完成（UMBRIEL compositor + 本地补丁的 Noctalia Greeter，触摸键盘由客户端内置），登录后启动 UMBRIEL/Noctalia 会话。登录界面的会话菜单按已安装的 Wayland 会话生成（当前有 Umbriel、Denial），并带电源/重启按钮。另含 Droidloom Android 应用、AntiMicroX 和 Noctalia 触屏键盘；Camera 仍无 TB321FU 镜头校准。
- **内存**：可见内存约 13.63 GiB，启用 100% MemTotal 的 zram；zram 不会增加物理内存。
- **已知缺口**：官方 ADC 热区/热策略未移植，NFC 未接入，官方传感器栈未完成；GUF296 传感器/振动运行时资产仍受其上游许可约束。
