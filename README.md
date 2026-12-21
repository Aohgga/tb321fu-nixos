# tb321fu-nixos

Lenovo Legion Y700 2025（TB321FU / SM8650）的 NixOS 26.11 配置，采用标准 NixOS 配置结构：

- 根目录 `flake.nix` 定义 `nixosConfigurations.tb321fu`；
- `configuration.nix` 是配置入口，`hardware-configuration.nix` 导入硬件模块；
- `modules/` 放复杂实现，`config/` 只放启用开关和可修改的值；
- `images/` 继续负责 `boot_a` 的 U-Boot、`super` 和 rootfs 镜像。

设备专用的 `boot_a`/U-Boot 启动链保留；其余配置按标准 NixOS 的 flake + configuration 结构组织。

> **警告：本配置使用 Mech 风格的 impermanence（方案来自 [aohg-nixos](https://github.com/Aohgga/aohg-nixos) 仓库）。每次开机都会清空 `/` 和 `/home`，只有白名单路径会保留。**
>
> 把项目、下载或笔记放在未列入白名单的目录（例如 `/home/aohg/my-project`、`/root`、`/tmp`、`/etc` 下未列出的文件），重启后都会消失。完整列表、机制和刷机影响见[文件持久化](#文件持久化impermanence)。刷写镜像还会清空整个 `userdata`，包括所有持久数据。

## 文件持久化（impermanence）

这个系统不是普通的持久化 NixOS 根文件系统。持久化采用 **Mech 风格的 impermanence**，方案来自 [aohg-nixos](https://github.com/Aohgga/aohg-nixos) 仓库，本仓库为 TB321FU 做了适配。`userdata` 上的 Btrfs `root` 和 `home-root` 子卷在每次启动的 initrd 阶段被清空，随后由 `tb321fu-persistence` 按白名单 bind 到 `/persistent` 和 `/persist-home`。因此：

### 会保留

- 系统目录：`/etc/NetworkManager/system-connections`、`/etc/tuned`、`/usr/lib/droidloom`、`/usr/share/guestos`、`/var/lib/AccountsService`、`/var/lib/bluetooth`、`/var/lib/denial-fex-guestos`、`/var/lib/droidloom`、`/var/lib/flatpak`、`/var/lib/private/mihomo`、`/var/lib/mihomo-config`、`/var/lib/NetworkManager`、`/var/lib/noctalia-greeter`、`/var/lib/nixos`、`/var/lib/systemd/backlight`、`/var/lib/udisks2`、`/var/lib/upower`。
- 系统文件：`/etc/machine-id`。`/var/lib/noctalia-greeter` 整个目录持久化，保存 Greeter 的 `sync.toml`、同步壁纸和上次会话等；`greeter.toml` 每次由 NixOS 生成。
- 家目录目录（相对 `~`）：`Desktop`、`Documents`、`Downloads`、`Music`、`Pictures`、`Public`、`Templates`、`Videos`、`.config`、`.local/share`、`.local/state`、`.var`、`.ssh`、`.gnupg`、`.steam`。
- 家目录文件：`.bash_history`、`.bashrc`、`.bash_profile`、`.profile`、`.gitconfig`、`.zsh_history`。
- 额外持久位置：`/persistent`、`/persist-home`、`/nix`、`/boot`、`/var/log/journal` 和 SSH host keys。

其中 `/etc/tuned` 保存 TuneD 电源模式，`/var/lib/systemd/backlight` 保存屏幕亮度。

完整来源在 [config/system/persistence/aohg.nix](config/system/persistence/aohg.nix)，实现见 [modules/system/tb321fu-persistence-impl.nix](modules/system/tb321fu-persistence-impl.nix)。

### 会丢失

- `/home` 下未列入上面的目录和文件，包括在 `~` 下新建的项目目录，例如 `~/my-project`、`~/tb321fu-nixos`。
- `/root`、`/tmp`、`~/.cache`。
- `/etc`、`/usr`、`/var` 中未列入白名单的内容。
- 刷入新镜像时的整个 `userdata`（`/nix`、`/persistent`、`/persist-home`、`/home` 都会重建）。

### 使用建议

- 重要文件放到 `~/Documents`、其他家目录白名单目录，或直接放到 `/persistent`；临时文件才放 `/tmp`。
- 仓库放在家目录白名单目录（例如 `~/.config/tb321fu-nixos`）；**不要放在 `~/tb321fu-nixos` 这类未列入白名单的路径**。
- 需要新增持久路径时，编辑 `config/system/persistence/aohg.nix` 的 `systemDirs`/`systemFiles`/`homeDirs`/`homeFiles`，再重建系统；只在磁盘上 `mkdir` 不会让它跨重启保留。
- 可以用 `findmnt /home/aohg/Documents` 等方式确认某个目录是否已经 bind 到持久子卷。
- 内核参数 `tb321fu.no-wipe` 只用于救援时跳过 `/`、`/home` 清理；`tb321fu.no-persistence` 会跳过持久绑定。不要把这当成日常关闭持久化的办法。
- **不要依赖系统自动备份**：`/persistent` 只是跨重启保留，刷机会清空；重要数据仍需自行备份到设备外。

## Droidloom 显示大小与热点

- Droidloom 的 Android UI 大小由 **每单位输出缩放的 DPI** 控制。Denial 设置里的 Droidloom 档位和这里的 `droidloomctl` **共用同一个** `~/.config/droidloom/density-v1.json`，不是 Denial/UMBRIEL 两套独立值。使用：

  ```bash
  droidloomctl dpi 150
  ```

  数值越小，窗口内容越小；160 是 Android 的基准密度。Denial 设置中的 466/396 预设也是写这个文件；在 Denial 重新选择预设会覆盖当前会话的值。
  `tb321fu-droidloom-density` 用户服务会在会话启动时按桌面写入：**Denial 为 195.5，UMBRIEL 为 150**。因此 Denial Settings 或 `droidloomctl` 的临时修改不会永久改变另一会话；下次进入会话时会被重写。该目录属于持久化白名单。
- Droidloom 的 UMBRIEL 服务现在排在 `umbriel.service` 之后启动，并随 `graphical-session.target` 停止，避免 UMBRIEL 的 seat/touch 设备尚未就绪。`After=` 只是排序，不是 `Requires=`；Denial 会话下 UMBRIEL 服务未启动，Droidloom 仍可正常启动（已实测）。若某个会话仍出现无法触摸，可临时执行 `systemctl --user restart droidloom.service` 后重新打开应用。
- UMBRIEL/Noctalia 在 DSI 面板没有 EDID 时会由 wlroots 生成 `(null) (null) (DSI-1)` 的显示描述；这是上游名称回退问题，当前没有修改 UMBRIEL 或 Noctalia。
- UMBRIEL 的 Noctalia 触屏键盘由本地插件 `tb321fu/keypad` 提供：固定 layer 键盘，按键高度 48、根内边距 14、外左右下边距 8、上边距 0；使用交错 QWERTY、F1–F12、数字行、Caps/Shift/Ctrl/Alt/Super、Tab/Esc、Home/End/PgUp/PgDn/Ins/Del、方向键、退格、Enter、123 数字页、符号页和中英切换；按键宽度按可用宽度动态计算，避开左侧 bar 的独占宽度。顶栏 `Keyboard` 按钮和 UMBRIEL 快捷键手动开关，输入框聚焦不会自动弹出。锁屏使用 `lockscreen-keypad@DSI-1` widget，默认隐藏，只显示“显示键盘”按钮，键盘底行收起按钮可再次隐藏。桌面会话内仍使用此 Noctalia 插件键盘；greetd 登录键盘由 Noctalia Greeter 客户端内置（不再启动 Squeekboard）。插件不修改 UMBRIEL 或 Noctalia。
- NetworkManager 热点依赖 `dnsmasq` DHCP/DNS 服务，已将其加入 NetworkManager 的运行 PATH。现在可直接在系统网络设置中创建热点，或使用 `nmcli device wifi hotspot ifname wlp1s0 ...`；WCN7850 的 AP 模式已由 NetworkManager 识别为可用。**Denial Settings 里的 Hotspot 行是上游 denial-apps 的占位项**（其 README 明确写着尚未实现），不能从那里开关；需要使用热点时请用 `nmcli`。

## 作为 flake 模块复用

这个仓库的 flake 除了 `nixosConfigurations.tb321fu` 和 `images.tb321fu`，还导出可以供其他 NixOS flake 引用的模块：

- `nixosModules.tb321fu`（也作为 `nixosModules.default`）：导入 `base.nix` 中的 TB321FU 设备/功能模块，**不导入 `config/` 的主机默认值**。需要自己定义 `tb321fu.primaryUser.name`、`networking.hostName`、`system.stateVersion` 等主机选项；UMBRIEL/Noctalia 等包需要由宿主提供对应的 overlay/版本，功能开关如 `tb321fu.desktop.umbriel.enable`、`programs.droidloom.enable` 也按需开启。
- `nixosModules.tb321fuFull`：导入完整的 `configuration.nix`，同时带上 `nix-flatpak` 和 `qtengine` 模块，并注入本仓库的内核和 unstable 包；适合直接把仓库配置作为一个完整 host 使用。
- `overlays.default`：本仓库 `config/system/core/overlays.nix` 的包 overlay，供使用 `nixosModules.tb321fu` 的宿主复用；`tb321fuFull` 已自动带上。

在其他 flake 中使用时，大致如下（`nixpkgs` 的版本和 `follows` 由宿主决定）：

```nix
{
  inputs.tb321fu.url = "github:Aohgga/tb321fu-nixos";

  outputs = { self, nixpkgs, tb321fu, ... }: {
    nixosConfigurations.tb321fu = nixpkgs.lib.nixosSystem {
      system = "aarch64-linux";
      modules = [
        tb321fu.nixosModules.tb321fu
        ./hosts/tb321fu/default.nix
      ];
    };
  };
}
```

使用上面的设备模块时，`hosts/tb321fu/default.nix` 至少需要声明基本主机选项，例如：

```nix
{ config, lib, ... }:
{
  nixpkgs.hostPlatform = "aarch64-linux";
  networking.hostName = "tb321fu";
  system.stateVersion = "26.11";
  nixpkgs.config.allowUnfree = true;
  tb321fu.primaryUser.name = "aohg";

  # 按需开启；这些在 base 模块里默认是关闭的。
  # tb321fu.desktop.umbriel.enable = true;
  # tb321fu.desktop.session.enable = true;
  # programs.denial.enable = true;
  # programs.droidloom.enable = true;
}
```

`nix-flatpak`、`qtengine` 和相应的桌面/应用模块需要宿主自己导入或用自己的配置；`tb321fuFull` 不需要额外步骤，但会同时设置主机名、`system.stateVersion` 等，适合独立成为一个 host。

## 推荐：让 AI 帮你安装

这个仓库的配置项较多。最省事的方式是让 AI 读仓库、问你几个选择，然后替你完成配置、制作镜像、刷入和首次验证。**任何能读写文件和执行命令的 AI 都可以使用**（Claude Code、Codex、IDE 内置 AI 等）；如果它不能执行命令，也可以让它给出逐步命令由你执行。

把下面这段直接发给 AI：

```text
请阅读本仓库的 README.md 和 AGENTS.md，帮我把这台 TB321FU 安装成我的系统。
你可以负责全部步骤：检查环境、备份数据、询问我的定制选择、修改配置、制作镜像、刷入，以及首次开机验证。
开始前请一次问清我的用户名、密码、桌面/应用选择和是否使用 flake；如果我明确授权，你可以直接刷机。
刷机前先核对设备型号和 boot slot；不要把密码、密钥、Wi-Fi 配置提交进仓库。
特别注意这个系统使用 impermanence：/ 和 /home 每次启动会清空，只保留持久化白名单；不要把我的文件放在未经配置的路径。
```

AI 可以负责全部安装流程；仓库建议在清空 userdata、刷机这类不可逆操作前确认一次，除非你已经在提示词里明确授权它直接执行。AI 打不开文件或不能运行命令时，你应该让它先给出计划，再按它的命令操作。

## 手动安装

### 1. 准备

- 一台 x86_64 Linux 构建机，安装支持 flakes 的 Nix；下文命令需要 `git`。
- 一台 TB321FU；USB 线、`adb` 和 `fastboot`。
- 平板 bootloader 已解锁；数据已备份。刷机会清空 userdata。
- 先阅读上面的[文件持久化](#文件持久化impermanence)：刷机和日常重启会清空未列入白名单的文件。
- 制作镜像需要网络和较大磁盘空间；首次构建会比较久。

### 2. 克隆仓库

```bash
git clone https://github.com/Aohgga/tb321fu-nixos.git
cd tb321fu-nixos
```

### 3. 改成自己的系统

在 GitHub 上 fork 仓库并 clone 自己的 fork，或者直接修改本地仓库。要定制的入口：

- `configuration.nix`：系统配置入口，导入 `hardware-configuration.nix`、启动模块和 `config/`。
- `hardware-configuration.nix`：导入 TB321FU 硬件和 Btrfs 模块。
- `config/system/core/`：主用户、Nix 设置、环境、overlay。
- `config/system/locale/`、`config/system/network/`：时区/语言、网络。
- `config/apps/<分类>/`：按 freedesktop 分类的应用包。
- `config/startup/`：启用哪些服务和应用。
- `config/desktop/`：UMBRIEL/Noctalia、输入法、主题；`home/`：仅按类似 Stow 的包布局保存桌面与应用点文件，不使用 stow 命令，也不由 Nix 部署。
- `modules/`：启动链、硬件和各功能封装的实现；每个功能通过 `tb321fu.*.enable` 在 `config/` 开启。
- `pkgs/`、`resources/`：包和静态资源。

`aohg` 这个用户名还出现在部分桌面、持久化、输入和应用模块里。最简单是保留用户名只改密码；如果要换用户名，全局搜索 `aohg` 并逐处修改，再构建验证。

不要提交 Mihomo 配置、Wi-Fi 密码、密钥或真实登录凭据。

### 4. 制作镜像

Nix 只能看到 git 可见的文件，先执行：

```bash
git add .
./tools/build-image.sh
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

脚本会要求输入 `YES` 确认。它会选择当前 boot slot 刷入 `boot.img`，刷入 `super.img`，并用 `rootfs.img` 覆盖 `userdata`；**userdata 会被清空，包括 `/persistent` 和 `/persist-home` 中的数据**。也可以按脚本末尾的提示手动使用 `adb`/`fastboot`。

### 6. 首次使用

1. 开机进入系统启动菜单，选择 NixOS。
2. 每次启动都会重新初始化 `/` 和 `/home`；只有上面的持久化白名单会保留。第一次启动可能较慢。
3. 开机由 greetd 显示 UMBRIEL 登录界面（Noctalia Greeter）。确认用户 `aohg` 并输入密码（默认 `nixos`）登录；点击密码输入框时登录键盘才弹出，点键盘上的 `Hide` 可收起、再点输入框会重新打开，登录面板不会因键盘上移。数字和符号在 `?123`、`#+=` 页。右下角有电源/重启按钮，登录后尽快执行 `passwd` 改密码。
4. 连接 Wi-Fi，检查网络和显示方向。
5. 登录 greeter 由独立的 UMBRIEL compositor 运行；登录成功后切换到 `aohg` 自己的 UMBRIEL/Noctalia 会话。旧的 SDDM 自动登录、自动锁屏和 `Switch to UMBRIEL` / `Switch to Denial` 入口已移除；Denial 会话启动时不再加 `--start-locked`。
6. 需要 Android 应用时执行 `droidloomctl start`，首次按提示完成 Droidloom 初始化。
7. 进入 UMBRIEL 后，顶栏的键盘按钮手动开关 Noctalia 触屏键盘；锁屏默认只显示“显示键盘”按钮。Noctalia 的 Settings → Security → Noctalia Greeter 可以用 `Sync Now` 把当前配色、字体和输出排列同步到登录界面；本机已为 `aohg` 配置免密同步。`Auto-Sync Greeter` 当前未开启，需要自动同步时在该页打开。Kitty 默认使用 fish，其他终端的 shell 不变。
8. 系统启用了 zram 压缩交换区，大小为可见内存（MemTotal）的 100%。
9. Denial 的 Camera 应用由 Phonewave 的 `braun` 服务提供；可预览和拍照，但目前没有 TB321FU 的镜头校准，颜色尚未调校。
10. UMBRIEL 已安装 AntiMicroX 并设为自启动（`--tray --eventgen uinput`）；打开它配置手柄到键盘/鼠标的布局即可，不需要 Steam。只有使用 X11/XTest 事件生成时才需要 UMBRIEL 的 `x11_input_allow`。
11. 电源菜单可执行 `/run/current-system/sw/bin/tb321fu-antimicrox-toggle` 开关 AntiMicroX：运行时以 `--tray --eventgen uinput` 启动，再次执行则结束进程。

这台设备的 16GB 物理内存中约 2.4GiB 被高通平台固件、安全世界、多媒体等保留，Linux 可见内存约 13.63GiB；zram 不会增加可见内存。`fastfetch` 的电池行隐藏了电池型号，只显示电量、剩余时间和充放电状态。

如果改过用户名或初始密码，请使用你自己的值。

### 7. 之后修改系统

在平板上进入持久化的仓库目录，例如 `~/.config/tb321fu-nixos`；`~/tb321fu-nixos` 等未列入白名单的家目录路径会在重启后消失：

```bash
cd /path/to/tb321fu-nixos
git pull
# 修改 configuration.nix、config/ 或 modules/
```

```bash
git add .
sudo nixos-rebuild switch --flake .#tb321fu
```

不想在平板上构建时，就修改构建机上的仓库，重新制作镜像并刷入。修改 initrd 仍需要构建机或完整的 initrd 构建输入；内核升级属于维护操作，见 `AGENTS.md`。

## 预编译内核

仓库自带一个已验证的预编译内核，放在 `prebuilt/kernel/`：

- 内核版本 7.3.9，目标架构 aarch64。
- 缓存约 21 MB；系统构建会自动使用它，普通用户不需要执行任何内核编译步骤。
- 内核已启用 BTF、sched_ext 和 Lenovo Sys-Temp/Thermal Control；系统默认运行
  `scx_loader`（`scx_lavd`）。
- 只包含内核本身，不包含内核模块、initrd 构建输入、Droidloom 或 Denial。
- 更换内核源码、配置或补丁属于维护操作；具体流程放在 `AGENTS.md`。
- Sys-Temp 当前使用主线可用温区作为监听源，温度是近似值；原厂 ADC 热区和
  热策略 HAL 尚未移植。完整维护记录见 `docs/experience.md`。

## 目录

| 路径 | 用途 |
|---|---|
| `flake.nix` | 根 flake，定义 `nixosConfigurations.tb321fu`、`images.tb321fu`、可复用的 `nixosModules` 和 `overlays` |
| `configuration.nix` | 完整主机配置入口（`base.nix` + `config/`） |
| `base.nix` | TB321FU 设备和功能模块集合，供 `nixosModules.tb321fu` 复用 |
| `hardware-configuration.nix` | 导入硬件和文件系统模块 |
| `config/` | 系统、启动、桌面、应用和持久化配置值；配置特色与边界见 [config/README.md](config/README.md) |
| `modules/` | 启动链、硬件和各功能模块实现 |
| `pkgs/` | 内核、固件和其他包 |
| `home/` | 类 Stow 包布局的应用点文件；不使用 stow，Nix 不部署 |
| `resources/` | 资产来源与校验值说明（启动和固件由构建时下载，不提交） |
| `prebuilt/kernel/` | 预编译内核的本地 Nix 缓存 |
| `images/` | super、rootfs 和启动镜像构建 |
| `tools/` | 构建、检查和镜像脚本 |
| `secrets/`、`private/` | 私有材料，不提交 |

## 限制

- 预编译缓存只有内核；其他自建包和 initrd 构建输入仍需网络或本地构建。
- 每次启动会清空 `/` 和 `/home`；未列入持久化白名单的文件不会保留，刷机会清空全部 `userdata`。详见[文件持久化](#文件持久化impermanence)。
- 热管理只有内核 Sys-Temp/Thermal Control 和主线温区映射；没有原厂热策略
  HAL。`front_temp`/`back_temp`/`user_temp` 可读，但不参与自动降频。
- 触控只保留手指输入；没有启用 `novatek,pen-support` 和手写笔 MP 测试参数。
- Droidloom、Denial 和 Denial 应用的包在构建时从上游下载，首次构建需要网络。
- 修改 initrd 仍可能需要构建机和完整构建输入。
- 刷机会擦除 userdata；首次刷入前务必解锁 bootloader 并备份。

## 私有配置

Mihomo 的 `config.yaml` 不在仓库中；平板运行期配置位于：

```text
/persistent/var/lib/mihomo-config/config.yaml
```

镜像只预置公开的 `GEOIP.metadb` 和 `GEOSITE.dat`。`secrets/`、`private/` 和 `resources/mihomo/config.yaml` 都不提交；代理节点、Wi-Fi 密码和密钥也不要放进仓库。

## 参考项目与上游

- [aohg-nixos](https://github.com/Aohgga/aohg-nixos)：模块分层、启动清单、UMBRIEL/Noctalia 用户配置、Mech 风格持久化（本仓库 impermanence 的来源）和打包约定。
  `modules/desktop/mouselook` 也来自该仓库的 `dinit/modules/desktop/mouselook`。
- [Armada](https://github.com/enij90/armada-tb321fu)：设备支持、启动链和硬件配置；
  自有代码 GPL-2.0-or-later，专有固件放在独立仓库。
- [Droidloom](https://github.com/denialwm/droidloom)、[Denial](https://github.com/denialwm/denial)、[denial-apps](https://github.com/denialwm/denial-apps)、[Phonewave](https://github.com/denialwm/phonewave)、[denial-gaming](https://github.com/denialwm/denial-gaming)：设备应用、启动器和应用负载。
- Linux 7.3.9 内核、DTS 和补丁：Armada TB321FU、GUF296，以及 `pkgs/kernel/PATCHES-7.3.9.md` 中列出的上游工作；Lenovo 官方开源包 16.1.02.082 提供 6.1.68 参考源码。

上游来源和 bring-up 记录见 `docs/experience.md`；许可证全文和逐项声明见 `LICENSE.md`、`LICENSES/`、`THIRD_PARTY_NOTICES.md` 和 `PROPRIETARY.md`。

## 许可

本仓库自有代码按 GPL-3.0-or-later 授权；从 Denial、Droidloom 和 Noctalia 键盘插件改编的文件也按该许可证授权。Armada 的 GPL-2.0-or-later 代码可以被包含。内核补丁/DTS 和第三方组件各自保留其许可证，详见 [LICENSE.md](LICENSE.md)（中文默认）/[LICENSE.en.md](LICENSE.en.md)（English）和 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)/[THIRD_PARTY_NOTICES.en.md](THIRD_PARTY_NOTICES.en.md)。

Lenovo/Qualcomm 固件和部分 GUF296 传感器/振动资产没有开源许可；它们不在仓库中保存，而是在构建时从上游下载。详见 [PROPRIETARY.md](PROPRIETARY.md)/[PROPRIETARY.en.md](PROPRIETARY.en.md)。

## 维护

普通用户不需要阅读以下文件。维护人员或 AI 在改系统、内核缓存、测试或发布前阅读：

- `AGENTS.md`：维护规则、AI 安装流程、构建/测试、内核缓存维护、包来源和 AI 工作边界。
- `docs/design.md`：系统结构和设计说明。
- `docs/experience.md`：内核、热管理、触控、scx 和持久化的 bring-up 经验。
- `skills/tb321fu-nixos/SKILL.md`：仓库级 AI skill。
- `tools/check.sh`：自动检查脚本。
