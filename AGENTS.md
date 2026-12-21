# AGENTS.md

这是维护者和 AI 使用的技术规则。`README.md` 面向普通用户；本文件说明目录结构、构建、测试、维护和 AI 安装流程。

本仓库是单台 TB321FU 平板的 NixOS 配置，采用标准 NixOS 的 flake + `configuration.nix` / `hardware-configuration.nix` 结构。动手前读 `README.md`、`docs/design.md` 和 `docs/experience.md`；只做任务要求内的改动。

## 结构

- 根 `flake.nix` 定义 `nixosConfigurations.tb321fu`、`images.tb321fu`、可复用 `nixosModules`（`default`/`tb321fu` 为 `base.nix` 设备模块，`tb321fuFull` 为完整配置）和 `overlays.default`；输入固定为 `nixpkgs` 和 `nixpkgs-unstable`。
- `configuration.nix` 是完整主机配置入口；导入 `base.nix` 和 `config/`。
- `base.nix` 是可复用的设备/功能模块集合，不包含 `config/` 的主机默认值。
- `hardware-configuration.nix` 导入设备硬件和 Btrfs 模块。
- `config/` 按 aohg-nixos 分类：`system/{boot,core,locale,network,persistence,services}`、`desktop/{display,input,theme}`、`apps/{Media,Development,Game,Graphics,Network,System}`；只放启用开关和需要修改的值。`modules/` 放启动链、硬件和各功能实现。config 里不直接放模块实现。
- 官方 NixOS 选项的默认值不要重写；使用默认值就不写。需要修改的值放 `config/`。只有启动必需的值可以留在启动/硬件模块里。
- 系统日志使用 NixOS 默认设置；不要恢复自定义的 `systemd.show_status`、`rd.systemd.show_status`、`log_buf_len`、`consoleblank` 等启动参数。
- 早期启动日志使用内核 fbcon：默认 DRM client 为 `fbdev`、设置 `console=tty1`、`boot.consoleLogLevel` 保持 NixOS 默认、`systemd.show_status=1`；不再启用 `drm_log` 或 `services.kmscon`。修改内核配置后必须重编、签名并更新 `prebuilt/kernel`。
- 非启动功能同样封装在 `modules/`；`config/` 声明启用开关和用户可调值（主用户名、主题、持久化列表、会话默认值、代理地址等）。
- 通用能力优先使用官方模块：`programs.steam`、`services.mihomo`、`programs.ydotool`、`programs.umbriel`、`nix-flatpak`、`programs.qtengine`、`xdg.directories` 等；自定义模块只保留平板专属实现，并参照官方模块的 `options`、类型、默认值、`mkIf` 和描述写法。
- Flatpak 使用上游 `nix-flatpak` 模块；远程仓库、overrides 和权限都在 `config/`，不要自己写 flatpak 安装服务。
- 主题集中在 `config/desktop/theme/theme.nix` 一个文件里，按官方模块分节（`programs.dconf`、`programs.qtengine`、`qt`、`environment` 等）；参考 aohg-nixos 的 theme.nix，不要拆成多个文件。
- XDG 基础目录使用官方 `xdg.directories`；用户目录使用官方 `xdg-user-dirs` 包，不要自建创建目录的 systemd 服务。
- `boot_a` 上的 U-Boot、`super` 分区和镜像构建不属于标准 NixOS 配置；继续由 `images/` 维护，不要替换掉。
- 直接作为独立产品使用的包放 `pkgs/`；只给某个模块当依赖的包放在对应 `modules/` 目录里。`home/` 按 Stow 包布局放应用点文件（如 `home/kitty/.config/kitty/`、`home/noctalia/.local/state/noctalia/`），不使用 stow 命令，也不由 Nix 部署；`resources/` 只放静态输入，`prebuilt/kernel/` 是唯一预编译缓存。
- `home/`、`resources/` 不放 Nix 逻辑；`home/` 是 Stow 包根目录，Nix 不部署或覆盖其中的用户点文件；不使用 stow 命令。包定义放 `pkgs/`，模块放 `modules/`，配置值放 `config/`。

## 持久化与文件安全

