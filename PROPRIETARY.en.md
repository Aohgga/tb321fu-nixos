# Proprietary and unlicensed components

[简体中文](PROPRIETARY.md) | English

The components documented here are **not** covered by this repository's GPL
license and are **not** granted any open-source license. They are present for
device support and offline builds, not as a statement that redistribution is
permitted. If you publish this repository, remove these components or obtain
permission from the rights holders.

## Lenovo/Qualcomm firmware

Path: `resources/firmware/`

Source: <https://github.com/enij90/firmware-lenovo-tb321fu> (the README is
copied to
[LICENSES/upstream/firmware-lenovo-tb321fu-README.md](LICENSES/upstream/firmware-lenovo-tb321fu-README.md)).

The upstream README states:

> These files are the property of Qualcomm Technologies, Inc., Lenovo and their
> suppliers. They are redistributed only so that owners of this tablet can run
> Linux on it, as Armada, ROCKNIX and postmarketOS do for other devices. No
> license is granted by this repository. If you are a rights holder and want
> them removed, please open an issue and they will be taken down.

That statement explains the upstream repository's policy; it does not add a
license to the copies kept here.

Armada itself keeps the proprietary firmware in that separate repository and
downloads it at image-build time. This repository currently stores copies of
the firmware locally.

## Apple PingFang fonts

Path: `user/resources/fonts/pingfang/`

PingFang is Apple's proprietary system font. No license, permission or source
grant for these 24 `.otf` files is included in this repository. Do not
redistribute them publicly unless you have the necessary permission; an
open-source replacement would be required for a fully open repository.

## GUF296 boot, sensor and haptics payloads

Paths:

- `resources/boot/` — boot/GRUB images from
  <https://github.com/GUF296/ubuntu-y700-build-ci>.
- `user/resources/hardware/sensor-payload/` — payload from
  <https://github.com/GUF296/tb321fu-sensor-debs>.
- `user/resources/hardware/haptics-payload/` — payload from
  <https://github.com/GUF296/tb321fu-haptics-debs>.

The upstream repositories checked here do not contain a license file. Some
contained headers or source components may carry their own GPL/LGPL notices,
but the binary payloads may also contain vendor-supplied firmware or data with
no declared license. No redistribution license is granted by this repository;
confirm the terms with GUF296 and the relevant rights holders before
distributing these files.

## Valve Steam client

The packaging code under `user/pkgs/tb321fu-steam/` is MIT-licensed, but the
Steam client and runtime are downloaded at runtime from Valve and remain
proprietary under Valve's terms. No Steam binaries are stored in this
repository.

## Armada proprietary policy

Armada's [LICENSE.md](LICENSES/upstream/armada-LICENSE.md) is concerned with its
open-source code and explicitly points to the separate proprietary firmware
repository. The firmware copies in this repository follow that separate
repository's policy, not Armada's GPL license.
