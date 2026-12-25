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

## GUF296 sensor, haptics and camera components

GUF296 sources and payloads are not stored in the repository; the build fetches
them from upstream:

- Sensor userspace: `modules/hardware/tb321fu-sensors-package` builds libssc,
  hexagonrpc, iio-sensor-proxy and `tb321fu-sensor-debs` from source.
  libssc, hexagonrpc and iio-sensor-proxy are GPL-3.0-only;
  `tb321fu-sensor-debs` has no repository-level license and may contain vendor
  data without a separate license.
- Haptics: `modules/hardware/tb321fu-haptics-package` fetches
  `tb321fu-haptics-debs`; that repository has no repository-level license and
  contains AW86937 firmware and userspace scripts.
- Camera: the Y700 camera changes come from GUF296's libcamera branch. The
  patches retain libcamera's LGPL-2.1-or-later and PipeWire/WirePlumber's MIT
  licenses.

GUF296's Linux kernel source retains GPL-2.0; libssc, hexagonrpc and
iio-sensor-proxy are GPL-3.0-only; `tb321fu-sensor-debs` and
`tb321fu-haptics-debs` have no repository-level license file and may contain
vendor data without a separate license. This repository grants no
redistribution right for those unlicensed payloads; confirm terms with GUF296
and the rights holders before distributing them.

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
