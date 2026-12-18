# AGENTS.md

这是维护者和 AI 使用的技术规则。`README.md` 面向普通用户；本文件说明基础层、个人层、构建、测试、维护和 AI 安装流程。

本仓库是单台 TB321FU 平板的 NixOS 配置。动手前读 `README.md` 和 `docs/design.md`；只做任务要求内的改动。

## 分层

- **基础层（无 flake、无默认用户）**：根目录 `default.nix`、`base/`、`modules/`、`pkgs/kernel`、`pkgs/firmware`、`prebuilt/kernel/`、`images/`、`tools/`。启动 loader 和固件由构建时从上游下载，不提交二进制。基础层只提供启动到 tty 所需内容，不能直接登录；必须先在 `user/` 定制出用户后才能构建可用系统。
- **个人层（可选入口）**：`user/`。包含个人配置、桌面、应用、DSH、持久化、音频、触摸、摄像头、个人包和个人资源。
  - 使用 flake：`user/flake.nix`。
  - 不使用 flake：`user/default.nix`（系统入口）、`user/images.nix`（镜像入口）、`user/result.nix`（共用求值）。
- 根目录不再有 `flake.nix` 或 `flake.lock`；flake 只属于 `user/`，是否使用由用户选择。channel 模式使用 `<nixpkgs>` 和 `<nixpkgs-unstable>` 两个 channel；没有 unstable channel 时可以调整 `user/result.nix` 的参数，但完整桌面通常需要它。

## 目录边界

| 内容 | 位置 |
|---|---|
| 无 flake 基础入口 | `default.nix` |
| 基础系统配置和预编译内核设置 | `base/` |
| 基础模块：硬件、Btrfs、boot-slot、reboot | `modules/` |
| 基础内核和固件包定义 | `pkgs/kernel`、`pkgs/firmware` |
| 构建时下载的启动资源和固件 | `images/default.nix`、`pkgs/firmware/default.nix`（不提交二进制） |
| 预编译内核缓存 | `prebuilt/kernel/` |
| 镜像构建 | `images/` |
| 工具和检查脚本 | `tools/` |
| 个人系统/启动/桌面/应用配置入口 | `user/config/` |
| 个人模块（桌面、应用、硬件扩展、持久化） | `user/modules/` |
| 个人 home 与点文件 | `user/home/` |
| 个人包（DSH、Denial、Droidloom 等） | `user/pkgs/` |
| 个人静态资源（字体、Mihomo、硬件资源） | `user/resources/` |
| 个人 flake | `user/flake.nix`、`user/flake.lock` |
| channel 入口 | `user/default.nix`、`user/images.nix`、`user/result.nix` |

- 基础层不包含用户、DSH、Noctalia、UMBRIEL、Denial、Droidloom、个人桌面、个人持久化目录或音频/触摸/摄像头配置。
- `user/modules/system/tb321fu-persistence.nix`、`user/modules/hardware/tb321fu-hardware-extras.nix` 和 `user/modules/hardware/tb321fu-userland.nix` 属于个人层。
- 模块提供实现和选项；具体值放 `user/config/`。
- `resources/` 只放静态输入；不放 Nix 逻辑。基础资源和个人资源已经分开。
- `default.nix` 返回 `{ system, images; }`；它不包含用户，也不生成可用登录系统。

## 包来源与体积

- 不提交 `*.pkg.tar.zst`。Droidloom、Denial 和 Denial 应用由 `user/pkgs/` 中的 `fetchurl` 在构建时下载：
  - `user/pkgs/droidloom`：GitHub release `packages`；
  - `user/pkgs/denial`：GitHub release `v0.7.4`；
  - `user/pkgs/denial-apps`：官方包仓库 `packages.denialwm.org/phone/aarch64`（该仓库的 GitHub 没有发布 Arch 包资产）。
- 更新版本时同步修改 URL 和 `hash`，并更新对应资源说明；不要把包文件拷回仓库。
- 仓库不使用 Git LFS。不要重新加入 LFS 跟踪。
- 只有 `prebuilt/kernel/` 是预编译缓存；不要加入其他包的预编译输出。
- 不提交启动 loader、Lenovo/Qualcomm 固件或 GUF296 的启动/传感器/振动载荷；它们由 `images/`、`pkgs/firmware`、`user/pkgs/tb321fu-sensors`、`user/pkgs/tb321fu-haptics` 通过 URL 与 hash 在构建时下载。
- 不再配置自己的 Cachix workflow；上游 Noctalia/UMBRIEL 的 Cachix 地址是桌面包的上游 substituter，保留即可。

## 内核缓存维护

`prebuilt/kernel/` 只包含一个内核输出。`base/prebuilt-kernel.nix` 用 `builtins.path` 把缓存加入 store，因此不依赖仓库 clone 的位置。

- 缓存签名密钥为 `tb321fu-kernel-1`；公钥在 `base/prebuilt-kernel.nix`，私钥不入库。
- 修改内核源码、配置或补丁后，重新构建、签名并替换缓存，同时移除旧条目：

```bash
STORE="$HOME/.cache/tb321fu-nixroot"
KEY="$HOME/.cache/tb321fu-kernel-key.sec"

KERNEL="$(nix --store "$STORE" build --no-link --print-out-paths \
  ./user#nixosConfigurations.tb321fu.config.boot.kernelPackages.kernel)"

nix --store "$STORE" store sign --key-file "$KEY" "$KERNEL"
nix --store "$STORE" copy --to "file://$PWD/prebuilt/kernel" "$KERNEL"
```

