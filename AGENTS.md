# AGENTS.md

这是维护者和 AI 使用的技术入口。用户文档在 [`docs/user/`](docs/user/)；维护文档在 [`docs/maintainer/`](docs/maintainer/)；参考在 [`docs/reference/`](docs/reference/)；总索引见 [`docs/README.md`](docs/README.md)。

动手前至少阅读 `README.md`、`docs/README.md`、[架构](docs/maintainer/architecture.md)、[构建](docs/maintainer/build.md) 和[内核](docs/maintainer/kernel.md)。只做任务要求内的改动。

## 仓库结构

- 根 [flake.nix](flake.nix) 只固定 `nixpkgs`（平板内核必需），导出最小设备模块 `nixosModules.tb321fu`（`default` 为等价别名，导入 [base.nix](base.nix)）；不导出 host、镜像、完整配置或包 overlay，也不引用其他 flake。
- [config/flake.nix](config/flake.nix) 是仓库自己的主机配置 flake，输入根 flake、`nixpkgs`（跟随根 flake）、`nixpkgs-unstable`、`nix-flatpak`、`qtengine`，输出 `nixosConfigurations.tb321fu`、`nixosConfigurations.tb321fuMinimal`、`images.tb321fu` 和 `images.tb321fuMinimal`。
- [config/configuration.nix](config/configuration.nix) 是完整主机配置入口；[config/minimal.nix](config/minimal.nix) 是只含 TTY/NetworkManager/SSH 的精简入口。设备层由 `tb321fu.nixosModules.tb321fu` 提供。
- [base.nix](base.nix) 是最小 TB321FU 设备层：硬件与 Btrfs、boot-slot、prebuilt-kernel、reboot、audio、camera、sensors、gpu-devfreq；不包含 `config/`、`primary-user`、桌面和应用。
- `config/` 除 flake 和两个入口外只保留 `system.nix`、`desktop.nix`、`apps.nix` 三个值文件；`modules/` 放实现。
- `config/flake.lock` 与根 `flake.lock` 都必须存在；config 的 `nixpkgs` follows 根 flake，以保持内核和主机 nixpkgs 一致。
- `images/`、`boot_a` 上的 U-Boot、`super` 分区和 raw 启动条目不属于标准 NixOS 配置；继续由 `images/` 维护。`images/tb321fu-rescue.img.7z` 是仓库唯一提交的压缩救援镜像；`images/out` 下的普通构建输出仍不提交，且不使用 Git LFS。
- 文档位置：`docs/user`、`docs/maintainer`、`docs/reference`；根 README、AGENTS、skill 是入口；许可证和第三方声明保留根目录及 `LICENSES/`。

## 文件系统与刷机

- `/` 和 `/home` 位于 `userdata` 上的 Btrfs。
- 刷写 `rootfs.img` 会清空整个 `userdata`（包括 `/`、`/home`、`/nix` 和个人数据），重要数据需先备份。

## 模块与配置

- 模块提供选项和实现；具体值放 `config/`。设备必需模块默认 `true`，不在 `config/` 重复声明。
- 通用能力优先使用官方模块：`programs.steam`、`programs.ydotool`、`programs.umbriel`、`nix-flatpak`、`programs.qtengine`、`xdg.directories` 等；自定义模块只保留平板专属实现。
- 启动链保留：ABL → `boot_a` U-Boot → `super` → systemd-boot → 内核/initrd/DTB。不要用标准 NixOS 安装流程替换。
- `boot_a` 只能在用户明确授权刷机时更新；`switch` 不更新它。
- greetd 登录键盘由 Noctalia Greeter 客户端内置；不要重新引入 Squeekboard 或在 greeter 中启用 Fcitx5。wlroots 触摸提前 remap 补丁、greeter 的 `DSI-1` 触摸映射和 Noctalia 键盘补丁不要删除。
- 桌面触屏键盘由独立程序 `tb321fu-keypad` 提供；`modules/desktop/tb321fu-noctalia-keypad.nix` 中的 Noctalia 插件只保留给锁屏，不要删除锁屏回退或重新让插件接管桌面键盘。
- Noctalia Greeter 使用 nixpkgs 模块生成配置和状态目录；免密外观同步使用 `passwordlessSyncUsers`，不要依赖运行时写入 `/etc`。
- 主题集中在 `config/desktop.nix` 的主题块里；XDG 基础目录和用户目录使用官方模块/包。
- `home/` 是类 Stow 布局，Nix 不部署、不覆盖点文件；`resources/` 只放静态输入；`prebuilt/kernel/` 是唯一预编译缓存。
- 详细模块清单/声明方式见[模块清单](docs/reference/modules.md)。

## 包与内核

