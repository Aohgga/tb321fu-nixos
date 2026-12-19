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

## GUF296 启动、传感器和振动载荷

这些载荷不再保存在仓库中，由构建时从 GUF296 上游下载：

- 启动：`images/default.nix` 从 <https://github.com/GUF296/ubuntu-y700-build-ci>
  commit `4f87bbc51c6e8ab4434d421bd16fac3f7a8cb1d3` 的
  `source/boot-image/boot.img.7z` 下载，SHA-256
  `a9c2e176b34d3205f8f71b5819c58d215dcb993395191d8d44f37d922f592b02`；解出
  `boot.img` 作为 `boot_a` UEFI loader。仓库不再保存此前修改过 logo 的
  `boot-nixos.img`。
- 传感器：`modules/hardware/tb321fu-sensors-package` 从
  <https://github.com/GUF296/tb321fu-sensor-debs> release
  `tb321fu-sensor-debs-20260627.1` 的
  `tb321fu-sensor-debs_20260627.1_arm64.tar.gz` 下载，SHA-256
  `62ebf6fb41730b9f52da2efc99ac5807fd41dd39d7f97dea070ba5f5ce34ab10`。
- 振动：`modules/hardware/tb321fu-haptics-package` 从
  <https://github.com/GUF296/tb321fu-haptics-debs> release
  `tb321fu-haptics-debs-20260627.2` 的
  `tb321fu-haptics-debs_20260627.2_arm64.tar.gz` 下载，SHA-256
  `5a87f510ad07ba60a8a2a663a0782e6f186a56b1586d52c816425fab45b20a37`。

GUF296 的 Linux 内核源码保留 GPL-2.0，但这些构建仓库和二进制载荷没有仓库级许可证文件；其中也可能包含没有单独许可的厂商数据。本仓库不授予再分发许可；分发这些载荷前请向 GUF296 和相关权利人确认条款。

## Valve Steam 客户端

`modules/apps/tb321fu-steam-package/` 下的包装代码为 MIT 许可，但 Steam 客户端和运行时是在运行时从 Valve 下载的，仍为专有软件，适用 Valve 的条款。本仓库不保存 Steam 二进制文件。

## Armada 的专有组件政策

Armada 的 [LICENSE.md](LICENSES/upstream/armada-LICENSE.md) 只处理其开源代码，并明确指向独立的专有固件仓库。本仓库也按同样的方式在构建时从该固件仓库下载，不把固件纳入 GPL 授权。
