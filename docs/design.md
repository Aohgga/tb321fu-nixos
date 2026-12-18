# 设计说明

## 目标与范围

本仓库维护 Lenovo Legion Y700 2025（TB321FU / SM8650）的 NixOS 26.11 配置。仓库分成两个层次：

- **基础层**：无 flake、无默认用户，只提供启动到 tty 所需内容。
- **个人层**：在 `user/` 下定制定制；可以选 flake，也可以不使用 flake 而使用 channel。

设计目标是先让基础层保持最小、可复用，再让个人层决定账户、桌面、应用、DSH、持久化和个人资源。基础层的入口文件是 `default.nix`；个人层可以自由选择是否通过 flake 使用它。

## 基础层

`default.nix` 是普通 Nix 表达式，不是 flake。它接收 `nixpkgs`、可选的 `nixpkgsUnstable`、额外模块和特殊参数，返回：

返回 `{ system, images }`。

`system` 是由 `base/` 和基础模块组合出的 NixOS 求值结果；`images` 是镜像构建结果。基础层没有用户账户、没有 Noctalia/UMBRIEL、没有 DSH、没有个人持久化目录，也没有个人硬件扩展；因此基础层本身不能登录使用。

基础层包含：

- `base/default.nix`：基础配置入口，导入基础模块和内核缓存。
- `base/prebuilt-kernel.nix`：预编译内核的本地 substituter 和公钥。
- `modules/hardware/tb321fu-hardware.nix`：内核、固件、根文件系统和启动参数。
- `modules/system/tb321fu-btrfs.nix`：userdata 的 Btrfs 布局、root wipe 和挂载。
- `modules/system/tb321fu-boot-slot.nix`、`tb321fu-reboot.nix`：启动槽和特殊重启流程。
- `pkgs/kernel/`、`pkgs/firmware/`：基础内核源码和固件包。
- 基础启动 loader 和固件由 `images/`、`pkgs/firmware/` 在构建时从上游下载，不在仓库中保存。
- `prebuilt/kernel/`：唯一预编译包缓存。
- `images/`、`tools/`：镜像构建和 aarch64 构建工具。

基础系统不生成可用登录账户；必须由个人层添加用户后才能构建日常系统。

## 个人层

个人层位于 `user/`：

```text
user/
├── flake.nix        # 可选 flake 入口
├── flake.lock
├── default.nix      # channel 系统入口
├── images.nix       # channel 镜像入口
├── result.nix       # channel 共用求值
├── profile.nix      # 个人 NixOS 模块入口
├── config/
│   ├── system/      # 用户、Nix、语言、系统服务、个人基础值
│   ├── startup/     # 服务和应用启用
│   ├── desktop/     # UMBRIEL、输入、主题、XDG
│   └── apps/        # 应用配置入口
├── modules/
│   ├── system/      # 个人持久化
│   ├── hardware/    # 音频、触摸、摄像头、sensors/haptics
│   ├── desktop/     # 桌面实现
│   └── apps/        # DSH、Denial、Droidloom、Steam 等应用集成
├── home/            # UMBRIEL/Noctalia 个人文件
├── pkgs/            # DSH、Denial、Droidloom、字体等个人包
└── resources/       # 字体、Mihomo、个人硬件资源
```

个人层的 `user/profile.nix` 导入 `user/config`。`user/config` 再按 `system`、`startup`、`desktop`、`apps` 四类组合。

### 个人 flake

`user/flake.nix` 固定以下输入：

- `nixpkgs`：NixOS 26.11 基础系统。
- `nixpkgs-unstable`：个人桌面、Noctalia/UMBRIEL 和 DSH 使用的较新包集。
- `deepseek-harness`、`nixkits`：DSH 的固定打包和集成输入。
- `base`：用 `flake = false` 引入仓库根目录的普通 Nix 基础层。

个人 flake 组合基础层和 `user/profile.nix`，输出 `nixosConfigurations.tb321fu` 和 `images.tb321fu`。根目录不提供 flake；flake 只在个人层出现。

