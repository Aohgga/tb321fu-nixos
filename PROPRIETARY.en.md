# Proprietary and unlicensed components

[简体中文](PROPRIETARY.md) | English

The components documented here are **not** covered by this repository's GPL
license and are **not** granted any open-source license. They are not stored in
this repository; the build fetches them from upstream. That does not grant a
right to redistribute them. If you publish this repository or images built from
it, remove these components or obtain permission from the rights holders.

## Lenovo/Qualcomm firmware

At build time, `modules/hardware/firmware` downloads
`firmware-lenovo-tb321fu-2026.10.15.tar.gz` from release `v2026.10.15` of
<https://github.com/enij90/firmware-lenovo-tb321fu> and verifies SHA-256
`951b797a2372abbccb8c5b930de6d34f7e79ad17f893ab2a1975459613c4ea7f`. The
repository no longer stores the firmware files.

The upstream README is copied to
[LICENSES/upstream/firmware-lenovo-tb321fu-README.md](LICENSES/upstream/firmware-lenovo-tb321fu-README.md)
and states:

> These files are the property of Qualcomm Technologies, Inc., Lenovo and their
> suppliers. They are redistributed only so that owners of this tablet can run
> Linux on it, as Armada, ROCKNIX and postmarketOS do for other devices. No
> license is granted by this repository. If you are a rights holder and want
> them removed, please open an issue and they will be taken down.

That statement explains the upstream repository's policy; it does not add a
license to the firmware this repository downloads. Armada also downloads that
firmware from the separate repository instead of storing it in its code
repository.

## GUF296 boot, sensor and haptics payloads

These payloads are no longer stored in the repository; the build fetches them
from GUF296 upstream:

- Boot: `images/default.nix` downloads
  `source/boot-image/boot.img.7z` from
  <https://github.com/GUF296/ubuntu-y700-build-ci> at commit
  `4f87bbc51c6e8ab4434d421bd16fac3f7a8cb1d3`, SHA-256
  `a9c2e176b34d3205f8f71b5819c58d215dcb993395191d8d44f37d922f592b02`, and
  extracts `boot.img` as the `boot_a` UEFI loader. The previously modified
  `boot-nixos.img` is no longer stored in the repository.
- Sensors: `modules/hardware/tb321fu-sensors-package` downloads
  `tb321fu-sensor-debs_20260627.1_arm64.tar.gz` from release
  `tb321fu-sensor-debs-20260627.1` of
  <https://github.com/GUF296/tb321fu-sensor-debs>, SHA-256
  `62ebf6fb41730b9f52da2efc99ac5807fd41dd39d7f97dea070ba5f5ce34ab10`.
- Haptics: `modules/hardware/tb321fu-haptics-package` downloads
  `tb321fu-haptics-debs_20260627.2_arm64.tar.gz` from release
  `tb321fu-haptics-debs-20260627.2` of
  <https://github.com/GUF296/tb321fu-haptics-debs>, SHA-256
  `5a87f510ad07ba60a8a2a663a0782e6f186a56b1586d52c816425fab45b20a37`.

GUF296's Linux kernel source retains GPL-2.0, but these build repositories and
binary payloads have no repository-level license file; they may also contain
vendor data without a separate license. This repository grants no
redistribution right; confirm terms with GUF296 and the rights holders before
distributing these payloads.

## Valve Steam client

The packaging code under `modules/apps/tb321fu-steam-package/` is MIT-licensed, but the
Steam client and runtime are downloaded at runtime from Valve and remain
proprietary under Valve's terms. No Steam binaries are stored in this
repository.

## Armada proprietary policy

Armada's [LICENSE.md](LICENSES/upstream/armada-LICENSE.md) is concerned only
with its open-source code and points to its separate proprietary firmware
repository. This repository likewise downloads that firmware at build time and
does not place it under the GPL.
