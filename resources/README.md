# 资产来源与校验值

启动链、固件、内核补丁和硬件配置随项目保存；Droidloom/Denial/Denial 应用的
Arch aarch64 二进制包在构建时从上游下载，仓库不保存 `pkg.tar.zst`。日期：2026-12-18。

## 启动链（GUF296/ubuntu-y700-build-ci）

- `boot/boot.img.7z`
  - 来源：<https://github.com/GUF296/ubuntu-y700-build-ci>，
    `source/boot-image/boot.img.7z`（main 分支）
  - 内容：`boot.img`，刷入 `boot_a` 的 UEFI loader
  - sha256：`a9c2e176b34d3205f8f71b5819c58d215dcb993395191d8d44f37d922f592b02`
- `boot/grub.img.7z`
  - 来源：同一仓库 release
    `tb321fu-kubuntu2604-fcitx5-plasma-keyboard-clean-20260629` 的 `grub.img.7z`
  - 内容：GUF296 已验证的 256 MiB FAT/GRUB 模板；本项目只替换内核、initrd、
    DTB 和 GRUB 配置
  - sha256：`526daa1c50fc9fa8f7dc525d5f4b2133fe3362b70f23d14a01ef0ce922129045`

## 固件（enij90/firmware-lenovo-tb321fu）

- `firmware/`：版本 **2026.10.15**，从
  <https://github.com/enij90/firmware-lenovo-tb321fu> 的 `main` 分支文件抓取
  （`usr/lib/firmware` + `usr/share/qcom`），已通过仓库自带的 `SHA256SUMS` 校验。
- 另由 NixOS 的 `linux-firmware` 提供 Adreno `gen70900` SQE/GMU 以及 Wi-Fi/BT
  通用固件。

## 内核补丁与 DTS（armada-tb321fu）

- 当前构建版本：Linux 7.3.9，补丁为 TB321FU 子集在 7.3.9 上的 11 个分组补丁
  （`pkgs/kernel/patches-7.3.9/`、`series-7.3.9`），外加
  `pkgs/kernel/dts/sm8650-lenovo-tb321fu*.dts`。
- 来源：<https://github.com/enij90/armada-tb321fu>，
  commit `af373b1b0545ecb6796c0cba734429e7a71102f4`（main）的 7.2.6 补丁集；
  原始 387 个 armada 7.2.6 补丁现在仅作参考，位于 `pkgs/kernel/patches/`，
  构建不再使用。
- 内核源码：`https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.3.9.tar.xz`，
  sha256 `C042r/po3P6F/uRXXhdgBg+/XUexeU1j+VCcGl3MNK4=`（SRI）。
- 完整内核配置在 7.3.9 上由 defconfig + armada 的 `config.overrides` 通过
  `scripts/kconfig/merge_config.sh` 重新生成，保存为 `pkgs/kernel/config`。

## 音频/udev 用户态配置（armada-tb321fu）

以下文件来自 armada commit `af373b1b0545ecb6796c0cba734429e7a71102f4`：

- `user/resources/hardware/ucm/`：`system_files/usr/share/alsa/ucm2/` 中 TB321FU 相关的
  Qualcomm/codecs/conf.d 覆盖文件；
- `user/resources/hardware/wireplumber/51-lenovo-tb321fu-alsa.conf`；
- `user/resources/hardware/udev/`：TB321FU 触摸方向、DMA-heap、传感器 udev 规则。

## Denial（官方 GitHub release）

- 来源：<https://github.com/denialwm/denial/releases/tag/v0.7.4>
- `denial-0.7.4-1-aarch64.pkg.tar.zst`
  - sha256：`4dc16e8a764ba9da2ac5b2d04704772a0efd4432d738baebc3bd4e95ba1af6bc`
- `denial-flutter-engine-1.0.7.4-1-aarch64.pkg.tar.zst`
  - sha256：`32c1d5379403121b6f91d2621056ed8ac2b8332dcd4386350596f1d455ae13b4`
- 由 `user/pkgs/denial/default.nix` 通过 `fetchurl` 下载。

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
- 以上包由 `user/pkgs/droidloom/default.nix` 通过 `fetchurl` 下载，不在仓库中保存。

## 传感器与振动（GUF296）

- `user/resources/hardware/sensor-payload/`：来自
  <https://github.com/GUF296/tb321fu-sensor-debs> release
  `tb321fu-sensor-debs-20260627.1` 中的
  `tb321fu-sensor-debs_20260627.1_arm64.tar.gz`（包含 `qcom-sns-hexagonrpc`、
  `qcom-sns-iio-sensor-proxy`、`qcom-sns-libssc`、`tb321fu-sensors` 四个 deb）。
- `user/resources/hardware/haptics-payload/`：来自
  <https://github.com/GUF296/tb321fu-haptics-debs> release
  `tb321fu-haptics-debs-20260627.2`。
  只保留用户态脚本、测试工具与 udev 规则；7.1.1 的外置 `.ko` 不使用（内核驱动
  由 armada 内核提供）。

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
- 由 `user/pkgs/denial-apps/default.nix` 通过 `fetchurl` 下载。
- Settings 与 Polkit agent 由 Denial 自身的包提供，不在这四个包中。
- 这些包是 Arch Linux ARM 二进制；calls/messages/camera/sensors 分别需要 Phonewave 的
  dmail/braun/steinerd 才能工作，当前镜像未安装 Phonewave 设备栈。

## 说明

- 未列出的系统包（KDE Plasma、NixOS 基础系统等）由 NixOS 26.11 的二进制缓存提供。
- 内核配置中请求的 `CONFIG_DEBUG_INFO_BTF`、`CONFIG_SCHED_CLASS_EXT` 在生成时因
  工具/依赖缺失未保留，其余主要硬件选项已保留；这不影响本镜像的基本启动路径。

## 许可与归属

本目录中的启动链、固件、内核补丁、DTS 和硬件配置来自各自上游，保留原许可证。
本仓库自有代码按 GPL-2.0-or-later 授权；第三方组件的完整清单见
[THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md)，许可证全文在
[LICENSES/](../LICENSES/)。

- Lenovo/Qualcomm 固件（`firmware/`）为专有，上游明确不授予许可证；见
  [PROPRIETARY.md](../PROPRIETARY.md)。
- Apple PingFang 字体和 GUF296 的启动/传感器/振动载荷也没有开源许可；见
  [PROPRIETARY.md](../PROPRIETARY.md)。
- 内核补丁/DTS 保留 GPL-2.0 或 BSD-3-Clause 等各自 SPDX 声明。
