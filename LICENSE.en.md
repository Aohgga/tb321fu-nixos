# Licenses

[简体中文](LICENSE.md) | English

The Chinese page is the default version. The official license texts in
[LICENSE](LICENSE) and [LICENSES/](LICENSES/) are English and control.

This repository is a personal NixOS configuration for the Lenovo Legion Y700 /
TB321FU. It contains original code and configuration and adapts work from
several upstream projects.

## Repository code

Copyright (C) 2026 Aohgga and contributors.

Original software and scripts written for this repository are licensed under
the GNU General Public License, version 2 or (at your option) any later version
(`GPL-2.0-or-later`). The GPL-2.0 text is in [LICENSE](LICENSE); the "or later"
option is stated here.

## Prior work

Parts of this configuration, including `user/pkgs/mouselook`, were ported from
the author's earlier [aohg-nixos](https://github.com/Aohgga/aohg-nixos)
repository (`dinit/pkgs/mouselook`). The `mouselook` source carries an MIT SPDX
header; no repository-wide license file was found in that earlier repository.

## Adapted GPL-3.0-or-later files

Some files are adaptations of third-party GPL-3.0-or-later works and remain
under that license:

- `user/modules/apps/denial.nix` — adapted from Denial, copyright Doctor Logix.
- `user/modules/apps/droidloom.nix` — adapted from Droidloom, copyright Doctor Logix.
- `user/home/umbriel/squeekboard/us_wide.yaml` — copied from Squeekboard 1.43.1.

The GPL-3.0-or-later text is in
[LICENSES/GPL-3.0-or-later.txt](LICENSES/GPL-3.0-or-later.txt). Because the
repository includes these files, a combined distribution must comply with
GPL-3.0-or-later. GPL-2.0-or-later permits use under GPLv3.

## Upstream and bundled works

Other source, configuration and binary resources come from other projects and
retain their upstream licenses. See
[THIRD_PARTY_NOTICES.en.md](THIRD_PARTY_NOTICES.en.md) and the upstream license files
in [LICENSES/upstream/](LICENSES/upstream/). In particular:

- Armada's own code is GPL-2.0-or-later.
- The Linux kernel is GPL-2.0; device trees may be BSD-3-Clause; individual
  patches retain their SPDX notices.
- Denial, Droidloom and denial-apps are GPL-3.0-or-later; denial-apps icons are
  CC BY-SA 4.0.
- Phonewave and denial-gaming are MIT.
- Noctalia and Umbriel are MIT.
- Squeekboard is GPL-3.0-or-later.
- MetaCubeX meta-rules-dat (GEOIP/GEOSITE) is GPL-3.0.
- Nvim/LazyVim are Apache-2.0; mouselook is MIT.

This list is a summary; the notices and upstream license texts control.

## Proprietary and unlicensed components

Some device firmware, Apple PingFang fonts and some GUF296 boot/sensor/haptics
payloads are proprietary or have no license declaration. They are not covered by
the GPL or any other open-source license in this repository; see
[PROPRIETARY.en.md](PROPRIETARY.en.md). They are kept only for the device owner's use
and should be removed or expressly authorized before public distribution.

## Full texts

Standard license texts are in [LICENSES/](LICENSES/). Upstream-specific notices
are in [LICENSES/upstream/](LICENSES/upstream/).

This repository is provided without any warranty.
