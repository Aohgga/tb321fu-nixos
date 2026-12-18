# 许可

[简体中文](LICENSE.md) | [English](LICENSE.en.md)

本仓库是 Lenovo Legion Y700 / TB321FU 的个人 NixOS 配置，包含原创代码和配置，并改编了多个上游项目的工作。

本中文页是默认版本；正式许可证全文以 [LICENSE](LICENSE) 和 [LICENSES/](LICENSES/) 中的英文原文为准。

## 仓库代码

Copyright (C) 2026 Aohgga 及贡献者。

本仓库原创的软件和脚本按 GNU 通用公共许可证第 2 版或（由你选择）任何更高版本（`GPL-2.0-or-later`）授权。GPL-2.0 全文见 [LICENSE](LICENSE)；“或更高版本”的声明见本文件。

## 作者早期工作

本配置的一部分（包括 `user/pkgs/mouselook`）移植自作者的早期仓库 [aohg-nixos](https://github.com/Aohgga/aohg-nixos)（`dinit/pkgs/mouselook`）。`mouselook` 源代码带有 MIT SPDX 标识；该早期仓库中没有找到仓库级许可证文件。

## 改编的 GPL-3.0-or-later 文件

以下文件改编或复制自第三方 GPL-3.0-or-later 作品，继续按该许可证授权：

- `user/modules/apps/denial.nix` — 改编自 Denial，版权 Doctor Logix。
- `user/modules/apps/droidloom.nix` — 改编自 Droidloom，版权 Doctor Logix。
- `user/home/umbriel/squeekboard/us_wide.yaml` — 复制自 Squeekboard 1.43.1。

GPL-3.0-or-later 全文见 [LICENSES/GPL-3.0-or-later.txt](LICENSES/GPL-3.0-or-later.txt)。由于仓库包含这些文件，组合分发必须遵守 GPL-3.0-or-later；GPL-2.0-or-later 允许按 GPLv3 使用。

## 上游和随附组件

其他源代码、配置和二进制资源来自其他项目，保留各自的上游许可证。详见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)（中文）/[THIRD_PARTY_NOTICES.en.md](THIRD_PARTY_NOTICES.en.md)（English）以及 [LICENSES/upstream/](LICENSES/upstream/) 中的上游声明。主要包括：

- Armada 自有代码为 GPL-2.0-or-later。
- Linux 内核为 GPL-2.0；设备树可能为 BSD-3-Clause；各补丁保留自己的 SPDX 声明。
- Denial、Droidloom 和 denial-apps 为 GPL-3.0-or-later；denial-apps 图标为 CC BY-SA 4.0。
- Phonewave 和 denial-gaming 为 MIT。
- Noctalia 和 Umbriel 为 MIT。
- Squeekboard 为 GPL-3.0-or-later。
- MetaCubeX meta-rules-dat（GEOIP/GEOSITE）为 GPL-3.0。
- Nvim/LazyVim 为 Apache-2.0；mouselook 为 MIT。

以上只是摘要；以第三方声明和上游许可证文本为准。

## 专有和未授权组件

部分设备固件、Apple PingFang 字体及部分 GUF296 启动/传感器/振动载荷属于专有内容或上游未声明许可证。它们不属于本仓库的 GPL 或任何其他开源许可范围，详见 [PROPRIETARY.md](PROPRIETARY.md)（中文）/[PROPRIETARY.en.md](PROPRIETARY.en.md)（English）。这些文件目前只按设备所有者本机使用来保留；公开分发前应移除或取得明确授权。

## 许可证全文

标准许可证全文在 [LICENSES/](LICENSES/)；上游项目特有的声明在 [LICENSES/upstream/](LICENSES/upstream/)。

本仓库不提供任何担保。
