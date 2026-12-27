# 包与资源

## 规则

- 直接作为独立产品使用的包定义放 `pkgs/`；只给某个模块当依赖的包放对应 `modules/` 目录。
- 每个自定义包必须有中文注释，说明为什么需要创建这个包。
- 不提交 `*.pkg.tar.zst`。Droidloom、Denial、Denial 应用、固件和 GUF296 传感器/触觉源码都由 `fetchurl`/`fetchFromGitHub` 在构建时获取。
- 仓库不使用 Git LFS；只有 `prebuilt/kernel/` 是预编译缓存，不要加入其他包的预编译输出。
- 更新版本时同步修改 URL、`hash` 和[资源来源与校验值](../reference/resources.md)；不要把二进制包拷回仓库。
- `resources/` 只放静态输入/来源记录，不放 Nix 逻辑。
- 不新增自己的 Cachix workflow；上游 Noctalia/UMBRIEL 的 Cachix substituter 保留。

## 来源

- **Denial**：GitHub release `v0.7.6`；`pkgs/denial` 用 `fetchurl` 下载 Arch aarch64 包。
- **Droidloom**：GitHub release `packages`；`pkgs/droidloom` 下载 runtime/image/base（aarch64 gapps 在 `programs.droidloom.gapps = true` 时下载）。具体版本与哈希见[资源来源](../reference/resources.md)。
- **Denial 应用**：官方包仓库 `https://packages.denialwm.org/phone/aarch64/`；`modules/apps/denial-apps-package` 用 `fetchurl` 获取。Settings 与 Polkit agent 由 Denial 包提供。
- **U-Boot**：`pkgs/u-boot` 用 nixpkgs 的 U-Boot 和本地补丁在仓库内构建，不下载外部启动镜像；正常启动时显示 1600x2560 的 NixOS 雪花启动图。
- **独立键盘**：`pkgs/tb321fu-keypad` 是仓库内的 C++ 程序，直接构建；桌面由 `config/desktop.nix` 安装，旧 Noctalia 插件只保留给锁屏。
- **固件**：`modules/hardware/firmware` 从 `enij90/firmware-lenovo-tb321fu` release 下载；Adreno SQE/GMU 和 WiFi/BT 通用固件由 `linux-firmware` 提供。
- **GUF296**：`tb321fu-sensors-package` 从 libssc、hexagonrpc、iio-sensor-proxy 和传感器数据仓库源码构建；`tb321fu-haptics-package` 从触觉仓库源码构建。不使用 7.1.1 的外置 `.ko`，内核驱动由 armada 内核提供。
- **相机栈**：`modules/hardware/tb321fu-camera-package/` 用本地补丁覆盖 Nixpkgs 的 libcamera 0.8.0、PipeWire 1.6.12 和 WirePlumber 0.5.19；补丁来自 GUF296 的 Y700 相机栈并适配 NixOS 0.8.0。
- **内核/DTS**：Linux 7.4 + armada 补丁；来源、补丁分组和未携带内容见[内核补丁](kernel-patches-7.4.md)、[7.3.9 旧补丁](kernel-patches-7.3.9.md)、[7.2.6 旧补丁](kernel-patches-7.2.6.md) 和[资源来源](../reference/resources.md)。

## 更新流程

1. 确认上游 release、资产名和 aarch64 架构。
2. 修改 `pkgs/` 或模块内 `fetchurl` 的 URL/版本。
3. 构建或获取新 hash，回填并更新对应文档/资源记录。
4. 检查包内容和运行依赖；Denial/Droidloom 需要保留模块引用的安装脚本和 unit 路径。
5. 求值并构建相关输出；提交前检查 `git diff` 和仓库体积。

## 许可与归属

启动链、固件、内核补丁、DTS 和硬件配置来自各自上游，保留原许可证。本仓库自有代码按 GPL-3.0-or-later 授权；Armada 的 GPL-2.0-or-later 代码可以被包含。许可证全文与第三方清单见根目录：

- [LICENSE.md](../../LICENSE.md) / [LICENSE.en.md](../../LICENSE.en.md)
- [THIRD_PARTY_NOTICES.md](../../THIRD_PARTY_NOTICES.md) / [THIRD_PARTY_NOTICES.en.md](../../THIRD_PARTY_NOTICES.en.md)
- [PROPRIETARY.md](../../PROPRIETARY.md) / [PROPRIETARY.en.md](../../PROPRIETARY.en.md)
- [LICENSES/](../../LICENSES/)

Lenovo/Qualcomm 固件、GUF296 传感器数据/触觉固件是专有材料，构建时获取，不在仓库中保存；libssc、hexagonrpc 和 iio-sensor-proxy 按 GPL-3.0-only 授权。相机补丁沿用 libcamera/PipeWire/WirePlumber 的许可证。
