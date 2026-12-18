# tb321fu-nixos

Lenovo Legion Y700 2025（TB321FU / SM8650）的 NixOS 26.11 配置。仓库分为两层：

- **基础层**：不需要 flake，也不需要先有用户；只够把平板启动到 tty。基础层不能直接拿来登录使用。
- **个人层**：在 `user/` 下定制定制，负责用户、桌面、应用、DSH、持久化和个人资源。个人层可以**使用 flake**，也可以**不使用 flake 而使用 channel**，由你选择。

## 推荐：让 AI 帮你安装

这个仓库的配置项较多。最省事的方式是让 AI 读仓库、问你几个选择，然后替你完成配置、制作镜像、刷入和首次验证。**任何能读写文件和执行命令的 AI 都可以使用**（DSH、Claude Code、Codex、IDE 内置 AI 等）；如果它不能执行命令，也可以让它给出逐步命令由你执行。

把下面这段直接发给 AI：

```text
请阅读本仓库的 README.md 和 AGENTS.md，帮我把这台 TB321FU 安装成我的系统。
你可以负责全部步骤：检查环境、备份数据、询问我的定制选择、修改 user/ 配置、选择使用 flake 还是 channel、制作镜像、刷入，以及首次开机验证。
开始前请一次问清我的用户名、密码、桌面/应用选择和是否使用 flake；如果我明确授权，你可以直接刷机。
刷机前先核对设备型号和 boot slot；不要把密码、密钥、Wi-Fi 配置提交进仓库。
```

AI 可以负责全部安装流程；仓库建议在清空 userdata、刷机这类不可逆操作前确认一次，除非你已经在提示词里明确授权它直接执行。AI 打不开文件或不能运行命令时，你应该让它先给出计划，再按它的命令操作。

## 手动安装

### 1. 准备

- 一台 x86_64 Linux 构建机，安装支持 flakes 的 Nix；下文命令需要 `git`。
- 一台 TB321FU；USB 线、`adb` 和 `fastboot`。
- 平板 bootloader 已解锁；数据已备份。刷机会清空 userdata。
- 制作镜像需要网络和较大磁盘空间；首次构建会比较久。
- 如果使用 channel 方式，还需要在构建机上配置 `nixpkgs` 和 `nixpkgs-unstable` 两个 channel。

### 2. 克隆仓库

```bash
git clone https://github.com/Aohgga/tb321fu-nixos.git
cd tb321fu-nixos
```

### 3. 改成自己的系统

根目录的 `default.nix` 是基础层，不包含用户，不能直接使用；必须编辑 `user/` 下的个人配置后才会生成可用的系统。

在 GitHub 上 fork 仓库并 clone 自己的 fork，或者直接修改本地仓库。要定制的入口：

- `user/config/system/default.nix`：用户、密码、主机名、时区、语言、系统包、硬件值等。
- `user/config/startup/`：启用哪些服务和应用。
- `user/config/desktop/`、`user/home/`：UMBRIEL/Noctalia、输入法、主题和桌面点文件。
- `user/modules/`：桌面、应用、个人硬件扩展等非基础模块。
- `user/pkgs/`、`user/resources/`：个人包、个人静态资源。
- `user/flake.nix`：选择 flake 时的个人入口，输入固定。
- `user/default.nix`、`user/images.nix`：选择 channel 时的个人系统入口和镜像入口。

`aohg` 这个用户名还出现在部分桌面、持久化、输入和应用模块里。最简单是保留用户名只改密码；如果要换用户名，全局搜索 `aohg` 并逐处修改，再构建验证。

不要提交 Mihomo 配置、Wi-Fi 密码、密钥或真实登录凭据。基础层没有默认用户，也不包含 DSH、Noctalia、Denial、Droidloom 等个人内容；这些都在 `user/` 里。

### 4. 制作镜像

使用 flake 时，Nix 只能看到 git 可见的文件，先执行：

```bash
git add .
./tools/build-image.sh
```

不使用 flake 时，构建机需要先配置两个 channel：

```bash
sudo nix-channel --add https://channels.nixos.org/nixos-26.11/nixpkgs nixpkgs
sudo nix-channel --add https://channels.nixos.org/nixpkgs-unstable/nixpkgs nixpkgs-unstable
sudo nix-channel --update
TB321FU_IMAGE_MODE=channel ./tools/build-image.sh
```

脚本会生成：

