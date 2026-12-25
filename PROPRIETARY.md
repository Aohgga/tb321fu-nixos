# 专有和未授权组件

[简体中文](PROPRIETARY.md) | [English](PROPRIETARY.en.md)

本文件列出的组件**不**在本仓库的 GPL 许可范围内，也**没有**被授予任何开源许可。它们不在仓库中保存，而是在构建时从上游下载；这也不表示允许再分发。如果要公开分发本仓库或构建出的镜像，请移除这些组件或取得权利人的许可。

## Lenovo/Qualcomm 固件

构建时由 `modules/hardware/firmware` 从
<https://github.com/enij90/firmware-lenovo-tb321fu> 的 release
`v2026.10.15` 下载 `firmware-lenovo-tb321fu-2026.10.15.tar.gz`，并校验
SHA-256 `951b797a2372abbccb8c5b930de6d34f7e79ad17f893ab2a1975459613c4ea7f`。
仓库不再保存固件文件。

该仓库的 README 副本在
[LICENSES/upstream/firmware-lenovo-tb321fu-README.md](LICENSES/upstream/firmware-lenovo-tb321fu-README.md)，其中声明：

> These files are the property of Qualcomm Technologies, Inc., Lenovo and their
> suppliers. They are redistributed only so that owners of this tablet can run
> Linux on it, as Armada, ROCKNIX and postmarketOS do for other devices. No
> license is granted by this repository. If you are a rights holder and want
> them removed, please open an issue and they will be taken down.

中文大意：这些文件属于 Qualcomm Technologies, Inc.、Lenovo 及其供应商的财产；只为平板所有者能在该设备上运行 Linux 而再分发；本仓库不授予任何许可证；权利人若要求移除，可提 issue 删除。

该声明说明的是上游仓库的政策，不会给本仓库下载的固件增加许可。Armada 也是从同一独立仓库下载固件，而不是把固件放进代码仓库。

## GUF296 传感器、触觉和相机组件

GUF296 的源码和载荷不在仓库中保存，由构建时从上游获取：

- 传感器用户态：`modules/hardware/tb321fu-sensors-package` 从 libssc、hexagonrpc、iio-sensor-proxy 和 `tb321fu-sensor-debs` 源码构建。libssc、hexagonrpc、iio-sensor-proxy 按 GPL-3.0-only 授权；`tb321fu-sensor-debs` 没有仓库级许可证，其中可能包含没有单独许可的厂商数据。
- 触觉：`modules/hardware/tb321fu-haptics-package` 从 `tb321fu-haptics-debs` 获取。该仓库没有仓库级许可证，包含 AW86937 固件和用户态脚本。
- 相机：Y700 相机改动来自 GUF296 的 libcamera 分支；补丁沿用 libcamera 的 LGPL-2.1-or-later 以及 PipeWire/WirePlumber 的 MIT 许可。

GUF296 的 Linux 内核源码保留 GPL-2.0；libssc、hexagonrpc、iio-sensor-proxy 按 GPL-3.0-only；`tb321fu-sensor-debs` 和 `tb321fu-haptics-debs` 没有仓库级许可证文件，其中也可能包含没有单独许可的厂商数据。本仓库不授予这些未许可载荷的再分发许可；分发前请向 GUF296 和相关权利人确认条款。

## Valve Steam 客户端

`modules/apps/tb321fu-steam-package/` 下的包装代码为 MIT 许可，但 Steam 客户端和运行时是在运行时从 Valve 下载的，仍为专有软件，适用 Valve 的条款。本仓库不保存 Steam 二进制文件。

## Armada 的专有组件政策

Armada 的 [LICENSE.md](LICENSES/upstream/armada-LICENSE.md) 只处理其开源代码，并明确指向独立的专有固件仓库。本仓库也按同样的方式在构建时从该固件仓库下载，不把固件纳入 GPL 授权。
