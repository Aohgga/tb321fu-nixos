# tb321fu-nixos

Lenovo Legion Y700 2025（TB321FU / SM8650）的 NixOS 26.11 配置。

仓库采用两层 flake：

- 根 [flake.nix](flake.nix) 只导出平板最小设备模块 `nixosModules.tb321fu`（`default` 为等价别名），供其他 NixOS 配置引用。
- [config/flake.nix](config/flake.nix) 是仓库自己的主机配置，定义完整 `nixosConfigurations.tb321fu`、纯 TTY 的 `nixosConfigurations.tb321fuMinimal` 及对应 `images.*`。

设备专用的 `boot_a`/U-Boot 启动链保留；`images/` 负责构建 `boot_a`、`super` 和 rootfs 镜像。

> **刷写提醒：`rootfs.img` 会清空整个 `userdata`，包括 `/`、`/home`、`/nix` 和个人数据。**

## 文档

文档总索引：[docs/README.md](docs/README.md)。

- 用户：[安装](docs/user/install.md)、[使用](docs/user/usage.md)、[定制](docs/user/customize.md)、[限制与许可](docs/user/limitations.md)、[AI 安装](docs/user/ai-install.md)。
- 维护：[架构](docs/maintainer/architecture.md)、[构建与检查](docs/maintainer/build.md)、[内核与预编译缓存](docs/maintainer/kernel.md)、[包与资源](docs/maintainer/packages.md)、[私有材料](docs/maintainer/private.md)、[经验记录](docs/maintainer/experience.md)、[启动项误删救援](docs/maintainer/rescue.md)。
- 参考：[flake 与模块导出](docs/reference/flake.md)、[模块清单](docs/reference/modules.md)、[配置](docs/reference/configuration.md)、[home 点文件](docs/reference/home.md)、[资源来源与校验值](docs/reference/resources.md)。

## 快速开始

```bash
git clone https://github.com/Aohgga/tb321fu-nixos.git
cd tb321fu-nixos
# 按 docs/user/customize.md 修改配置
git add .
# 完整镜像（写入 images/out）
./tools/build-image.sh
# 纯 TTY 精简镜像（写入 images/out/minimal）
./tools/build-image.sh --variant minimal
cd images/out && ./flash.sh
```

完整准备、刷入和首次启动步骤见[安装](docs/user/install.md)。也可以把仓库交给 AI，使用[AI 安装](docs/user/ai-install.md) 中的提示词。

## 结构摘要

- `flake.nix`：最小设备模块 flake，只固定内核需要的 `nixpkgs`。
- `config/`：主机配置 flake、完整入口 `configuration.nix`、精简入口 `minimal.nix` 和三个值文件。
- `modules/`：启动链、硬件和各功能实现；`config/` 只放启用开关和值。
- `pkgs/`：内核、固件和应用包；`prebuilt/kernel/`：唯一预编译缓存。
- `images/`：镜像构建；`tools/`：构建、检查和镜像脚本。
- `docs/`：用户、维护和参考文档。

## 相机

仓库已接入 Y700 的 libcamera/PipeWire 相机栈。当前画质只达到扫码水平；推荐使用 GNOME Camera（Flatpak `org.gnome.Snapshot`）：

```bash
flatpak install flathub org.gnome.Snapshot
```

Denial Camera 仍通过 Phonewave 的 `braun` 服务提供，保留不变。

## 上游与许可

设备支持、固件、内核、Droidloom/Denial 等来源见[资源来源与校验值](docs/reference/resources.md)；内核补丁和 bring-up 记录见[内核](docs/maintainer/kernel.md) 和[经验记录](docs/maintainer/experience.md)。

本仓库自有代码按 GPL-3.0-or-later 授权；从 Denial、Droidloom 和 Noctalia 键盘插件改编的文件也按该许可证授权。许可证全文和第三方声明见根目录的 [LICENSE.md](LICENSE.md) / [LICENSE.en.md](LICENSE.en.md)、[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) / [THIRD_PARTY_NOTICES.en.md](THIRD_PARTY_NOTICES.en.md) 和 [PROPRIETARY.md](PROPRIETARY.md) / [PROPRIETARY.en.md](PROPRIETARY.en.md)，第三方许可证在 [LICENSES/](LICENSES/)。

## 维护

维护人员或 AI 先读 [AGENTS.md](AGENTS.md)、[skills/tb321fu-nixos/SKILL.md](skills/tb321fu-nixos/SKILL.md) 和[文档索引](docs/README.md)。

```bash
nix eval --raw ./config#nixosConfigurations.tb321fu.config.system.build.toplevel.drvPath
./tools/check.sh
sudo nixos-rebuild switch --flake ./config#tb321fu
```