```text
images/out/boot.img
images/out/super.img
images/out/rootfs.img
images/out/flash.sh
images/out/SHA256SUMS
```

内核已经预编译并随仓库提供，不需要先编译内核。首次构建会下载系统包和 Droidloom/Denial 官方包，耗时较长。使用 flake 时，修改后未加入 git 的新文件 Nix 看不到，因此构建前要 `git add .`。

### 5. 刷入

先备份数据并确认 bootloader 已解锁，然后：

```bash
cd images/out
./flash.sh
```

脚本会要求输入 `YES` 确认。它会选择当前 boot slot 刷入 `boot.img`，刷入 `super.img`，并用 `rootfs.img` 覆盖 `userdata`；**userdata 会被清空**。也可以按脚本末尾的提示手动使用 `adb`/`fastboot`。

### 6. 首次使用

1. 开机进入系统启动菜单，选择 NixOS。
2. 第一次启动可能较慢；root/home 会被初始化，持久数据位于 `/persistent`。
3. 开机自动登录 `aohg` 到锁定的 Denial；默认密码 `nixos`。解锁后尽快执行 `passwd` 改密码。
4. 连接 Wi-Fi，检查网络和显示方向。
5. 需要切换桌面时，在应用菜单选择 `Switch to UMBRIEL` / `Switch to Denial`，或执行 `systemctl --no-block start tb321fu-session-switch@umbriel.service` / `tb321fu-session-switch@denial.service`。
6. 需要 Android 应用时执行 `droidloomctl start`，首次按提示完成 Droidloom 初始化。
7. DSH 已安装，终端命令是 `dsh`。
8. UMBRIEL 顶栏的键盘按钮（或右下角热区、`Mod+Alt+K`）开关 Squeekboard 屏幕键盘（终端布局含 Ctrl/Alt/Shift）；Kitty 默认使用 fish，其他终端的 shell 不变。
9. 系统启用了 zram 压缩交换区，大小为可见内存（MemTotal）的 100%。
10. Denial 的 Camera 应用由 Phonewave 的 `braun` 服务提供；可预览和拍照，但目前没有 TB321FU 的镜头校准，颜色尚未调校。
11. UMBRIEL 已安装 AntiMicroX 并设为自启动（`--tray --eventgen uinput`）；打开它配置手柄到键盘/鼠标的布局即可，不需要 Steam。只有使用 X11/XTest 事件生成时才需要 UMBRIEL 的 `x11_input_allow`。

这台设备的 16GB 物理内存中约 2.4GiB 被高通平台固件、安全世界、多媒体等保留，Linux 可见内存约 13.63GiB；zram 不会增加可见内存。`fastfetch` 的电池行隐藏了电池型号，只显示电量、剩余时间和充放电状态。

如果改过用户名或初始密码，请使用你自己的值。

### 7. 之后修改系统

仓库在平板上位于 `/etc/nixos` 时：

```bash
cd /etc/nixos
git pull
# 修改 user/ 下的配置
```

使用 flake 时：

```bash
git add .
sudo nixos-rebuild switch --flake /etc/nixos/user#tb321fu
```

不使用 flake 时：

```bash
sudo nixos-rebuild switch -f /etc/nixos/user/default.nix
```

不想在平板上构建时，就修改构建机上的仓库，重新制作镜像并刷入。修改 initrd 仍需要构建机或完整的 initrd 构建输入；内核升级属于维护操作，见 `AGENTS.md`。

## 预编译内核

仓库自带一个已验证的预编译内核，放在 `prebuilt/kernel/`：

- 内核版本 7.3.9，目标架构 aarch64。
- 缓存约 19 MB；系统构建会自动使用它，普通用户不需要执行任何内核编译步骤。
- 只包含内核本身，不包含内核模块、initrd 构建输入、DSH、Droidloom 或 Denial。
- 更换内核源码、配置或补丁属于维护操作；具体流程放在 `AGENTS.md`。

## 目录