### channel 入口

不使用 flake 时：

- `user/default.nix` 返回个人 NixOS 系统；
- `user/images.nix` 返回镜像构建结果；
- `user/result.nix` 共用求值，DSH/NixKits 来源使用 `builtins.fetchGit` 固定 revision。

channel 模式使用 `<nixpkgs>` 和 `<nixpkgs-unstable>`。完整个人桌面通常需要 unstable channel；如果只配置一个 channel，需要显式把两个参数指向同一包集或调整参数。

## 目录职责

### 基础模块：`modules/`

`modules/` 只保留启动到 tty 所必需的基础模块：

- 硬件基础：内核、固件、根文件系统和启动参数。
- userdata Btrfs 布局和 root wipe。
- 启动槽和重启逻辑。

`modules/` 不包含持久化、用户、音频、触摸、摄像头、桌面、主题、输入法、应用、sensors/haptics 或 DSH。个人持久化位于 `user/modules/system/tb321fu-persistence.nix`；音频、触摸、摄像头等个人硬件配置位于 `user/modules/hardware/tb321fu-hardware-extras.nix`。

### 个人配置：`user/config/`

- `system/`：用户、密码策略、主机名、语言、时区、系统服务、个人基础包和 Nix 设置。
- `startup/`：服务和应用启用清单。
- `desktop/`：UMBRIEL 会话、Greeter、显示、输入法、Qt、XDG 和主题入口。
- `apps/`：应用模块的导入和本机应用配置入口。

模块提供实现和选项；具体值放在 `user/config/`。

### 个人模块：`user/modules/`

- `desktop/`：UMBRIEL、输入法等桌面实现。
- `apps/`：DSH、Denial、Droidloom、Steam、Flatpak、Mihomo 等应用的集成。
- `hardware/`：音频、触摸、摄像头、sensors、haptics 和 userland。
- `system/`：个人持久化路径和用户 home 映射。

### 静态资源：`resources/` 与 `user/resources/`

- `resources/`：基础启动链、固件。
- `user/resources/`：字体、Mihomo 公开数据、UCM/WirePlumber、触摸/摄像头/sensors/haptics 规则。

两者都不保存编译后的 `*.pkg.tar.zst`。Droidloom、Denial 和 Denial 应用由 `user/pkgs/` 中的 `fetchurl` 从上游下载；Denial 应用使用官方 `packages.denialwm.org/phone/aarch64`，因为其 GitHub 仓库没有发布 Arch 包资产。

### 预编译内核：`prebuilt/kernel/`

这是仓库内唯一的预编译包缓存。它包含一个内核输出的本地 Nix binary cache：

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

- 只缓存内核包本身，缓存约 19 MB，展开约 214 MiB，作为普通 Git 文件保存。
- 内容为 aarch64 7.3.9 内核的 `Image`、`System.map` 和 DTB 等输出；不包含 `linux-modules-shrunk`、initrd 构建输入、DSH 或其他自建包。
- 缓存使用 `tb321fu-kernel-1` 签名。公钥写在 `base/prebuilt-kernel.nix`，私钥不提交。
- `base/prebuilt-kernel.nix` 用 `builtins.path` 把缓存加入 store 并作为本地 substituter，因此不依赖仓库 clone 的位置。
- 修改内核源码、配置或补丁后，必须重新构建内核、签名并写入 `prebuilt/kernel/`，同时移除旧缓存条目；公钥变化时更新基础配置。
- 该缓存只解决内核重编问题；修改 initrd 仍可能需要宿主机上的完整 initrd 构建输入。

详细维护命令见 `AGENTS.md`。

### 包：`pkgs/` 与 `user/pkgs/`

- `pkgs/kernel`、`pkgs/firmware` 是基础包。
- `user/pkgs/` 是个人包：DSH、Denial、Droidloom、Steam、字体和桌面辅助包等。
- 内核源码固定在 `pkgs/kernel`，常规配置变化不会改变内核 derivation。
- DSH 使用 `user/pkgs/dsh.nix` 以及 `deepseek-harness` / `nixkits` 固定输入；个人 flake 从固定输入构建，channel 模式使用 `fetchGit` 固定 revision。

