# 架构

本仓库维护 Lenovo Legion Y700 2025（TB321FU / SM8650）的 NixOS 26.11 配置。它由两层 flake 组成：

- 根 [flake.nix](../../flake.nix) 是**设备模块库**：只锁定平板内核需要的 `nixpkgs`，导出最小设备模块 `nixosModules.tb321fu`（`default` 为等价别名）。
- [config/flake.nix](../../config/flake.nix) 是**仓库自己的主机配置**：引用根设备 flake，并引入 `nixpkgs-unstable`、`nix-flatpak`、`qtengine`，定义完整 `nixosConfigurations.tb321fu`、精简 `nixosConfigurations.tb321fuMinimal` 和对应 `images.*`。

根 flake 不引用配置 flake，也不引用 flatpak、qtengine 等非设备必要的 flake；其他 NixOS 配置可以只引用根 flake 获得 TB321FU 设备支持。

## 目录

```text
.
├── flake.nix                 # 根设备模块 flake
├── base.nix                  # 设备层导入清单
├── hardware-configuration.nix
├── README.md / AGENTS.md     # 用户和 AI 入口
├── config/                   # 主机配置 flake、配置入口和三个值文件
├── modules/                  # 启动链、硬件和各功能实现
├── home/                     # 类 Stow 点文件布局；Nix 不部署
├── pkgs/                     # 内核、固件和应用包
├── resources/                # 静态资源；来源见 reference/resources.md
├── images/                   # boot_a、super、rootfs 镜像构建
├── prebuilt/kernel/          # 预编译内核缓存
├── tools/                    # 构建、检查、镜像脚本
├── docs/                     # 用户、维护、参考文档
├── secrets/、private/        # 私有材料，不提交
└── LICENSE*、THIRD_PARTY_NOTICES*、PROPRIETARY*、LICENSES/
```

`config/` 中：

- [config/flake.nix](../../config/flake.nix)：主机配置 flake；输入根 flake、`nixpkgs`（跟随根 flake 的锁定值）、`nixpkgs-unstable`、`nix-flatpak`、`qtengine`。
- [config/configuration.nix](../../config/configuration.nix)：完整主机配置入口，导入功能模块和三个值文件。
- [config/minimal.nix](../../config/minimal.nix)：精简入口，只启用 TTY、NetworkManager 和 SSH。
- [config/system.nix](../../config/system.nix)、[config/desktop.nix](../../config/desktop.nix)、[config/apps.nix](../../config/apps.nix)：系统、桌面和应用配置值。
- [config/flake.lock](../../config/flake.lock)：主机配置 flake 的锁文件。

根 `flake.nix` 与 config 的 `nixpkgs` 跟随关系是有意设置的：根 flake 的 `nixpkgs` 锁定内核构建输入，config 主机使用同一个 nixpkgs，避免设备内核与预编译缓存失配。

## 设备层

[base.nix](../../base.nix) 通过 [hardware-configuration.nix](../../hardware-configuration.nix) 导入：

- `modules/hardware/tb321fu-hardware.nix`：固件、图形、蓝牙和设备硬件。
- `modules/system/tb321fu-btrfs.nix`：Btrfs 子卷与挂载布局。
- `modules/system/tb321fu-boot-slot.nix`：标记 Qualcomm A/B 启动槽成功。
- `modules/system/prebuilt-kernel.nix`：注册签名预编译内核 substituter。
- `modules/system/tb321fu-reboot.nix`：启动菜单重启到 fastboot/EDL。
- `modules/hardware/tb321fu-audio.nix`、`tb321fu-camera.nix`、`tb321fu-sensors.nix`、`tb321fu-gpu-devfreq.nix`。

这些模块的 `tb321fu.*.enable` 选项默认 `true`；没有平板就无法使用的模块才会进入根 flake。内核通过模块参数 `tbKernel` 注入，由根 flake 用 x86_64 交叉工具链构建 `pkgs/kernel`。

## boot_a 与启动链

```text
Qualcomm ABL → boot_a U-Boot → super → systemd-boot
→ Linux Image + initramfs + DTB → NixOS
```