| 路径 | 用途 |
|---|---|
| `default.nix` | 基础层入口，不使用 flake，不含用户 |
| `base/` | 基础系统配置和预编译内核设置 |
| `modules/` | 基础模块：硬件、Btrfs、boot-slot、reboot |
| `pkgs/` | 基础内核和固件 |
| `resources/` | 资产来源与校验值说明（启动和固件由构建时下载，不提交） |
| `prebuilt/kernel/` | 预编译内核的本地 Nix 缓存 |
| `images/` | super、rootfs 和启动镜像构建 |
| `tools/` | 构建、检查和镜像脚本 |
| `user/flake.nix` | 个人层的可选 flake 入口 |
| `user/default.nix` | 个人层的 channel 系统入口 |
| `user/images.nix` | 个人层的 channel 镜像入口 |
| `user/config/` | 个人系统、启动、桌面和应用配置 |
| `user/modules/` | 个人桌面、应用、硬件扩展和持久化模块 |
| `user/home/` | UMBRIEL/Noctalia 的个人配置和点文件 |
| `user/pkgs/` | 个人包，包括 DSH、Denial、Droidloom |
| `user/resources/` | 个人字体、Mihomo 资源和硬件资源 |
| `secrets/`、`private/` | 私有材料，不提交 |

基础层没有默认用户，也没有 DSH、Noctalia 或桌面；这些内容必须由个人层引入。根目录不放 flake，flake 只在 `user/flake.nix`。

## 限制

- 基础层不能直接使用；必须先完成个人定制。
- 预编译缓存只有内核；其他自建包、DSH 和 initrd 构建输入仍需网络或本地构建。
- Droidloom、Denial 和 Denial 应用的包在构建时从上游下载，首次构建需要网络。
- DSH 的完整 aarch64 构建尚未完成端到端验证。
- 修改 initrd 仍可能需要构建机和完整构建输入。
- 刷机会擦除 userdata；首次刷入前务必解锁 bootloader 并备份。

## 私有配置

Mihomo 的 `config.yaml` 不在仓库中；平板运行期配置位于：

```text
/persistent/var/lib/mihomo-config/config.yaml
```

镜像只预置公开的 `GEOIP.metadb` 和 `GEOSITE.dat`。`secrets/`、`private/` 和 `user/resources/mihomo/config.yaml` 都不提交；代理节点、Wi-Fi 密码、密钥和 DSH 登录凭据也不要放进仓库。

## 参考项目与上游

- [aohg-nixos](https://github.com/Aohgga/aohg-nixos)：模块分层、启动清单、UMBRIEL/Noctalia 用户配置、持久化和打包约定。
  `user/pkgs/mouselook` 也来自该仓库的 `dinit/pkgs/mouselook`。
- [Armada](https://github.com/enij90/armada-tb321fu)：设备支持、启动链和硬件配置；
  自有代码 GPL-2.0-or-later，专有固件放在独立仓库。
- [Droidloom](https://github.com/denialwm/droidloom)、[Denial](https://github.com/denialwm/denial)、[denial-apps](https://github.com/denialwm/denial-apps)、[Phonewave](https://github.com/denialwm/phonewave)、[denial-gaming](https://github.com/denialwm/denial-gaming)：设备应用、启动器和应用负载。
- Linux 7.3.9 内核、DTS 和补丁：Armada TB321FU、GUF296 以及 `pkgs/kernel/PATCHES.md` 中列出的上游工作。

上游来源见 `docs/legacy-README.md`；许可证全文和逐项声明见 `LICENSE.md`、`LICENSES/`、`THIRD_PARTY_NOTICES.md` 和 `PROPRIETARY.md`。

## 许可

本仓库自有代码按 GPL-3.0-or-later 授权；从 Denial、Droidloom 和 Squeekboard 改编的文件也按该许可证授权。Armada 的 GPL-2.0-or-later 代码可以被包含。内核补丁/DTS 和第三方组件各自保留其许可证，详见 [LICENSE.md](LICENSE.md)（中文默认）/[LICENSE.en.md](LICENSE.en.md)（English）和 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)/[THIRD_PARTY_NOTICES.en.md](THIRD_PARTY_NOTICES.en.md)。

Lenovo/Qualcomm 固件和部分 GUF296 启动/传感器/振动资产没有开源许可；它们不在仓库中保存，而是在构建时从上游下载。详见 [PROPRIETARY.md](PROPRIETARY.md)/[PROPRIETARY.en.md](PROPRIETARY.en.md)。

## 维护

普通用户不需要阅读以下文件。维护人员或 AI 在改系统、内核缓存、测试或发布前阅读：

- `AGENTS.md`：维护规则、AI 安装流程、构建/测试、内核缓存维护、包来源和 AI 工作边界。
- `docs/design.md`：系统结构和设计说明。
- `skills/tb321fu-nixos/SKILL.md`：仓库级 AI skill。
- `tools/check.sh`：自动检查脚本。
