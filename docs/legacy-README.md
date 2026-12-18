# TB321FU NixOS 26.11

面向 **Lenovo Legion Y700 2025 / Legion Tab Gen 3（TB321FU，SM8650）** 的 NixOS
镜像配置。系统使用 **KDE Plasma 6 + Plasma Login Manager**，并安装
**Denial**（Wayland compositor）与 **Droidloom**（在 Wayland 窗口中运行 Android
应用）。

设备适配复用两组既有工作：

- [GUF296/tb321fu-linux](https://github.com/GUF296/tb321fu-linux) 及其
  [ubuntu-y700-build-ci](https://github.com/GUF296/ubuntu-y700-build-ci)：
  GRUB/FAT 启动模板、`boot.img`、DTB、传感器/振动 Debian 包、相机栈等。
- [enij90/armada-tb321fu](https://github.com/enij90/armada-tb321fu)：
  基于 GUF296 内核工作的 7.2.6 内核补丁集、TB321FU DTS、固件打包、ALSA UCM、
  WirePlumber、udev 规则等。本项目只把其中 TB321FU 相关的子集移植到了
  Linux 7.3.9。

本项目不重新实现驱动，只做 NixOS 打包、镜像组装和系统集成。

## 镜像组成

| 文件 | 内容 | 刷写位置 |
|---|---|---|
| `boot.img` | GUF296 验证过的 stock boot_a UEFI loader | `boot_a`（或当前活动槽） |
| `super.img` | 256 MiB FAT：GUF296 GRUB/FAT 模板 + 内核 `Image` + NixOS initrd + BOE/CSOT/no-DP DTB + `grub.cfg` | `super` |
| `rootfs.img` | NixOS 26.11 aarch64 ext4 rootfs（最小尺寸，首次启动自动扩容） | `userdata` |

内核为 Linux 7.3.9，补丁集是把 armada 7.2.6 系列中的 TB321FU 子集移植并合并到
7.3.9 后，按子系统分组的 11 个补丁（`pkgs/kernel/patches-7.3.9/`）；原始的 387 个
armada 7.2.6 补丁仍保留在 `pkgs/kernel/patches/` 作参考，但不参与构建。配置在
7.3.9 上用 `defconfig + merge_config` 重新生成并交叉编译。启动链沿用 armada
安装器验证过的路径：
`boot_a` UEFI loader → `BOOTAA64.EFI` → `/boot/grub/grub.cfg` → 标准 GRUB
`devicetree` + `linux` + `initrd`。

系统包含：

- KDE Plasma 6（`services.desktopManager.plasma6`）与 Plasma Login Manager；
- 虚拟屏幕键盘配置（KDE Plasma Keyboard）与 Fcitx 5 中文输入法；
- Denial 0.7.3（Arch aarch64 官方包重打包）及其 NixOS 会话/portal/polkit 集成；
- Denial 手机/平板应用 Calls、Camera、Messages、Sensors（denial-apps
  2026.12.15.r144，Arch aarch64 包重打包；Settings 与 Polkit 随 Denial 包提供）；
- Droidloom aarch64（base 0.1.0-49、runtime/image 0.1.0-66）；
- TB321FU 固件、linux-firmware、Adreno GPU 固件、TB321FU ALSA UCM、WirePlumber 调优；
- GUF296 传感器栈（libssc / hexagonrpc / iio-sensor-proxy）与 AW86937 振动用户态；
- 触摸屏方向校准规则、DMA-heap uaccess 规则。
- A/B 启动槽成功标记服务（原厂 ABL 在 7 次未确认启动后可能丢弃当前槽）。

## 尚未包含

- 相机用户态栈（GUF296 的预编译 libcamera/PipeWire overlay 未打包）。
- armada 特有的控制面服务：`armada-control`、InputPlumber、GPU 电源管理、
  充电限制/充电速度、RTC、USB-C host 模式切换、Legion G9 手柄、
  panel 切换工具等。
- 菜单/亮度/接近传感器到桌面环境的完整桥接（iio-sensor-proxy 服务已配置，
  但桌面侧集成和实机验证尚未做）。
- Droidloom Google Apps（默认未启用；`programs.droidloom.gapps = true` 会从
  GitHub 下载 aarch64 gapps 包）。
- Phonewave 设备服务栈（目前没有 TB321FU 支持）；denial-apps 中 Calls/Messages 的
  dmail、Camera 的 braun、Sensors 的 steinerd 因而均不可用。
- denial-gaming 的 PC 游戏栈（FEX、Wine、DXVK、vkd3d-proton、Steam、FSR NPU）。

## Denial 应用、Phonewave 与 denial-gaming

- 四个应用已安装并出现在应用菜单中，但它们的 Phonewave 后端不在本镜像：
  Calls/Messages 依赖 `dmail`，Camera 依赖 `braun`，Sensors 依赖 `steinerd`。
  TB321FU 是 Wi-Fi-only（没有蜂窝 modem），当前镜像也没有相机用户态栈，传感器
  走 GUF296 的 iio-sensor-proxy 栈而不是 `steinerd`。因此这四个应用目前没有可用的
  数据服务；`messages-notifier` 用户服务也没有自动启用。
- [Phonewave](https://github.com/denialwm/phonewave) 是
  [linux-perpetua](https://github.com/denialwm/linux-perpetua) 的用户态 companion；
  它声明的设备列表没有 TB321FU。整体不适合当前基础镜像，但其中一些通用服务有
  复用价值：`hapticd`（Denial 触觉功能的候选后端）、`zram-swap`、`rtc-offset`。
- [denial-gaming](https://github.com/denialwm/denial-gaming) 是 aarch64 PC 游戏栈
  （FEX/Wine/DXVK/vkd3d-proton/Steam/FSR NPU），不是运行 Denial 的依赖，当前
  未安装；仅在未来需要 PC 游戏时值得参考和打包。当前内核已具备 NTSYNC、
  BINFMT_MISC、FUSE、user namespaces 等基本选项，但 Steam/FEX 的 NixOS 集成
  仍需单独完成。

## 重要限制

- **没有实机验证。** 构建主机是 x86_64，无法在这台平板上测试显示、触摸、
  Wi-Fi、音频、Denial/Droidloom。所有“支持”均为按上游适配代码集成，不代表已实测。
- Denial 与 Droidloom 官方 NixOS 输出都不支持 aarch64。本镜像使用它们的 Arch
  Linux ARM aarch64 包在 Nix 中重打包；可能需要后续调试。
- 内核配置没有 `CONFIG_DEBUG_INFO_BTF` / sched_ext（只影响部分可选特性，
  不影响 NixOS 基本启动）；NixOS 以 `CONFIG_BINFMT_ELF=y` 等基本要求运行。
- 默认镜像启用了 SSH 密码登录，且默认账号密码已知。首次启动后请修改密码、
  删除 SSH 访问或重新构建关闭 SSH。
- 专有固件（Lenovo/Qualcomm）随镜像分发，来源与校验值见 `resources/README.md`。

## 安装后与原 Android 的关系

- 这是**完整替换**，不是双系统：`boot_a`（或当前活动槽）、`super` 和 `userdata`
  都会被改写，Android 系统与数据不再存在。
- 仍然保留原系统的 bootloader、`boot_b`、`vendor_boot`、`dtbo`、`vbmeta`、
  `persist`、modem/ADSP 等底层分区；本镜像不会挂载 Android 的 system 分区。
  原厂 ABL 会通过 GPT 的 A/B 槽属性决定启动哪个 `boot` 槽，并在连续 7 次未确认
  启动后放弃该槽；本项目已加入 `tb321fu-mark-boot-successful.service` 来标记
  当前活动槽（与 armada 的做法一致），避免它日后切回残留的 Android boot 槽。
- 如果当前活动槽不是 a，`images/out/flash.sh` 会读取 `current-slot` 并刷写对应
  的 boot 槽；`super` 和 `userdata` 没有槽后缀。不要只刷 boot 而保留旧
  `userdata`，否则 Android 加密/元数据可能造成混乱。
- 想回退 Android 需要使用 Lenovo LMSA 或自己的原厂分区备份恢复；本镜像不包含
  Android 备份。解锁的 bootloader 会保持解锁，但仍应保留刷机前备份。

## 从 PixelOS / GSI / 地区改版底包切换（例如 TB321FU_OPEN_CRACK）

本镜像不读取 Android GSI 的文件，但保留底层的 ABL/XBL、`vendor_boot`、`dtbo`、
`vbmeta`、`persist`、modem/ADSP 等分区。切换到本镜像时最需要注意的是
**bootloader 锁状态**和**底层固件版本**：

- 当前 PixelOS 9008 包是签名包，可以在 bootloader **锁定**的情况下运行；
  `TB321FU_OPEN_CRACK` 还提供可锁回 BL 的改区包。本镜像的 GUF296 UEFI
  `boot.img` 不属于这套签名体系，**必须解锁 bootloader**。`flash.sh` 会通过
  `fastboot getvar unlocked` 检查并在锁定时中止。解锁（Lenovo `sn.img` 流程）
  会清空数据。
- armada 的 TB321FU 验证基线是 **ZUI 17.5.10.319 ROW**；PixelOS 9008 包内带的是
  **ZUI 17.0.12.044** 原厂固件。底层固件版本和地区组合与本项目测试基线不同，
  因此传感器、相机、音频、充电、面板、Wi-Fi/BT 等行为未验证；如果出现硬件异常，
  建议先通过 LMSA/9008 刷到较新的 ZUI 基线再重试。
- `vendor_boot`（包括 OPEN_CRACK 的改区、root 修改）、`dtbo`、`vbmeta` 和
  `boot_b` 会保留，但本镜像的 GUF296 UEFI + GRUB 启动链不读取 `vendor_boot`。
  不是双系统：活动 `boot` 槽、`super` 和 `userdata` 会被替换，PixelOS 系统和数据
  不再可用；原厂 A/B 槽标记由 `tb321fu-mark-boot-successful.service` 维护。
- **不需要为了“只剩 64G”而专门刷回原地区版本。** 如果 64G 只是当前 PixelOS 的
  `userdata` 文件系统/底包造成的（作者建议清数据恢复），本镜像会完整重写
  `userdata`，NixOS 首启的 ext4 autoResize 会扩展到该分区的实际大小。刷前可以用
  `fastboot getvar partition-size:userdata` 确认真实分区大小；只有 GPT 里的
  `userdata` 分区本身被缩到 64G 时，才需要恢复官方分区表/9008 原厂包。
- PixelOS 和 [TB321FU-GSI-Mods](https://github.com/CharlesGool/TB321FU-GSI-Mods) 的
  适配经验对 TB321FU 有较高参考价值：双马达触觉、手电筒档位、自动亮度、充电限制/
  旁路充电、相机等硬件行为和底层分区/AVB/底包差异均有详细记录，可作为后续补齐
  NixOS 硬件功能的清单。但它们是 Android GSI/vendor 框架补丁，不是 Linux 内核或
  用户态实现，不能直接替代 armada/GUF296 内核与固件适配。

## 当前构建结果（2026-12-16）

在 x86_64 构建机上通过 `tools/build-image.sh` 成功构建并校验：

- `images/out/boot.img`（96 MiB）
- `images/out/super.img`（256 MiB；FAT 中包含内核 Image、42 MB initrd、4 个 DTB，
  以及 GRUB 配置）
- `images/out/rootfs.img`（约 14 GiB 的 ext4 NixOS 闭包）
- `images/out/flash.sh` 与 `images/out/SHA256SUMS`

已验证：`sha256sum -c SHA256SUMS` 通过；`boot.img` 为 Android boot image；
`super.img` 的 FAT 目录、`grub.cfg` 和 DTB 文件存在；`rootfs.img` 的卷标、
`/nix-path-registration`、GRUB 中引用的 NixOS `init` 路径以及四个 Denial
应用包均存在；`tb321fu-mark-boot-successful.service` 已加入系统单元。
上述验证不包含实机启动/刷写。

## 构建

在 x86_64 Linux 上需要：

- 支持 flakes 的 Nix；
- 可用的非特权 user namespace（`unshare -Ur`）；
- 磁盘空间：私有构建 store 与镜像合计需要数十 GB；
- 网络：首次需要访问 `channels.nixos.org`、`cache.nixos.org`、`cdn.kernel.org`。

```bash
cd tb321fu-nixos
./tools/build-image.sh
```

脚本会：

1. 在私有 chroot 构建 store（默认 `~/.cache/tb321fu-nixroot`）中，
   通过 user namespace + 静态 `qemu-aarch64` binfmt 构建 aarch64 包；
2. 构建 `.#images.tb321fu.{boot,super,rootfs}`；
3. 把结果复制到 `images/out/`，并生成 `SHA256SUMS` 与 `flash.sh`。

首次构建会下载/编译内核和整个 NixOS 闭包，耗时很长。若已有静态
`qemu-aarch64`，可用 `TB321FU_QEMU_STATIC=/path/to/qemu-aarch64` 跳过自动获取。
`TB321FU_NIX_STORE` 可修改私有 store 位置。

当前内核表达式按 x86_64 交叉编译设计，所以构建机应为 x86_64。后续可以把内核
表达式改成按 buildPlatform 选择原生/交叉编译，以便纯 aarch64 构建机使用。

也可以直接用标准 Nix flake 输出（在支持 aarch64 构建的机器上）：

```bash
nix build .#images.tb321fu.boot .#images.tb321fu.super .#images.tb321fu.rootfs
```

## 刷机

前置条件：已解锁 bootloader、已备份数据、`adb`/`fastboot` 可用。刷机将清空
`userdata`（Android 及所有个人数据）。

```bash
cd images/out
./flash.sh          # 会要求输入 YES 确认
# 或手动：
adb reboot bootloader
fastboot flash boot_a boot.img
fastboot flash super super.img
fastboot -S 700M flash userdata rootfs.img
fastboot reboot
```

`flash.sh` 会先读取 `current-slot`，自动选择 `boot_a`/`boot_b`；`super` 和
`userdata` 按原分区名刷写。若平板当前活动槽为 b 且出现过异常，可手动确认
`fastboot getvar current-slot` 后再刷对应 boot 槽。

首次启动：

1. Lenovo logo → GRUB 菜单（默认 3 秒）。默认条目使用 **BOE 面板**；
   CSOT 面板黑屏时选择 `CSOT panel` 条目。另有 BOE/CSOT 的
   `no DisplayPort` 测试条目（对应 GUF296 的排障入口）。
2. NixOS 第一次启动会扩展 ext4 到整个 `userdata` 分区并执行初始化，可能较慢。
3. Plasma Login Manager 登录界面：默认会话 Plasma，可切换为 Denial。
4. 默认账号：用户 `nixos`，密码 `nixos`（请立即用 `passwd` 修改）。
5. 默认启用 SSH（用户 `nixos`，密码登录）。调试完成后建议关闭：
   在配置中删除 `services.openssh.enable = true` 或修改密码/密钥。

### Droidloom 第一次启动

登录 Plasma 或 Denial 后打开终端：

```bash
droidloomctl start
```

首次启动会请求管理员认证，创建 `/etc/droidloom`、Android 数据目录和权限规则；
在桌面认证代理中批准即可。之后 Android 会随图形会话启动。若认证对话框不可用，
按上游文档执行：

```bash
sudo /usr/lib/droidloom/droidloom-package-helper setup --uid "$(id -u)" \
  --data-home "${XDG_DATA_HOME:-$HOME/.local/share}" \
  --state-home "${XDG_STATE_HOME:-$HOME/.local/state}"
droidloomctl start
```

常用命令：`droidloomctl applications`、`droidloomctl launch com.android.settings`、
`droidloomctl install app.apk`。

## 关于 mobile-nixos

[mobile-nixos](https://github.com/mobile-nixos/mobile-nixos) 面向通用 Android
设备，提供 `mkbootimg`、Android 启动镜像与设备/内核集成模式；它目前的设备列表
中没有 TB321FU/SM8650（Lenovo 设备只有 krane/wormdingler 等其它机型）。
TB321FU 现有可用的启动链是 GUF296 的 `boot_a` UEFI loader + `super` 上的
GRUB/FAT + `userdata` rootfs，而不是典型的 Android `boot.img` 直接启动；
因此本项目没有直接采用 mobile-nixos，只把它作为未来若改用 Android boot image
路线时的参考。

## 目录

- `flake.nix`、`flake.lock`：NixOS 26.11、内核和镜像输出；
- `pkgs/kernel/`：7.3.9 精简补丁集、旧 armada 7.2.6 参考补丁、DTS、内核配置、内核表达式；
- `pkgs/denial/`、`pkgs/droidloom/`：Arch aarch64 包重打包；
- `pkgs/firmware/`、`pkgs/tb321fu-sensors/`、`pkgs/tb321fu-haptics/`：设备固件/用户态包；
- `modules/`：NixOS 模块（硬件、Denial、Droidloom、传感器/振动）；
- `images/`：rootfs、super、boot 镜像与 `flash.sh`；
- `resources/`：上游二进制/固件/配置的本地副本（见 `resources/README.md`）；
- `tools/`：x86_64 上构建 aarch64 的辅助脚本。

## 上游与许可

- 本仓库自有代码：GPL-2.0-or-later；部分改编文件保留 GPL-3.0-or-later。完整说明见
  根目录 `LICENSE.md`、`LICENSES/`、`THIRD_PARTY_NOTICES.md` 和 `PROPRIETARY.md`；
- [Armada](https://github.com/enij90/armada-tb321fu)：GPL-2.0-or-later；设备支持、
  启动链和硬件配置来自其工作，专有固件在其独立仓库；
- Linux 内核：GPL-2.0，7.3.9 上移植的补丁/DTS 来自 armada-tb321fu 与 GUF296 的工作；
- GUF296 GRUB/FAT 模板、`boot.img`、DTB、传感器/振动包：见各上游仓库；
- [Denial](https://github.com/denialwm/denial)：GPL-3.0-or-later 等，包来自其 Arch
  aarch64 发布仓库；
- [denial-apps](https://github.com/denialwm/denial-apps)：GPL-3.0-or-later，应用图标
  CC BY-SA 4.0；Calls/Camera/Messages/Sensors 来自 Phonewave 包仓库的 aarch64 构建；
- [Droidloom](https://github.com/denialwm/droidloom)：GPL-3.0-or-later 与 Android
  组件许可；
- [Phonewave](https://github.com/denialwm/phonewave) 与
  [denial-gaming](https://github.com/denialwm/denial-gaming)：MIT；本镜像未分发。
- Lenovo/Qualcomm 固件：专有，仅用于该设备；Apple PingFang 字体：专有；
  GUF296 启动/传感器/振动载荷：上游未声明许可证，详见 `PROPRIETARY.md`；
- 本项目仅集成与重打包，不提供任何设备变砖或数据丢失保证。
