# 第三方声明

[简体中文](THIRD_PARTY_NOTICES.md) | [English](THIRD_PARTY_NOTICES.en.md)

本仓库组合并改编了若干第三方作品，这些组件继续适用各自的上游条款。标准许可证全文在 [LICENSES/](LICENSES/)；发布自定义许可声明的上游项目，其声明原文在 [LICENSES/upstream/](LICENSES/upstream/)。本仓库自身的许可见 [LICENSE.md](LICENSE.md)。

## Armada

- 来源：<https://github.com/enij90/armada-tb321fu>
- 许可：GPL-2.0-or-later；版权归 Armada 贡献者所有。声明原文复制在 [LICENSES/upstream/armada-LICENSE.md](LICENSES/upstream/armada-LICENSE.md)。
- 本仓库的设备支持、UCM/WirePlumber/udev 配置及其他硬件资源改编自 Armada。Armada 的 `LICENSE.md` 还注明其镜像构建工具源自 Universal Blue 的 `image-template` 和 Bazzite（Apache-2.0），设备支持改编自 ROCKNIX；这些组件保留各自许可。
- Armada 自身不把专有固件放在其仓库中。本仓库也通过 `modules/hardware/firmware` 在构建时从它的独立固件仓库下载，不在仓库中保存；见 [PROPRIETARY.md](PROPRIETARY.md)。

## Linux 内核和设备树

- 源码：Linux 7.3.9，<https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.3.9.tar.xz>
  （SHA-256 `C042r/po3P6F/uRXXhdgBg+/XUexeU1j+VCcGl3MNK4=`），加上 [pkgs/kernel/](pkgs/kernel/) 下的补丁、配置和 DTS。
- 许可：内核和内核补丁为 GPL-2.0；DTS 文件还带有 BSD-3-Clause 等 SPDX 声明。[pkgs/kernel/patches/](pkgs/kernel/patches/) 中的各补丁保留自己的 SPDX 和版权声明。许可证见 [LICENSES/GPL-2.0-only.txt](LICENSES/GPL-2.0-only.txt) 和 [LICENSES/BSD-3-Clause.txt](LICENSES/BSD-3-Clause.txt)。
- [prebuilt/kernel/](prebuilt/kernel/) 中的预编译内核缓存是上述内核源码和补丁的二进制构建。

### 预编译内核的源码提供

预编译内核的完整对应源码是上述 URL 的 Linux 7.3.9，加上 `pkgs/kernel/` 中的补丁和配置。仓库所有者承诺：自本仓库每次分发二进制之日起至少三年内，可经 <https://github.com/Aohgga/tb321fu-nixos/issues> 请求提供该对应源码副本。该承诺仅适用于 `prebuilt/kernel/` 中的预编译内核二进制。

## GUF296

- 来源：<https://github.com/GUF296>。
- Linux 内核分支 <https://github.com/GUF296/linux> 保留 Linux 的 GPL-2.0（`COPYING` 写明 `GPL-2.0 WITH Linux-syscall-note`）。
- GUF296 的 libssc、hexagonrpc、iio-sensor-proxy 按 GPL-3.0-only 授权；许可证文本见 [LICENSES/GPL-3.0-only.txt](LICENSES/GPL-3.0-only.txt)。本仓库从这些源码仓库构建传感器用户态。
- GUF296 的构建仓库（`tb321fu-sensor-debs`、`tb321fu-haptics-debs`）没有仓库级许可证文件。传感器数据和触觉固件/脚本在构建时从这些上游获取，不在仓库中保存；其许可证状态见 [PROPRIETARY.md](PROPRIETARY.md)。
- Y700 相机改动来自 GUF296 的 libcamera 分支；补丁沿用 libcamera 的 LGPL-2.1-or-later（[LICENSES/LGPL-2.1-or-later.txt](LICENSES/LGPL-2.1-or-later.txt)）和 PipeWire/WirePlumber 的 MIT 许可（[LICENSES/MIT.txt](LICENSES/MIT.txt)）。

## Denial、Droidloom 和 denial-apps

- 来源：<https://github.com/denialwm/denial>、<https://github.com/denialwm/droidloom>、<https://github.com/denialwm/denial-apps>。
- 许可：项目原创代码为 GPL-3.0-or-later；版权 Doctor Logix。其声明原文分别复制在 [LICENSES/upstream/denial-LICENSE.txt](LICENSES/upstream/denial-LICENSE.txt)、[LICENSES/upstream/droidloom-LICENSE.txt](LICENSES/upstream/droidloom-LICENSE.txt) 和 [LICENSES/upstream/denial-apps-LICENSE.md](LICENSES/upstream/denial-apps-LICENSE.md)。
- `modules/apps/denial.nix` 和 `modules/apps/droidloom.nix` 是对这些项目的 NixOS 集成改编，继续按 GPL-3.0-or-later 授权。
- denial-apps 的应用图标为 CC BY-SA 4.0；其他随附组件和媒体保留各自许可和归属声明。

## Phonewave 和 denial-gaming

- 来源：<https://github.com/denialwm/phonewave>、<https://github.com/denialwm/denial-gaming>。
- 许可：MIT；版权声明分别在 [LICENSES/upstream/phonewave-LICENSE.txt](LICENSES/upstream/phonewave-LICENSE.txt) 和 [LICENSES/upstream/denial-gaming-LICENSE.txt](LICENSES/upstream/denial-gaming-LICENSE.txt)。本仓库不分发这两个项目的软件包；保留声明仅为完整性和设备应用栈兼容性。

## Noctalia 和 Umbriel

- 来源：<https://github.com/noctalia-dev/noctalia>、<https://github.com/noctalia-dev/umbriel>。
- 许可：MIT；版权归 Noctalia Authors 和 Umbriel Authors 所有。声明在 [LICENSES/upstream/noctalia-LICENSE.txt](LICENSES/upstream/noctalia-LICENSE.txt) 和 [LICENSES/upstream/umbriel-LICENSE.txt](LICENSES/upstream/umbriel-LICENSE.txt)。
- 本仓库的 Noctalia/UMBRIEL 配置和主题文件改编自这些项目或为其编写，保留 MIT 许可。

## Squeekboard

- 来源：Squeekboard 1.43.1 的 `data/keyboards/terminal/us_wide.yaml`。
- 许可：GPL-3.0-or-later。
- 复制到 `home/umbriel/squeekboard/us_wide.yaml` 的布局文件适用该许可。

## Nvim / LazyVim

- 许可：Apache-2.0。许可证全文在 [LICENSES/Apache-2.0.txt](LICENSES/Apache-2.0.txt)；本仓库不包含 Nvim/LazyVim 配置。
- 容器插件不在本仓库内随附；它们保留自己的许可。

## NixOS 和 Nixpkgs

- 本仓库基于 NixOS/Nixpkgs 构建，Nixpkgs 为 MIT 许可。本仓库不随附 Nixpkgs 源码。
- 从 Nixpkgs 安装且未修改的软件包不在本仓库内随附，继续适用其上游许可以及 Nixpkgs 的包元数据；因此不在本文件逐项列出。

## 设备专用组件

- Lenovo/Qualcomm 固件及 GUF296 传感器数据和触觉固件/载荷在本仓库中没有开源许可；它们由构建时从上游获取，不在仓库中保存；见 [PROPRIETARY.md](PROPRIETARY.md)。
- `tb321fu-steam` 的包装代码是按 MIT 授权的打包代码；它在运行时从 Valve 下载专有的 Steam 客户端，Steam 客户端仍适用 Valve 的条款。