- 不提交 `*.pkg.tar.zst`、不使用 Git LFS；Droidloom/Denial/Denial 应用、固件和 GUF296 传感器/触觉源码从上游获取；相机栈使用本地补丁覆盖 Nixpkgs 包。来源和哈希见[资源来源](docs/reference/resources.md)。
- 每个自定义包必须有中文注释说明创建原因；版本更新同步 URL、hash 和资源文档。
- 只有 `prebuilt/kernel/` 是预编译缓存；它包含内核 `out` 和 `modules` 两个输出，不含 `dev`、initrd 构建输入或其他自建包。
- 内核缓存签名密钥为 `tb321fu-kernel-1`；公钥在 `modules/system/prebuilt-kernel-impl.nix`，私钥不入库。更新内核后必须用 `tools/update-prebuilt-kernel.sh` 重编、签名、替换缓存并移除旧条目。
- 不要重新加入 `CONFIG_DEBUG_INFO_NONE=y`；BTF 和 sched_ext 是当前内核配置的一部分。内核/BTF 的 derivation 是 `x86_64-linux`，必须在 x86_64 构建机上构建；平板本地构建会遇到 `installkernel` 的 x86_64 要求。`aohg-nixos` 的 `nrs` 会在构建前导入新 pin 的预编译缓存，因此缓存必须同时包含 `out` 与 `modules`。
- 修改根 flake 的 `nixpkgs` 或内核输入会改变内核 derivation，必须同步缓存。具体命令见[内核](docs/maintainer/kernel.md)。

## 构建与验证

- 新文件后先 `git add -N .` 或 `git add`；flake 只读取 git 可见文件。
- 求值：

```bash
nix eval --raw ./config#nixosConfigurations.tb321fu.config.system.build.toplevel.drvPath
```

- 镜像：完整 `./tools/build-image.sh`；纯 TTY 精简 `./tools/build-image.sh --variant minimal`。两个 rootfs 都包含 `/etc/nixos` 完整仓库。
- 平板本地 rebuild：`sudo nixos-rebuild switch --flake ./config#tb321fu`；`build` 不需要 root，`switch/boot/test` 需要 root。
- 修改 initrd 后可能仍需完整 initrd 构建输入。内核变更用 `nixos-rebuild boot`，验证后再日常 `switch`。
- `tools/check.sh` 检查根/config flake、锁文件、配置入口、私有材料、内核缓存签名/NAR、意外 prebuilt 目录、禁止提交的 `pkg.tar.zst`、Cachix workflow 残留，并求值 config flake。`--skip-eval` 可跳过求值。
- 不要为了构建通过而改内核固定输入或删除功能。
- 小改动不要单独提交；一批完整改动验证后再提交，历史整理优先 amend/合并。

## AI 安装

安装流程、提示词和用户确认点见[AI 安装](docs/user/ai-install.md)。AI 必须：

1. 确认设备确实是 TB321FU，检查 Nix、`adb`、`fastboot`、网络和磁盘空间，确认 bootloader 已解锁且数据已备份。
2. 一次问清用户名、密码策略、桌面/应用选择和是否使用 flake；不把真实密码、密钥、Wi-Fi 配置写入仓库。
3. 修改配置后 `git add`，制作镜像，检查 `images/out`、`SHA256SUMS` 和设备槽位。
4. 刷机前说明会清空 userdata 并核对设备和 boot slot；未获得明确授权时先确认。绝不刷错设备。
5. 首次开机验证登录、网络和显示方向，提醒改密码；需要时检查 Droidloom。
6. 发现命令或配置不适用时报告具体失败信息，不静默替换启动链或把配置项塞进模块实现。

## 文档维护

- `docs/user/` 面向普通用户；`docs/maintainer/` 面向维护者；`docs/reference/` 放清单和结构。文档总索引是 `docs/README.md`。
- 修改用户可见行为同步 `docs/user/`；修改维护方式同步 `docs/maintainer/` 和本文件；修改结构/模块同步 `docs/reference/`。
- 不把签名密钥、缓存重建和 Cachix 维护写进用户安装步骤；这些放在维护文档。
- 内核/硬件 bring-up 结论和待办更新 `docs/maintainer/experience.md`，不要只留在提交信息里。
- `skills/tb321fu-nixos/SKILL.md` 与本文件和文档保持一致。
- 移动或重命名文档时同步更新所有相对链接和引用；许可证/第三方声明保留根目录及 `LICENSES/`。

## 私有配置与安全

- 禁止提交：Wi-Fi 密码、密钥、任何个人网络信息；`secrets/`、`private/` 不提交。
- 每次提交前运行 `tools/check.sh --skip-eval` 并检查 `git diff --cached`。

## 编辑规则

- 不重排、不批量格式化现有 Nix 文件；改动保持原有顺序与缩进。
- 不顺手重构无关模块；不添加未要求的选项、注释或文件。
- 每个自定义包中文注释说明创建原因；涉及镜像、内核、initrd、包来源的改动必须给出实际求值或构建验证结果，未验证部分明确说明。
- 更新内核缓存时，旧缓存文件和旧公钥/签名信息不要留在仓库。
