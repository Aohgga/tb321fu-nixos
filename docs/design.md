# 设计说明

## 目标

本仓库维护 Lenovo Legion Y700 2025（TB321FU / SM8650）的 NixOS 26.11 配置，采用标准 NixOS 的 flake + `configuration.nix` / `hardware-configuration.nix` 结构，同时保留设备必需的 `boot_a` U-Boot 启动链。

## 结构

```text
.
├── flake.nix                 # nixosConfigurations.tb321fu 和 images.tb321fu
├── configuration.nix         # 配置入口
├── hardware-configuration.nix
├── config/                   # 具体 NixOS 配置值
├── modules/                  # 启动链、硬件和各功能模块实现
├── home/                     # 类 Stow 包布局的用户点文件（不使用 stow，Nix 不部署）
├── pkgs/                     # 内核、固件和应用包
├── resources/                # 静态资源
├── images/                   # boot_a、super、rootfs 镜像构建
├── prebuilt/kernel/          # 预编译内核缓存
├── tools/                    # 构建、检查、镜像脚本
├── secrets/                  # 私有材料，不提交
└── docs/                     # 设计说明和 bring-up 经验
```

- 根 `flake.nix` 固定 `nixpkgs` 与 `nixpkgs-unstable` 两个输入，输出 `nixosConfigurations.tb321fu` 和 `images.tb321fu`。
- `configuration.nix` 导入 `hardware-configuration.nix`、启动模块和 `config/`。
- `hardware-configuration.nix` 导入 `modules/hardware/tb321fu-hardware.nix` 与 `modules/system/tb321fu-btrfs.nix`。
- `modules/` 放启动链、硬件和各功能实现；`config/` 只放启用开关和需要修改的值。官方选项默认值不重写。
- `images/`、`boot_a` 上的 U-Boot、`super` 分区和 raw 启动条目不属于标准 NixOS 配置；继续保留。

## boot_a 与启动链

设备启动链：

```text
Qualcomm ABL → boot_a U-Boot → super → systemd-boot
→ Linux Image + initramfs + DTB → NixOS
```