- 本系统使用 Mech 风格的 impermanence（方案来自 [aohg-nixos](https://github.com/Aohgga/aohg-nixos) 仓库）：每次启动清空 `/` 和 `/home`，只有
  `config/system/persistence/aohg.nix` 的白名单会 bind 到 `/persistent` 和
  `/persist-home`。完整列表和用户说明见 [README](README.md#文件持久化impermanence)。
- 电源模式由 TuneD 存在 `/etc/tuned`，屏幕亮度由 systemd-backlight 存在
  `/var/lib/systemd/backlight`；两处都已加入白名单，改持久化时不要漏掉。
  登录管理器已从 SDDM 改为 greetd，不再持久化 SDDM 的自动登录文件。
- 不要假设 `~/任意目录`、`/etc` 下未列出文件、`/var/lib` 未列出目录、
  `/root`、`/tmp` 会跨重启保留。新增持久路径必须修改 `aohg.nix`，再重建系统。
- 仓库放在家目录白名单目录（例如 `~/.config/tb321fu-nixos`）；
  不要把重要工作副本放在未持久化的 `~/tb321fu-nixos`。
- 刷写 `rootfs.img` 会清空整个 `userdata`，包括持久化白名单；`tb321fu.no-wipe`
  和 `tb321fu.no-persistence` 仅限救援。处理“文件丢失”问题时先核对此白名单。
- 修改持久化列表或家目录路径时，同时更新 README 和
  `docs/experience.md` 中的说明。

## 模块与配置

- 模块提供选项和实现；具体值放 `config/`。
- 启动链硬件、音频、传感器、Btrfs、boot-slot、reboot 和 GPU 调优在 `modules/hardware`、`modules/system`；这些系统必要模块同样提供 `tb321fu.*.enable` 选项，默认 `true`，默认值不在 `config/` 重复声明。桌面、应用和持久化的实现也封装在 `modules/`，由 `config/` 开启。
- 启动链保留：ABL → `boot_a` U-Boot → `super` → systemd-boot → 内核/initrd/DTB。不要用标准 NixOS 安装流程替换这条链。
- `images/` 继续生成 `boot.img`、`super.img`、`rootfs.img`；`boot_a` 只能在用户明确授权刷机时更新。
- greetd 登录键盘由 Noctalia Greeter 客户端内置（`pkgs/noctalia-greeter` 补丁）；不要重新引入 Squeekboard 或在 greeter 中启用 Fcitx5。`Hide` 通过抑制显示并保留输入焦点实现，不能靠清焦点（布局会重新聚焦密码框）。wlroots 在触摸 down 到达 UMBRIEL 前就应用输出变换，必须在首次触摸前建立触摸映射；`pkgs/umbriel/0001-touch-remap-before-first-event.patch` 在启动、触摸设备添加和输出布局变化时提前 remap，不要删掉；`0002-output-description-fallback.patch` 为无 EDID 的 DSI 面板设置可读显示名。greeter 的单屏 UMBRIEL 配置另显式固定 `[input.touch] map_to_output = "DSI-1"`。Denial 的会话文件不再注入 `--start-locked`。
- Noctalia Greeter 的状态目录 `/var/lib/noctalia-greeter` 整个持久化（`systemDirs`），保存 `sync.toml`、同步壁纸和上次会话；`greeter.toml` 由 NixOS 生成，persistence bind 后需重新执行 `systemd-tmpfiles --create /etc/tmpfiles.d/10-noctalia-greeter.conf` 把链接放进持久化目录。不要再改回只 bind `sync.toml` 单文件（原子 `rename` 会 EBUSY）。
- 免密外观同步使用 nixpkgs 模块的 `services.displayManager.noctalia-greeter.passwordlessSyncUsers` 生成 Polkit 规则；不要依赖运行时 `noctalia-greeter passwordless-sync enable` 写入 `/etc`，helper 路径会随每次构建变化。

## 包来源与体积

- 不提交 `*.pkg.tar.zst`。Droidloom/Denial 由 `pkgs/`、Denial 应用由 `modules/apps/denial-apps-package/` 中的 `fetchurl` 在构建时下载：
  - `pkgs/droidloom`：GitHub release `packages`；
  - `pkgs/denial`：GitHub release `v0.7.6`；
  - `modules/apps/denial-apps-package`：官方包仓库 `packages.denialwm.org/phone/aarch64`。
- 更新版本时同步修改 URL 和 `hash`，并更新对应资源说明；不要把包文件拷回仓库。
- 仓库不使用 Git LFS。不要重新加入 LFS 跟踪。
- 只有 `prebuilt/kernel/` 是预编译缓存；不要加入其他包的预编译输出。
- 不提交 Lenovo/Qualcomm 固件或 GUF296 的传感器/振动载荷；`modules/hardware/firmware`、`modules/hardware/tb321fu-sensors-package`、`modules/hardware/tb321fu-haptics-package` 通过 URL 与 hash 在构建时下载它们。

## 内核缓存维护

`prebuilt/kernel/` 只包含一个内核输出。`modules/system/prebuilt-kernel-impl.nix` 用 `builtins.path` 把缓存加入 store，因此不依赖仓库 clone 的位置。

- 缓存签名密钥为 `tb321fu-kernel-1`；公钥在 `modules/system/prebuilt-kernel-impl.nix`，私钥不入库。
- 修改内核源码、配置或补丁后，重新构建、签名并替换缓存，同时移除旧条目：

```bash
STORE="$HOME/.cache/tb321fu-nixroot"
KEY="$HOME/.cache/tb321fu-kernel-key.sec"

KERNEL="$(nix --store "$STORE" build --no-link --print-out-paths \
  .#nixosConfigurations.tb321fu.config.boot.kernelPackages.kernel)"

nix --store "$STORE" store sign --key-file "$KEY" "$KERNEL"
nix --store "$STORE" copy --to "file://$PWD/prebuilt/kernel" "$KERNEL"
```

- 重新生成签名密钥时，同步更新 `modules/system/prebuilt-kernel-impl.nix` 里的公钥。
- 缓存不含 `linux-modules-shrunk`、initrd 构建输入或其他自建包。
- 这些命令不要放进 README 的普通用户步骤。
- 7.3.9 内核启用了 `DEBUG_INFO_BTF` 与 `SCHED_CLASS_EXT`，BTF 构建较重；
  不要重新加入 `CONFIG_DEBUG_INFO_NONE=y`。内核和模块在 x86_64 构建机上用
  `tools/nix-aarch64.sh` 构建；平板本地构建新内核/模块会遇到 x86_64
  `installkernel` 要求。平板只做系统/DTB 构建时，需先导入与内核匹配的模块输出。
- 主机交叉构建 `device-tree-overlays` 曾在当前 nixpkgs revision 因
  Python `libfdt` 缺失失败；可在目标机原生构建 DTB，或补齐其构建输入。
- 内核、热管理、触控和 scx 的完整 bring-up 经验见
  [docs/experience.md](docs/experience.md)。

## 构建与验证

- 新文件后先 `git add -N .` 或 `git add`；使用 flake 时 Nix 只读取 git 可见文件。
- aarch64 构建使用 `tools/nix-aarch64.sh`；不要直接裸跑 aarch64 `nix build` 以至于平台不匹配。
- 配置求值：

```bash
nix eval --raw .#nixosConfigurations.tb321fu.config.system.build.toplevel.drvPath
```

- 镜像构建：`./tools/build-image.sh`。
- 平板本地 rebuild：`sudo nixos-rebuild switch --flake .#tb321fu`；`build` 不需要 root，`switch/boot/test` 需要 root。
- 修改 initrd 后仍可能需要完整 initrd 构建输入；预编译内核不覆盖这部分。
- `tools/check.sh` 检查根 flake、配置入口、私有文件、内核缓存签名/NAR、意外 prebuilt 目录、禁止提交的 pkg.tar.zst、Cachix workflow 残留；`--skip-eval` 可跳过求值。
- 不要为了构建通过而改内核固定输入或删除功能。
- 小改动不要单独提交；一批完整改动验证后再提交。历史整理时优先 amend/合并，不要堆小提交。

## 让 AI 帮用户安装

任何能读写文件、执行命令或操作设备的 AI 都可以按以下流程工作；没有执行能力时，AI 输出命令让用户执行。

1. 读 `README.md` 和本文件，确认是否授权 AI 直接刷机。
2. 确认设备确实是 TB321FU，检查 host 的 Nix、`adb`、`fastboot`、网络和磁盘空间；确认 bootloader 已解锁且用户数据已备份。
3. 一轮问清：用户名、密码策略、桌面/应用选择。不要把真实密码、密钥、Wi-Fi 配置提交进仓库。
4. 修改 `configuration.nix`、`config/` 或 `modules/`；修改后 `git add`。
5. 制作镜像，检查 `images/out`、`SHA256SUMS` 和设备槽位。
6. 刷机前向用户说明会清空 userdata 并核对目标设备/槽位；用户已经明确授权时按仓库脚本执行，否则先取得确认。绝不刷错设备。
7. 首次开机后验证登录、网络、显示方向，并提醒用户修改密码；需要时检查 Droidloom。
8. 发现命令或配置不适用时，先说明具体失败信息，不要静默修改启动链或把配置项塞进模块实现。

## 用户文档和维护文档

- `README.md` 面向普通用户：AI 安装推荐、clone、定制、制作镜像、刷入、首次使用和修改系统。保持步骤短、命令可直接复制。
- 不把签名密钥、缓存重建、Cachix 维护等写成 README 步骤；这些在这里或 `docs/design.md`。
- 修改用户可见行为时同步 README；修改维护行为时同步本文件。
- 内核/硬件 bring-up 的经验和待办记录在 `docs/experience.md`，新增维护结论
  也应更新这里，不要只留在提交信息里。
- `skills/tb321fu-nixos/SKILL.md` 是仓库级 AI skill，规则与这里保持一致。

## 私有配置与安全

- 禁止提交：mihomo 的 `config.yaml`、Wi-Fi 密码、密钥、任何个人网络信息。
- Mihomo 使用官方 `services.mihomo`；运行期配置位于 `/persistent/var/lib/mihomo-config/config.yaml`，状态目录为 `/var/lib/private/mihomo`；镜像只带公开 geodata。
- `secrets/`、`private/` 和 `resources/mihomo/config.yaml` 不提交。
- 每次提交前运行 `tools/check.sh --skip-eval`，并检查 `git diff --cached`。

## 编辑规则

- 不重排、不批量格式化现有 Nix 文件；改动保持原有顺序与缩进。
- 不顺手重构无关模块；不添加未要求的选项、注释或文件。
- 每个自定义包（`pkgs/` 或 `modules/` 内的包定义）必须有中文注释，说明为什么需要创建这个包。
- 涉及镜像、内核、initrd、包来源的改动必须给出实际求值或构建验证结果；未验证的部分明确说明。
- 更新内核缓存时，旧缓存文件和旧公钥/签名信息不要留在仓库。
