# 专有和未授权组件

[简体中文](PROPRIETARY.md) | [English](PROPRIETARY.en.md)

本文件列出的组件**不**在本仓库的 GPL 许可范围内，也**没有**被授予任何开源许可。它们仅为设备支持和离线构建而保留，不表示允许再分发。如果要公开本仓库，请移除这些组件或取得权利人的许可。

## Lenovo/Qualcomm 固件

路径：`resources/firmware/`

来源：<https://github.com/enij90/firmware-lenovo-tb321fu>（其 README 副本在 [LICENSES/upstream/firmware-lenovo-tb321fu-README.md](LICENSES/upstream/firmware-lenovo-tb321fu-README.md)）。

上游 README 的原文声明：

> These files are the property of Qualcomm Technologies, Inc., Lenovo and their
> suppliers. They are redistributed only so that owners of this tablet can run
> Linux on it, as Armada, ROCKNIX and postmarketOS do for other devices. No
> license is granted by this repository. If you are a rights holder and want
> them removed, please open an issue and they will be taken down.

中文大意：这些文件属于 Qualcomm Technologies, Inc.、Lenovo 及其供应商的财产；只为平板所有者能在该设备上运行 Linux 而再分发；本仓库不授予任何许可证；权利人若要求移除，可提 issue 删除。

该声明说明的是上游仓库的政策，不会给本仓库保存的副本增加许可。

Armada 本身把专有固件放在上述独立仓库中，在镜像构建时下载。本仓库当前在本地保存了固件副本。

## Apple PingFang 字体

路径：`user/resources/fonts/pingfang/`

PingFang 是 Apple 的专有系统字体。本仓库没有包含这些 24 个 `.otf` 文件的任何许可证、许可声明或源码授权。除非拥有必要许可，否则不要公开再分发；完全开源的仓库需要替换为开源字体。

## GUF296 启动、传感器和振动载荷

路径：

- `resources/boot/` — 来自 <https://github.com/GUF296/ubuntu-y700-build-ci> 的启动/GRUB 镜像；
- `user/resources/hardware/sensor-payload/` — 来自 <https://github.com/GUF296/tb321fu-sensor-debs> 的载荷；
- `user/resources/hardware/haptics-payload/` — 来自 <https://github.com/GUF296/tb321fu-haptics-debs> 的载荷。

这里检查的上游仓库没有许可证文件。部分头文件或源码组件可能带有自己的 GPL/LGPL 声明，但二进制载荷也可能包含没有声明许可证的厂商固件或数据。本仓库不授予任何再分发许可；分发这些文件前请向 GUF296 和相关权利人确认条款。

## Valve Steam 客户端

`user/pkgs/tb321fu-steam/` 下的包装代码为 MIT 许可，但 Steam 客户端和运行时是在运行时从 Valve 下载的，仍为专有软件，适用 Valve 的条款。本仓库不保存 Steam 二进制文件。

## Armada 的专有组件政策

Armada 的 [LICENSE.md](LICENSES/upstream/armada-LICENSE.md) 只处理其开源代码，并明确指向独立的专有固件仓库。本仓库中的固件副本遵循该独立仓库的政策，不适用 Armada 的 GPL 许可。