- `boot_a` 上的 U-Boot 必须保留；标准 NixOS 安装流程不能替换这一段。
- `super` 是 4K-sector FAT32，挂载为 `/boot`，存放 systemd-boot、内核、initrd 和 DTB。
- systemd-boot 由 NixOS 生成；启动条目使用 raw 文件，不使用 UKI。
- 根文件系统是 `userdata` 上的 Btrfs；`root` 和 `home-root` 每次启动由 initrd 清理，持久数据在 `persistent` 和 `home-persist` 子卷。
- 持久化采用 Mech 风格的 impermanence（方案来自 [aohg-nixos](https://github.com/Aohgga/aohg-nixos) 仓库）：`tb321fu-persistence` 在启动时把 `config/system/persistence/aohg.nix` 中的白名单 bind 到 `/persistent` 和 `/persist-home`。未列入白名单的 `/`、`/home`、`/etc`、`/var`、`/root`、`/tmp` 内容会在重启后丢失；完整白名单和用户注意事项见 [README](../README.md#文件持久化impermanence)。
- `/etc/nixos` 来自 `/persistent/nixos-config`；SSH host keys、`/etc/machine-id` 和 journal 单独持久化。刷写 `rootfs.img` 会清空整个 `userdata`，包括所有持久数据。
- `tb321fu.no-wipe` 和 `tb321fu.no-persistence` 只用于救援，不能作为日常关闭清理/持久化的方式。
- A/B 槽由 ABL 管理，`tb321fu-boot-slot.nix` 负责标记当前槽成功。

## 配置分层

- `config/system/`：`core`（主用户、Nix、环境、overlay）、`locale`、`network`、`boot`、`persistence`、`services`、`xdg-dirs`。
- `config/startup/`：要启用的服务和应用。
- `config/desktop/`：`display`、`input`、`theme`；`home/`：Stow 布局的桌面与应用点文件。
- `config/apps/`：按 freedesktop 分类的应用配置；`Flatpak` 在 `system/services/`，`Mihomo` 在 `system/network/`。
- `config/system/persistence/aohg.nix`：持久化功能的启用开关和白名单。
- `modules/hardware`、`modules/system`：TB321FU 启动必需硬件、Btrfs、boot-slot、reboot、prebuilt kernel、音频/传感器/持久化实现。

## 镜像与内核

- `images/` 负责 `boot.img`、`super.img`、`rootfs.img`；镜像输出不提交，放在 `images/out/`。
- 镜像构建使用 `tools/nix-aarch64.sh` 和私有 chroot store，不需要宿主机全局 binfmt。
- 根 flake 的 `images.tb321fu` 是镜像入口；`tools/build-image.sh` 使用根 flake。
- 预编译内核缓存位于 `prebuilt/kernel/`，由 `modules/system/prebuilt-kernel.nix` 作为本地 substituter 注册，公钥为 `tb321fu-kernel-1`。
- 缓存只覆盖内核输出，不含 `linux-modules-shrunk`、initrd 构建输入或其他自建包。
- 当前内核启用 BTF、sched_ext、Lenovo Sys-Temp/Thermal Control，并有
  `scx_loader`（默认 `scx_lavd`）；相关维护经验见 `docs/experience.md`。
- Sys-Temp 当前把监听列表映射到主线可用温区（camera/cpuss/cpu），不是原厂
  ADC 通道；原厂热策略 HAL 不在仓库内。该近似边界需要保留记录。
- 新内核/模块在主机上用 `tools/nix-aarch64.sh` 构建；平板本地构建会遇到
  `installkernel` 的 x86_64 要求。内核变更后需导入匹配模块，再在平板构建
  系统/DTB；`device-tree-overlays` 的主机交叉构建还可能遇到 Python `libfdt`
  缺失。详见 `docs/experience.md`。

## 构建与验证

```bash
git add .
nix eval --raw .#nixosConfigurations.tb321fu.config.system.build.toplevel.drvPath
./tools/build-image.sh
sudo nixos-rebuild switch --flake .#tb321fu
./tools/check.sh --skip-eval
```

- 平板上在仓库目录执行 `nixos-rebuild`；`boot_a` 不会因 switch 被更新，只有制作镜像并刷写才会写入。
- `build` 不需要 root；`switch/boot/test` 需要 root。
- aarch64 构建使用 `tools/nix-aarch64.sh`，不要在 x86_64 主机上直接裸跑 aarch64 输出。
- 修改 initrd 后仍可能需要完整 initrd 构建输入。
- 内核/热管理/触控/scx 的维护经验见 [experience.md](experience.md)，不要只
  依赖提交信息。
- 系统日志使用 NixOS 默认值；不额外设置 `systemd.show_status`、`rd.systemd.show_status`、`log_buf_len` 或 `consoleblank`。

## 包来源

- Droidloom、Denial 由 `pkgs/` 定义，Denial 应用在 `modules/apps/denial-apps-package/` 定义；它们都由 `fetchurl` 在构建时下载，仓库不提交 `*.pkg.tar.zst`。
- Lenovo/Qualcomm 固件以及 GUF296 的传感器和振动载荷在构建时从上游下载。
- `resources/` 只放静态输入，不放 Nix 逻辑。
- 仓库不使用 Git LFS。

## 维护边界

- 不把个人 Wi-Fi 信息、密钥、Mihomo `config.yaml` 或登录凭据提交进仓库。
- 不为了让构建通过而删除功能或修改内核固定输入。
- 启动链、内核缓存、镜像和包来源的改动必须给出实际求值或构建结果。
- AI 安装步骤见 `AGENTS.md`；用户安装步骤见 `README.md`。

## 启动控制台

- 内核早期日志使用 fbcon（默认 DRM client `fbdev`、`console=tty1`、`systemd.show_status=1`）。
