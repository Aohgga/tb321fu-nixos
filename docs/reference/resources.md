# 资产来源与校验值

内核补丁和硬件配置随项目保存；U-Boot、固件、GUF296 传感器/触觉源码和
Droidloom/Denial/Denial 应用的 Arch aarch64 二进制包都在构建时从上游获取；
相机栈使用本地补丁覆盖 Nixpkgs 包。二进制包不在仓库中保存。日期：2026-12-25。

## 启动链（U-Boot）

- `boot_a` 由 `pkgs/u-boot` 用 nixpkgs 的 U-Boot v2026.10 和
  `pkgs/u-boot/patches/` 中的本地补丁构建，不下载外部启动镜像。
- 正常启动时 U-Boot 显示 1600x2560 的 NixOS 雪花启动图，图像在构建时由
  `pkgs/u-boot` 从 nixpkgs 的 `nixos-icons` 生成。
- ABL 加载 `boot_a` 的 U-Boot；U-Boot 从 `super` 加载 systemd-boot，
  再加载内核、initrd 和 DTB。`images/default.nix` 负责将 U-Boot 镜像写入
  `boot.img`。

## 固件（enij90/firmware-lenovo-tb321fu）

- 版本 **2026.10.15**：`modules/hardware/firmware` 在构建时从
  <https://github.com/enij90/firmware-lenovo-tb321fu> 的 release
  `v2026.10.15` 下载 `firmware-lenovo-tb321fu-2026.10.15.tar.gz`，sha256
  `951b797a2372abbccb8c5b930de6d34f7e79ad17f893ab2a1975459613c4ea7f`，包含
  `usr/lib/firmware` 和 `usr/share/qcom`。固件文件不在仓库中保存。
- 另由 NixOS 的 `linux-firmware` 提供 Adreno `gen70900` SQE/GMU 以及 Wi-Fi/BT
  通用固件。

## 内核补丁与 DTS（armada-tb321fu）

- 当前构建版本：Linux 7.4，补丁为 TB321FU 子集在 7.4 上的 14 个分组补丁
  （`pkgs/kernel/patches-7.4/`、`series-7.4`；`0011` 已被 7.4 上游吸收，
  `0014` 为 7.4 兼容修复），外加
  `pkgs/kernel/dts/sm8650-lenovo-tb321fu*.dts`。
- 来源：<https://github.com/enij90/armada-tb321fu>，
  commit `af373b1b0545ecb6796c0cba734429e7a71102f4`（main）的 7.2.6 补丁集；
  原始 387 个 armada 7.2.6 补丁仅作参考，位于 `pkgs/kernel/patches/`，
  当前构建不使用。
- 内核源码：`https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.4.tar.xz`，
  sha256 `WeSkSScQEgwru7QwiiMBN9QOXDrd/aZW70QxU/AsXbY=`（SRI）。
- 完整内核配置最初在 7.3.9 上由 defconfig + armada 的 `config.overrides`
  生成并保存为 `pkgs/kernel/config`，7.4 暂时沿用该配置。

## 音频/udev 用户态配置（armada-tb321fu）

以下文件来自 armada commit `af373b1b0545ecb6796c0cba734429e7a71102f4`：

- `resources/hardware/ucm/`：`system_files/usr/share/alsa/ucm2/` 中 TB321FU 相关的
  Qualcomm/codecs/conf.d 覆盖文件；
- `resources/hardware/wireplumber/51-lenovo-tb321fu-alsa.conf`；
- `resources/hardware/udev/`：TB321FU 触摸方向和 DMA-heap udev 规则。

## Denial（官方 GitHub release）

- 来源：<https://github.com/denialwm/denial/releases/tag/v0.7.6>
- `denial-0.7.6-1-aarch64.pkg.tar.zst`
  - sha256：`52f6a403552ddfb5aae6b22defb6fbdef496257cef43a5a6b052b52fdebd126a`
- `denial-flutter-engine-1.0.7.6-1-aarch64.pkg.tar.zst`
  - sha256：`f6f7ee34f3a1730801895255c73821ddba8e1e5d0e0cf651244ace2e717fa5a1`
