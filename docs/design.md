# 设计说明

## 目标与范围

本仓库维护 Lenovo Legion Y700 2025（TB321FU / SM8650）的 NixOS 26.11 配置。flake 的入口是 `nixosConfigurations.tb321fu`，不需要多主机抽象；系统入口直接从 `user/` 组合。

设计目标：

- 基础系统与扩展功能分层，基础模块只负责把平板启动到可用的 tty。
- 用户自己的系统配置按 `system`、`startup`、`desktop`、`apps` 分类，便于定位一项设置属于系统、启动、桌面还是应用。
- 桌面、主题、输入法、应用和 DSH 等非基础内容留在用户配置自己的模块树中。
- 静态资源、镜像构建、自建包和工具分开维护。
- 私有配置不入库；大文件通过明确机制处理。
- 内核作为唯一预编译缓存提交进仓库，其余包按需构建。

## 系统组合

`flake.nix` 组合以下输入：

- `nixpkgs`：NixOS 26.11 基础系统。
- `nixpkgs-unstable`：独立用户应用和 DSH 使用的较新包集。
- `deepseek-harness`：固定 revision 的 DSH Nix 打包，使用 `nixpkgs-unstable`。
- `nixkits`：DSH 的 NixOS shell/profile 集成，使用 `nixpkgs-unstable`。

flake 构造出 `tbKernel` 和 `dsh` 两个特殊参数，并连同 `unstableAppsOverlay` 一起传给 `nixosSystem`。内核源码由 `pkgs/kernel` 固定，交叉编译为 `x86_64` 宿主机上的 aarch64 内核；DSH 则按 aarch64 目标构建并安装为 `dsh` 命令。

系统入口文件是 `user/default.nix`，它导入 `user/config`。`user/config/default.nix` 再按四个类别导入：

```text
user/config/
├── system/   # 系统值和基础模块
├── startup/  # 服务、应用启动清单
├── desktop/  # 桌面、Greeter、输入、主题、XDG
└── apps/     # 应用模块和启用入口
```

## 目录职责

### 基础模块：`modules/`

`modules/` 只保留启动到 tty 所必需的基础系统模块：

- `modules/hardware/`：平板硬件支持、固件和其他基础设备集成。
- `modules/system/tb321fu-btrfs.nix`：userdata 的 Btrfs 布局、挂载和 root 清理。
- `modules/system/tb321fu-persistence.nix`：persistent 目录和运行期持久化。
- `modules/system/tb321fu-boot-slot.nix`：启动槽和引导相关逻辑。
- `modules/system/tb321fu-reboot.nix`：重启/特殊启动流程。

桌面、主题、输入法、应用、sensors/haptics 和 DSH 不属于这一层。这样基础层保持精简，系统能够到 tty 之后，再由用户配置决定启用哪些附加能力。

### 用户配置：`user/config/`

`user/config/system/` 写本机的系统值：

- 账户和用户组。
- 硬件值、文件系统和持久化。
- Nix 设置、语言、时区和字体。
- 基础包列表。
- 预编译内核的 substituter 和公钥。

`user/config/startup/` 是启动清单。服务和程序是否启用在这里声明；模块本身提供选项与实现，不替用户决定启用哪些能力。现有历史代码中已经存在的启用设置可以逐步按这个边界收敛。

`user/config/desktop/` 放本机桌面选择：UMBRIEL 会话、Greeter、显示、输入法、Qt、XDG 和主题入口。

`user/config/apps/` 是应用模块的导入和本机应用配置入口。应用实现放在 `user/modules/apps/`，启动决定放 `user/config/startup/`。

### 用户自己的模块：`user/modules/`

`user/modules/` 存放非基础模块：

- `desktop/`：UMBRIEL、主题、输入法等桌面实现。
- `apps/`：Denial、Droidloom、Steam、Flatpak、Mihomo、DSH 等应用集成。
- `hardware/`：sensors、haptics 等不阻断开机的附加硬件能力。

模块负责实现和选项；本机具体值和启用状态仍回到 `user/config/`。

`user/modules/desktop/tb321fu-umbriel.nix` 是这台平板的 UMBRIEL/Noctalia
集成：Greeter 和默认会话、显示输出与旋转、输入、主题、用户 home 下的
默认文件以及 UMBRIEL/Noctalia 的启动缓存。它不是 UMBRIEL 包的重打包；
UMBRIEL 包来自 `nixpkgs-unstable` 的 `programs.umbriel`，本模块负责本机
配置和用户文件安装。

### 个人配置：`user/home/`

`user/home/` 放用户个人文件与点文件，目前包括 UMBRIEL/Noctalia 的配置资源。它们由桌面模块安装到 `aohg` 用户目录；系统选项不应直接写进这些个人文件。

### 静态资源：`resources/`

`resources/` 放不包含 Nix 逻辑的静态文件：

- 固件、字体和设备资源。
- Denial、Droidloom 等应用的本地负载。
- 启动镜像资源。
- Mihomo 的公开 geodata（不含私有配置）。

### 预编译内核：`prebuilt/kernel/`

这是仓库内唯一的预编译包缓存，也是本设计的重点。

它包含一个内核输出的本地 Nix binary cache：

```text
prebuilt/kernel/
├── nix-cache-info
├── dg02m5zf5nq02f3cvhf6fw8p0xa92jai.narinfo
└── nar/1lwcikmix4canraccww0rgjp3mf9z9w4sx650qqhcp7gw1m4hr3y.nar.xz
```

对应输出：

