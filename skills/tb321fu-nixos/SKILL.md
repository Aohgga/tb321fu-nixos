---
name: tb321fu-nixos
description: 维护 Aohgga/tb321fu-nixos 单平板 NixOS 仓库时使用：根设备 flake + config 主机 flake，区分 config 与 modules，保留 boot_a/U-Boot 启动链，修改镜像、包来源、预编译内核和检查脚本，并支持 AI 安装。
---

# TB321FU 单平板配置维护

## 先读

- `README.md`：用户入口。
- `AGENTS.md`：维护/AI 规则。
- `docs/README.md`：文档总索引。
- [架构](../../docs/maintainer/architecture.md)、[构建](../../docs/maintainer/build.md)、[内核](../../docs/maintainer/kernel.md)。
- [模块清单](../../docs/reference/modules.md)、[flake](../../docs/reference/flake.md)、[配置](../../docs/reference/configuration.md)。

## 结构

- 根 `flake.nix` 只固定 `nixpkgs`（平板内核必需），导出最小设备模块 `nixosModules.tb321fu`/`default`；不导出 host 或镜像。
- `config/flake.nix` 是仓库自己的主机配置 flake，引用根 flake、`nixpkgs`（跟随根 flake）、`nixpkgs-unstable`、`nix-flatpak`、`qtengine`，定义 `nixosConfigurations.tb321fu` 和 `images.tb321fu`。
- `config/configuration.nix` 是主机功能模块和配置值入口；`config/system.nix`、`config/desktop.nix`、`config/apps.nix` 放配置值；`modules/` 放实现。
- `hardware-configuration.nix` 导入 TB321FU 硬件和 Btrfs；`base.nix` 是根 flake 的最小设备层。
- 保留启动链：ABL → `boot_a` U-Boot → `super` → systemd-boot → 内核/initrd/DTB。`images/` 负责 `boot.img`、`super.img`、`rootfs.img`。
- 根和 `/home` 为普通 Btrfs 持久文件系统；普通重启不清空，刷写镜像会清空整个 `userdata`。
- `pkgs/` 放包，`home/` 是 Stow 风格点文件布局（Nix 不部署），`resources/` 只放静态输入，`prebuilt/kernel/` 是唯一预编译缓存。
- 每个自定义包必须有中文注释；根 flake 不引用 flatpak/qtengine，config flake 才引用。

## 常用操作

```bash
nix eval --raw ./config#nixosConfigurations.tb321fu.config.system.build.toplevel.drvPath
./tools/check.sh
./tools/build-image.sh
sudo nixos-rebuild switch --flake ./config#tb321fu
```

- 新文件先 `git add -N .` 或 `git add`；flake 只读取 git 可见文件。
- aarch64 构建用 `tools/nix-aarch64.sh`，不要在 x86_64 上裸跑 aarch64 `nix build`。
- 内核/BTF 在主机用 `tools/nix-aarch64.sh` 构建，平板不能直接编译内核/模块；修改根 flake 的 nixpkgs 或内核输入后必须重新签名并更新 `prebuilt/kernel/`。
- 构建与内核维护细节见[构建](../../docs/maintainer/build.md)、[内核](../../docs/maintainer/kernel.md)。

## 安全与边界

- 不提交 `*.pkg.tar.zst`、Git LFS、Wi-Fi、密钥或其他私有材料；不把真实凭据写进仓库。
- 不为了构建通过而修改内核固定输入或删除功能。
- 不替换 `boot_a` 上的 U-Boot，不把 `boot_a` 纳入 `switch`。
- 刷写 `rootfs.img` 会清空整个 `userdata`；普通重启不再清空 `/` 和 `/home`。
- 不要重新引入 Squeekboard，不要删掉 UMBRIEL 触摸提前 remap 补丁。
- 每次提交前运行 `tools/check.sh --skip-eval` 并检查 `git diff --cached`；一批完整改动验证后再提交。