- 由 `pkgs/denial/default.nix` 通过 `fetchurl` 下载。

## Droidloom（GitHub release `packages`）

- 来源：<https://github.com/denialwm/droidloom/releases/tag/packages>
- aarch64 的 base/gapps 仍为 `0.1.0-49`；runtime/image 更新到 `0.1.0-67`。
- `droidloom/droidloom-runtime-0.1.0-67-aarch64.pkg.tar.zst`
  - sha256：`92ffbc8b40ce49325ca662097b038c0c1c4a340a9867835eee7c18265f7f9559`
- `droidloom/droidloom-image-0.1.0-67-aarch64.pkg.tar.zst`
  - sha256：`f46a4769777d5cbc054943c967d529a130fa60838c87a4543e67b09aa7418a8b`
- `droidloom/droidloom-base-0.1.0-49-aarch64.pkg.tar.zst`
  - sha256：`40712a6eb1bcc451c8c4bdd2ca5b2951f845d041c4746a4bb2a07b3259b49473`
- aarch64 gapps `droidloom-gapps-4.9.20260513-49-aarch64.pkg.tar.zst`
  - 未默认下载；`programs.droidloom.gapps = true` 时由 Nix `fetchurl`
    从同一个 release 获取，sha256
    `6c696d176776df9f0e726da087d27869e52c6748d437dcfc26452a91eaf0d688`。
- 以上包由 `pkgs/droidloom/default.nix` 通过 `fetchurl` 下载，不在仓库中保存。

## 传感器与触觉（GUF296 源码）

- `modules/hardware/tb321fu-sensors-package` 从 GUF296 源码构建：
  - <https://github.com/GUF296/libssc>，commit
    `b7719402d5d45f64d8ac533ff02698fdd84e1edc`，hash
    `sha256-jEL28MXkLvcwxhN1QULinAMJiYwQm0fs6UPMgOEvmCs=`；
  - <https://github.com/GUF296/hexagonrpc>，commit
    `86d7a139ef35bb2e62ea13bd7b166a1ec08a4b97`，hash
    `sha256-eoD9TVBBkfU7F3GAQmcVXcQofHsJKc96n5oatl9K/SI=`；
  - <https://github.com/GUF296/iio-sensor-proxy>，commit
    `4054d61222b473c1b172a04faf0677845201ec7f`，hash
    `sha256-/fj9cft6sdV1VI9RY4gobbBIoTkXrAwizwgxlzV/iM8=`；
  - <https://github.com/GUF296/tb321fu-sensor-debs>，commit
    `6e8d99cef4b42c5567dbdf88d712dc45fa23d887`，hash
    `sha256-x58SEpTtufDjxRPEacL8qo2y9qao4UoQttbKTV6QNrU=`，提供传感器数据和
    `80-tb321fu-qcom-sns.rules`；
  - `sns-init.nix` 是仓库内的注册表初始化脚本，调用 hexagonrpc 和传感器数据。
- `modules/hardware/tb321fu-haptics-package` 从
  <https://github.com/GUF296/tb321fu-haptics-debs> 的 commit
  `f25d3a29d83a3c8a2f63bcc56306818e5973f994` 获取（hash
  `sha256-ekRDAK5+gjFV3YN48itfy+m3zJcyteUeGTO0X3VtdQE=`），只使用用户态脚本、
  固件、测试工具与 udev 规则；7.1.1 的外置 `.ko` 不使用（内核驱动由 armada
  内核提供）。

## 相机栈（GUF296 与 libcamera 0.8.0）

- `modules/hardware/tb321fu-camera-package/patches` 保存本地补丁：
  - `0001-y700-camera-stack.patch`：把 GUF296 的 Y700 相机支持移植到
    libcamera 0.8.0，包含 GC13A0/SC202CS/SC820CS、自动对焦、闪光和 8x 增益上限；
  - `0002-increase-af-stats-rate.patch`：每帧计算 FocusFoM；
  - `0003-pipewire-auto-af-trigger.patch`：PipeWire 用 Auto+Trigger 触发自动对焦；
  - `0004-wireplumber-y700-camera-label.patch`：把 SC202CS 标为
    `Built-in Back Camera (Macro)`，让 GNOME Camera 的默认后摄匹配主摄。
