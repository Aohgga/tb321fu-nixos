# Licenses

[简体中文](LICENSE.md) | English

The Chinese page is the default version. The official license texts in
[LICENSE](LICENSE) and [LICENSES/](LICENSES/) are English and control.

This repository is a personal NixOS configuration for the Lenovo Legion Y700 /
TB321FU. It contains original code and configuration and adapts work from
several upstream projects.

## Repository code

Copyright (C) 2026 Aohgga and contributors.

Except for files that explicitly carry another license, original software and
scripts written for this repository are licensed under the GNU General Public
License, version 3 or any later version (`GPL-3.0-or-later`). The GPL-3.0 text
is in [LICENSE](LICENSE); the "or later" option is stated here.

## Prior work

Parts of this configuration, including `modules/desktop/mouselook`, were ported from
the author's earlier [aohg-nixos](https://github.com/Aohgga/aohg-nixos)
repository (`dinit/modules/desktop/mouselook`). The `mouselook` source carries an MIT SPDX
header; no repository-wide license file was found in that earlier repository.

## Adapted upstream files

The following files are adaptations or copies of third-party
GPL-3.0-or-later works and are under the same license:

- `modules/apps/denial.nix` — adapted from Denial, copyright Doctor Logix.
- `modules/apps/droidloom.nix` — adapted from Droidloom, copyright Doctor Logix.
- `home/umbriel/squeekboard/us_wide.yaml` — copied from Squeekboard 1.43.1.

The GPL-3.0-or-later text is in
[LICENSES/GPL-3.0-or-later.txt](LICENSES/GPL-3.0-or-later.txt).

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
- Nvim/LazyVim are Apache-2.0; mouselook is MIT.
- GUF296's libssc, hexagonrpc and iio-sensor-proxy are GPL-3.0-only; the
  camera patches retain libcamera's LGPL-2.1-or-later and
  PipeWire/WirePlumber's MIT licenses.

This list is a summary; the notices and upstream license texts control.

## Proprietary and unlicensed components

Some device firmware and GUF296 sensor data and haptics firmware/payloads are
proprietary or have no license declaration. They are not stored in this
repository; the build fetches them from upstream. They are not covered by the
GPL or any other open-source license in this repository; see
[PROPRIETARY.en.md](PROPRIETARY.en.md).

## Full texts

Standard license texts are in [LICENSES/](LICENSES/). Upstream-specific notices
are in [LICENSES/upstream/](LICENSES/upstream/).

This repository is provided without any warranty.