```text
/nix/store/dg02m5zf5nq02f3cvhf6fw8p0xa92jai-linux-tb321fu-aarch64-unknown-linux-gnu-7.3.9
```

设计要点：

- 只缓存内核包本身，缓存约 19 MB，展开约 214 MiB，使用普通 Git 文件，不占用 Git LFS。
- 内容为 aarch64 7.3.9 内核的 `Image`、`System.map` 和 DTB 等输出；不包含 `linux-modules-shrunk`、initrd 构建输入、DSH 或其他自建包。
- 缓存使用 `tb321fu-kernel-1` 签名。公钥写在 `user/config/system/prebuilt-kernel.nix`，私钥不提交。
- `prebuilt-kernel.nix` 通过 `file:///etc/nixos/prebuilt/kernel` 加入 substituter。仓库克隆到 `/etc/nixos` 后，普通 NixOS 构建即可使用它；如果仓库放在其他路径，需要同步调整该 file URL。
- 修改内核源码、配置或补丁后，必须重新构建内核、签名并写入 `prebuilt/kernel/`，同时移除旧缓存条目。公钥变化时还要更新配置文件。
- 该缓存只解决内核重编问题；修改 initrd 仍可能需要宿主机上的完整 initrd 构建输入。

详细命令见 README 的“预编译内核”章节。

### 分发包：`pkgs/` 与 `pkgs/dsh.nix`

`pkgs/` 放自建包和固定内核源码。内核源码与配置集中在 `pkgs/kernel/`，这样常规配置变化不会改变内核 derivation。DSH 的 profile 包装在 `pkgs/dsh.nix`，复用 `deepseek-harness` / `nixkits` 的固定输入，并安装到系统。

### 镜像：`images/`

`images/` 负责 super、Btrfs rootfs 和启动镜像的构建。镜像构建使用同一份系统、内核、资源和自建包，但镜像输出不提交，放在 `images/out/`。

### 工具与私有目录

- `tools/`：镜像构建、aarch64 构建辅助脚本。
- `secrets/`、`private/`：私有材料目录；内容不进入 git。
- `docs/`：设计、旧版资料和构建说明。

## 启动、文件系统与持久化

设备使用 userdata 分区上的 Btrfs，并划分为根、Nix、persistent 和 home 相关子卷。`/home` 是独立的 home 子卷；根和 home 的清理与 `/persistent` 中的数据分离。持久化列表、root wipe 和挂载顺序由 `modules/system/tb321fu-btrfs.nix` 与 `tb321fu-persistence.nix` 定义。

启动链使用 systemd-boot 的 raw 启动条目：内核、initrd 和 DTB 分别放在 FAT 启动分区，不使用 UKI。启动条目由镜像构建生成；系统登录和桌面会话由 `user/config/desktop`、`user/config/startup` 以及用户模块共同决定。

## 构建与验证

宿主机构建环境是 `x86_64-linux`。aarch64 输出通过 `tools/nix-aarch64.sh` 在私有 chroot store 中配合 qemu 构建；不要直接在宿主机裸跑 aarch64 输出，否则会出现平台不匹配。

基本流程：

1. 新文件先 `git add -N .` 或 `git add`，因为 Nix flake 只能看到 git 可见文件。
2. 先求值系统或目标包，再构建目标。
3. 需要镜像时执行 `tools/build-image.sh`。
4. 平板本地执行 `sudo nixos-rebuild switch --flake /etc/nixos#tb321fu`。

预编译内核只覆盖内核输出；其他自建包和 initrd 仍按 Nix 的依赖关系处理。DSH 当前没有纳入预编译缓存，需要时按 `.#packages.aarch64-linux.dsh` 构建。

## 私有配置与安全边界

- Mihomo 的 `config.yaml` 不入库，运行期位于 `/persistent/var/lib/mihomo-config/config.yaml`。镜像只预置公开的 geodata。
- `secrets/` 和 `private/` 不提交；代理节点、Wi-Fi 密码、密钥和 DSH 登录凭据都属于运行期私有数据。
- 预编译内核缓存签名私钥不进入仓库；公钥只用于验证缓存内容。
- `resources/droidloom/droidloom-base-*.pkg.tar.zst` 使用 Git LFS，因为它超过 GitHub 普通文件限制。

## 维护规则

- 新增基础能力时先判断它是否是“启动到 tty”必需：是则放 `modules/`，否则放 `user/modules/`。
- 新增服务或应用时，实现放模块，启用放 `user/config/startup/`，本机具体值放 `user/config/`。
- 内核和内核输入变化时，同步更新 `prebuilt/kernel/`、签名与 README；缓存只保留当前内核。
- DSH 的可用性依赖固定输入和 qemu 构建；不要把未验证的 profile 或未完成的构建结果写进缓存。
- 修改镜像、内核、initrd、DSH 或基础模块后，应给出实际求值或构建结果；无法验证的部分明确写出来。
- 不重排、不批量格式化现有 Nix 文件；不顺手重构与任务无关的模块。

## 已知限制

- 预编译内核缓存不含内核模块、initrd 输入和 DSH；克隆仓库后这些部分仍需要构建输入或在本机构建。
- 内核缓存只适用于仓库固定的 7.3.9 输入；更换版本或补丁集后必须重新生成。
- GitHub 对普通文件、Git LFS 和仓库大小有限制；当前仅把约 19 MB 的内核缓存提交为普通文件，其他预编译包未提交。
- DSH 的完整 aarch64 构建尚未在本机端到端验证；包表达式和上游 aarch64 支持已接入，但不能把未完成的构建当作可用缓存。