### 镜像与工具

`images/` 负责 super、Btrfs rootfs 和启动镜像构建；镜像输出不提交，放在 `images/out/`。`tools/build-image.sh` 默认使用个人 flake；设置 `TB321FU_IMAGE_MODE=channel` 时使用 `user/images.nix`。

`tools/nix-aarch64.sh` 在私有 chroot store 中配合 qemu 构建 aarch64 输出。

## 启动、文件系统与持久化

设备使用 userdata 分区上的 Btrfs，并划分为根、Nix、persistent 和 home 相关子卷。`/home` 是独立的 home 子卷；根和 home 的清理与 `/persistent` 中的数据分离。

基础层负责 Btrfs 布局和 root wipe；个人层负责用户、home 持久化列表和应用状态。启动链使用 raw 启动条目：内核、initrd 和 DTB 分别放置，不使用 UKI；启动条目由镜像构建生成。登录和桌面会话由 `user/config/desktop`、`user/config/startup` 及个人模块决定。

## 构建与验证

宿主机环境是 `x86_64-linux`；aarch64 输出通过 `tools/nix-aarch64.sh` 构建，不要直接在宿主机裸跑 aarch64 输出。

基础入口：

```bash
nix-instantiate --eval --strict -E \
  'let r = import ./default.nix {}; in r.system.config.system.build.toplevel.drvPath'
```

个人 flake：

```bash
nix eval --raw ./user#nixosConfigurations.tb321fu.config.system.build.toplevel.drvPath
```

个人 channel：

```bash
nix-instantiate --eval --strict ./user/default.nix -A config.system.build.toplevel.drvPath
```

镜像：默认 flake 模式运行 `tools/build-image.sh`；channel 模式设置 `TB321FU_IMAGE_MODE=channel`。平板本地 rebuild 使用 `sudo nixos-rebuild switch --flake /etc/nixos/user#tb321fu` 或 `sudo nixos-rebuild switch -f /etc/nixos/user/default.nix`。

预编译内核只覆盖内核输出；其他自建包和 initrd 仍按 Nix 的依赖关系处理。DSH 完整构建尚未端到端验证。

## AI 安装

任何能读写文件、执行命令或操作设备的 AI 都可以按 README 的提示词负责全部安装步骤。AI 应读 `README.md` 和 `AGENTS.md`，确认用户选择 flake 还是 channel，检查 TB321FU、bootloader、备份、`adb`/`fastboot` 和设备槽位，编辑个人层，制作镜像，并在用户授权或确认后刷入。AI 不得把密码、密钥、Wi-Fi 配置提交进仓库；不得刷错设备。

## 私有配置与安全边界

- Mihomo `config.yaml` 不入库，运行期位于 `/persistent/var/lib/mihomo-config/config.yaml`。镜像只预置公开 geodata。
- `secrets/` 和 `private/` 不提交；代理节点、Wi-Fi 密码、密钥和 DSH 登录凭据属于运行期私有数据。
- 预编译内核缓存签名私钥不进入仓库；公钥只用于验证缓存内容。
- `resources/` 和 `user/resources/` 都不保存 `pkg.tar.zst`；Droidloom、Denial 的 Arch 包从官方 GitHub release 下载，Denial 应用从官方包仓库下载。
- 根目录不提供 flake；个人内容不回写基础层。

## 已知限制

- 基础层没有用户，不能直接登录；必须定制个人层。
- 预编译内核缓存不含内核模块、initrd 输入和 DSH；克隆仓库后这些部分仍需要构建输入或在本机构建。
- DSH 的完整 aarch64 构建尚未在本机端到端验证。
- 修改 initrd 仍可能需要构建机和完整构建输入。
- 刷机会擦除 userdata；首次刷入前务必解锁 bootloader 并备份。