- Y700 相机改动的上游来源是 GUF296 的 libcamera 分支
  <https://github.com/GUF296/ubuntu-y700-build-ci>；补丁适配
  Nixpkgs 26.11 的 libcamera 0.8.0、PipeWire 1.6.12 和 WirePlumber 0.5.19。
- 相机画质目前只达到扫码水平；推荐 GNOME Camera（Flatpak
  `org.gnome.Snapshot`）。Denial Camera 继续由 Phonewave 提供。

## Denial 应用（denial-apps，官方包仓库）

- 来源：<https://packages.denialwm.org/phone/aarch64/> 的 r183 构建。[denial-apps](https://github.com/denialwm/denial-apps) 的 GitHub 仓库没有发布 Arch 包资产，因此使用其官方包仓库。
- `denial-app-calls-2026.12.18.r183-1-aarch64.pkg.tar.zst`
  - sha256：`1297c094d414a00bb602fa338bdc04f4c1404f4fdf08f90e207461e8ebf54dd9`
- `denial-app-camera-2026.12.18.r183-1-aarch64.pkg.tar.zst`
  - sha256：`574171a292111efb99a3671450d6534272c6131afc3e0dcbd555db04de049140`
- `denial-app-messages-2026.12.18.r183-1-aarch64.pkg.tar.zst`
  - sha256：`bd102481c02dc44e3a957ace863a097b9c4e329973ccec6eccbb39f7d085b5c5`
- `denial-app-sensors-2026.12.18.r183-1-aarch64.pkg.tar.zst`
  - sha256：`7c62400b4a791b88abe5cef35962eb383356ff2242fa84da12bc26a2f29b9a45`
- 由 `modules/apps/denial-apps-package/default.nix` 通过 `fetchurl` 下载。
- Settings 与 Polkit agent 由 Denial 自身的包提供，不在这四个包中。
- 这些包是 Arch Linux ARM 二进制；Camera/Sensors 依赖 Phonewave 的
  braun/steinerd，由 `modules/apps/denial-apps-impl.nix` 提供并在
  `config/apps.nix` 默认启用；Messages 所需的 dmail 不在本仓库配置中。

## 说明

- 未列出的系统包（KDE Plasma、NixOS 基础系统等）由 NixOS 26.11 的二进制缓存提供。
- 当前内核配置已启用 `CONFIG_DEBUG_INFO_BTF`、`CONFIG_DEBUG_INFO_BTF_MODULES`
  和 `CONFIG_SCHED_CLASS_EXT`，并默认启用 `scx_loader`/`scx_lavd`。
- Lenovo Sys-Temp/Thermal Control 已启用；原厂 ADC 温区和热策略 HAL 仍未移植，
  当前温度模型使用主线温区作为监听源，详见 [经验记录](../maintainer/experience.md)。

## 许可与归属

启动链、固件、内核补丁、DTS 和硬件配置来自各自上游，保留原许可证。
本仓库自有代码按 GPL-3.0-or-later 授权；第三方组件的完整清单见
[THIRD_PARTY_NOTICES.md](../../THIRD_PARTY_NOTICES.md)，许可证全文在
[LICENSES/](../../LICENSES/)。

- Lenovo/Qualcomm 固件为专有，上游明确不授予许可证；构建时下载，不在仓库中保存；见
  [PROPRIETARY.md](../../PROPRIETARY.md)。
- GUF296 的 libssc、hexagonrpc 和 iio-sensor-proxy 按 GPL-3.0-only 授权；
  GUF296 的传感器数据和触觉固件/载荷没有仓库级许可，可能包含未单独许可的厂商
  数据；这些文件在构建时获取，不在仓库中保存，见 [PROPRIETARY.md](../../PROPRIETARY.md)。
- 内核补丁/DTS 保留 GPL-2.0 或 BSD-3-Clause 等各自 SPDX 声明。