- `boot_a` 上的 U-Boot 必须保留；标准 NixOS 安装流程不能替换这一段。
- `super` 是 4K-sector FAT32，挂载为 `/boot`，存放 systemd-boot、内核、initrd 和 DTB。
- systemd-boot 由 NixOS 生成；启动条目使用 raw 文件，不使用 UKI。
- 根文件系统是 `userdata` 上的 Btrfs，包含 `root`、`nix`、`persistent`、`home-root` 和 `home-persist` 子卷。
- A/B 槽由 ABL 管理，`tb321fu-boot-slot.nix` 负责标记当前槽成功。
- 电源/启动控制详见 [工具与构建](build.md)；启动控制台和日志设置见下文。

## 配置分层

- 设备层：[base.nix](../../base.nix) 和根 flake；不包含桌面、应用、主用户等可选功能。
- 主机层：[config/configuration.nix](../../config/configuration.nix) 导入主用户、UMBRIEL、会话、mouselook、Noctalia 锁屏键盘插件、Denial、Droidloom、Denial 应用和 Steam 等功能模块，以及三个值文件；桌面独立键盘由 `config/desktop.nix` 安装；[config/minimal.nix](../../config/minimal.nix) 是不导入这些模块的精简主机。
- 值文件：`config/system.nix`、`config/desktop.nix`、`config/apps.nix`；只放启用开关和需要修改的值。
- 模块实现：[modules/](../../modules/) 放启动链、硬件和各功能实现；不要把实现塞进 `config/`。
- 官方 NixOS 选项默认值不重写；需要修改的值才写进 `config/`。

## 镜像与内核

- [images/](../../images/) 负责 `boot.img`、`super.img`、`rootfs.img`；镜像输出不提交，放在 `images/out/`。
- 镜像构建使用 `tools/nix-aarch64.sh` 和私有 chroot store，不需要宿主机全局 binfmt。
- [config/flake.nix](../../config/flake.nix) 的 `images.tb321fu` 和 `images.tb321fuMinimal` 是镜像入口；`tools/build-image.sh` 使用 config flake。两个 rootfs 都把完整仓库放在 `/etc/nixos`。
- 预编译内核缓存位于 [prebuilt/kernel/](../../prebuilt/kernel/)，由 `modules/system/prebuilt-kernel.nix` 作为本地 substituter 注册；包含内核 `out` 与 `modules`，不含 `dev`、initrd 构建输入或其他自建包。
- 当前内核 7.4 启用 BTF、sched_ext、Lenovo Sys-Temp/Thermal Control，系统默认运行 `scx_loader`（`scx_lavd`）。维护细节见[内核与预编译缓存](kernel.md) 和[经验记录](experience.md)。
- 内核补丁和上游来源见[7.4 补丁](kernel-patches-7.4.md)、[7.3.9 旧补丁](kernel-patches-7.3.9.md)、[7.2.6 旧补丁](kernel-patches-7.2.6.md) 和[资源来源](../reference/resources.md)。

## 包与资源

- 独立软件包定义放 `pkgs/`；只给某个模块当依赖的包放对应模块目录。规则见[包与资源](packages.md)。
- 固件、GUF296 传感器/触觉源码、Droidloom/Denial/Denial 应用包在构建时获取；相机栈使用 `modules/hardware/tb321fu-camera-package/` 中的本地补丁覆盖 Nixpkgs 的 libcamera/PipeWire/WirePlumber。当前版本与哈希记录在[资源来源与校验值](../reference/resources.md)。
- 不提交 `*.pkg.tar.zst`，不使用 Git LFS；仅 `prebuilt/kernel/` 是预编译缓存。

## 启动控制台和日志

- 内核早期日志使用 fbcon：默认 DRM client 为 `fbdev`、`console=tty1`、`systemd.show_status=1`；不启用 `drm_log` 或 `services.kmscon`。
- 系统日志使用 NixOS 默认设置；不要恢复自定义的 `systemd.show_status`、`rd.systemd.show_status`、`log_buf_len`、`consoleblank` 等启动参数。

## 维护边界

- 不把个人 Wi-Fi 信息、密钥或登录凭据提交进仓库；见[私有材料](private.md)。
- 不为了让构建通过而删除功能或修改内核固定输入。
- 启动链、内核缓存、镜像和包来源的改动必须给出实际求值或构建验证结果。
- AI 安装步骤见 [AGENTS.md](../../AGENTS.md) 和[AI 安装](../user/ai-install.md)；用户安装步骤见[安装](../user/install.md)。
- 文档总索引见 [docs/README.md](../README.md)。