- 重新生成签名密钥时，同步更新 `base/prebuilt-kernel.nix` 里的公钥。
- 缓存不含 `linux-modules-shrunk`、initrd 构建输入、DSH 或其他自建包。
- 这些命令不要放进 README 的普通用户步骤。

## DSH

- DSH 属于个人层，不属于基础系统。
- flake 模式从 `user/flake.nix` 的固定输入构建；包表达式在 `user/pkgs/dsh.nix`，预设绕过在 `user/pkgs/dsh-presets/`。
- channel 模式在 `user/result.nix` 里用 `builtins.fetchGit` 固定 DSH/NixKits revision；不要求先使用 flake。
- 当前 profile 与宿主机一致；不要改成未验证的 upstream profile。
- 验证使用个人系统的完整 toplevel：`./user#nixosConfigurations.tb321fu.config.system.build.toplevel`。完整 aarch64 构建尚未端到端验证；不要把未完成的结果写进缓存或描述为已验证。
- DSH 凭据和会话数据属于运行期私有数据，放 home/persistent，不入库。

## 构建与验证

- 新文件后先 `git add -N .` 或 `git add`；使用 flake 时 Nix 只读取 git 可见文件。
- aarch64 构建使用 `tools/nix-aarch64.sh`；不要直接裸跑 aarch64 `nix build` 以至于平台不匹配。
- 基础层求值（不含用户）：

```bash
nix-instantiate --eval --strict -E \
  'let r = import ./default.nix {}; in r.system.config.system.build.toplevel.drvPath'
```

- 个人 flake 求值：`nix eval --raw ./user#nixosConfigurations.tb321fu.config.system.build.toplevel.drvPath`。
- 个人 channel 求值：`nix-instantiate --eval --strict ./user/default.nix -A config.system.build.toplevel.drvPath`。
- 镜像：flake 模式 `./tools/build-image.sh`；channel 模式 `TB321FU_IMAGE_MODE=channel ./tools/build-image.sh`。
- 平板本地 rebuild：flake 模式 `sudo nixos-rebuild switch --flake /etc/nixos/user#tb321fu`；channel 模式 `sudo nixos-rebuild switch -f /etc/nixos/user/default.nix`。`build` 不需要 root，`switch/boot/test` 需要 root。
- 修改 initrd 后仍可能需要完整 initrd 构建输入；预编译内核不覆盖这部分。
- `tools/check.sh` 检查基础和个人入口、私有文件、内核缓存签名/NAR、意外 prebuilt 目录、禁止提交的 pkg.tar.zst、Cachix workflow 残留和基础求值。`--skip-eval` 可跳过求值。
- 不要为了构建通过而改内核固定输入或删除功能。

## 让 AI 帮用户安装

任何能读写文件、执行命令或操作设备的 AI 都可以按以下流程工作；没有执行能力时，AI 输出命令让用户执行。

1. 读 `README.md` 和本文件，确认用户要使用 flake 还是 channel，以及是否授权 AI 直接刷机。
2. 确认设备确实是 TB321FU，检查 host 的 Nix、`adb`、`fastboot`、网络和磁盘空间；确认 bootloader 已解锁且用户数据已备份。
3. 一轮问清：用户名、密码策略、桌面/应用选择、flake/channel 选择。不要把真实密码、密钥、Wi-Fi 配置提交进仓库。
4. 修改 `user/` 配置；flake 模式先 `git add -N .`/`git add`，channel 模式配置两个 channel。
5. 制作镜像（默认 flake；channel 设置 `TB321FU_IMAGE_MODE=channel`），检查 `images/out`、`SHA256SUMS` 和设备槽位。
6. 刷机前向用户说明会清空 userdata 并核对目标设备/槽位；用户已经明确授权时按仓库脚本执行，否则先取得确认。绝不刷错设备。
7. 首次开机后验证登录、网络、显示方向，并提醒用户修改密码；需要时检查 Droidloom 和 `dsh`。
8. 发现命令或配置不适用时，先说明具体失败信息，不要静默修改基础层或把个人内容放回根 flake。

## 用户文档和维护文档

- `README.md` 面向普通用户：AI 安装推荐、clone、定制、制作镜像、刷入、首次使用和修改系统。保持步骤短、命令可直接复制。
- 不把签名密钥、缓存重建、DSH 内部构建、NixKits 预设、Cachix 维护等写成 README 步骤；这些在这里或 `docs/design.md`。
- 修改用户可见行为时同步 README；修改维护行为时同步本文件。
- `skills/tb321fu-nixos/SKILL.md` 是仓库级 AI skill，规则与这里保持一致。

## 私有配置与安全

- 禁止提交：mihomo 的 `config.yaml`、Wi-Fi 密码、密钥、DSH 凭据、任何个人网络信息。
- Mihomo 运行期配置位于 `/persistent/var/lib/mihomo-config/config.yaml`；镜像只带公开 geodata。
- `secrets/`、`private/` 和 `user/resources/mihomo/config.yaml` 不提交。
- 每次提交前运行 `tools/check.sh --skip-eval`，并检查 `git diff --cached`。

## 编辑规则

- 不重排、不批量格式化现有 Nix 文件；改动保持原有顺序与缩进。
- 不顺手重构无关模块；不添加未要求的选项、注释或文件。
- 涉及镜像、内核、initrd、DSH、包来源的改动必须给出实际求值或构建验证结果；未验证的部分明确说明。
- 更新内核缓存时，旧缓存文件和旧公钥/签名信息不要留在仓库。
