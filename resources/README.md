# 资产来源与校验值

这些文件是构建和刷机所需的固定版本输入，已随项目保存。日期：2026-12-16。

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

- `hardware/ucm/`：`system_files/usr/share/alsa/ucm2/` 中 TB321FU 相关的
  Qualcomm/codecs/conf.d 覆盖文件；
- `hardware/wireplumber/51-lenovo-tb321fu-alsa.conf`；
- `hardware/udev/`：TB321FU 触摸方向、DMA-heap、传感器 udev 规则。

## Denial（Arch aarch64 包）

- 来源：<https://packages.denialwm.org/arch/aarch64/>
- `denial/denial-0.7.3-aarch64.pkg.tar.zst`
  - sha256：`b37ce8e7d8566b3e690037d99e7715d5fb6a9347daef5331ceaf6c57eb81bbb1`
- `denial/denial-flutter-engine-1:0.7.3-1-aarch64.pkg.tar.zst`
  - 项目文件名：`denial/denial-flutter-engine-0.7.3-aarch64.pkg.tar.zst`
  - sha256：`d98d567775365f7ba2ff9100d6190668b864f1743233d4d1adb633bb042ab302`

## Droidloom（GitHub release `packages`）

- 来源：<https://github.com/denialwm/droidloom/releases/tag/packages>
- `droidloom/droidloom-runtime-0.1.0-66-aarch64.pkg.tar.zst`
  - sha256：`8eb01a80ada55bf50378a5eb14d0f6d8e6299116a7f46e8c4de9c3a7dfa0e811`
- `droidloom/droidloom-image-0.1.0-66-aarch64.pkg.tar.zst`
  - sha256：`96b6413450cfedc217d25b432812e83068853554ec9379d7823b8966405a3edd`
- `droidloom/droidloom-base-0.1.0-49-aarch64.pkg.tar.zst`
  - sha256：`40712a6eb1bcc451c8c4bdd2ca5b2951f845d041c4746a4bb2a07b3259b49473`
- aarch64 gapps `droidloom-gapps-4.9.20260513-49-aarch64.pkg.tar.zst`
  - 未默认下载；`programs.droidloom.gapps = true` 时由 Nix `fetchurl`
    从同一个 release 获取，sha256
    `6c696d176776df9f0e726da087d27869e52c6748d437dcfc26452a91eaf0d688`。

## 传感器与振动（GUF296）

- `hardware/sensor-payload/`：来自
  <https://github.com/GUF296/tb321fu-sensor-debs> release
  `tb321fu-sensor-debs-20260627.1` 中的
  `tb321fu-sensor-debs_20260627.1_arm64.tar.gz`（包含 `qcom-sns-hexagonrpc`、
  `qcom-sns-iio-sensor-proxy`、`qcom-sns-libssc`、`tb321fu-sensors` 四个 deb）。
- `hardware/haptics-payload/`：来自
  <https://github.com/GUF296/tb321fu-haptics-debs> release
  `tb321fu-haptics-debs-20260627.2`。
  只保留用户态脚本、测试工具与 udev 规则；7.1.1 的外置 `.ko` 不使用（内核驱动
  由 armada 内核提供）。

## Denial 应用（denial-apps）

- 来源：<https://packages.denialwm.org/phone/aarch64/>，从 [denial-apps](https://github.com/denialwm/denial-apps) 2026-12-15 的 `r144` 构建。
- `denial-app-calls-2026.12.15.r144-1-aarch64.pkg.tar.zst`
  - sha256：`a1e9f79ddea0aba904f84d7f6a5ba8d782f00c2dbb1bc5b4af617003b4f8f441`
- `denial-app-camera-2026.12.15.r144-1-aarch64.pkg.tar.zst`
  - sha256：`108f45cb8308519138bac2455675e9dd134ec5222067c3f2b811b422701fda13`
- `denial-app-messages-2026.12.15.r144-1-aarch64.pkg.tar.zst`
  - sha256：`5c5b7cdb9f612a6cdf2d1968b0654b1e0d12d30f5d240655828bcec81c674308`
- `denial-app-sensors-2026.12.15.r144-1-aarch64.pkg.tar.zst`
  - sha256：`fbf977df858031d1e85442c7a23d0a5b5acc64da0dcd2af17dd7ed2dd49e4286`
- Settings 与 Polkit agent 由 Denial 自身的包提供，不在这四个包中。
- 这些包是 Arch Linux ARM 二进制；calls/messages/camera/sensors 分别需要 Phonewave 的
  dmail/braun/steinerd 才能工作，当前镜像未安装 Phonewave 设备栈。

## 说明

- 未列出的系统包（KDE Plasma、NixOS 基础系统等）由 NixOS 26.11 的二进制缓存提供。
- 内核配置中请求的 `CONFIG_DEBUG_INFO_BTF`、`CONFIG_SCHED_CLASS_EXT` 在生成时因
  工具/依赖缺失未保留，其余主要硬件选项已保留；这不影响本镜像的基本启动路径。
