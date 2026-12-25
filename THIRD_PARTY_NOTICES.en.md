# Third-Party Notices

[简体中文](THIRD_PARTY_NOTICES.md) | English

This repository combines and adapts third-party works. The upstream terms apply
to those components. Full standard license texts are in
[LICENSES/](LICENSES/); exact upstream notices for the projects that publish
custom notices are in [LICENSES/upstream/](LICENSES/upstream/). See
[LICENSE.en.md](LICENSE.en.md) for the repository's own license.

## Armada

- Source: <https://github.com/enij90/armada-tb321fu>
- License: GPL-2.0-or-later; copyright the Armada contributors. The notice is
  copied to [LICENSES/upstream/armada-LICENSE.md](LICENSES/upstream/armada-LICENSE.md).
- This repository derives device support, UCM/WirePlumber/udev configuration and
  other hardware resources from Armada. Armada's `LICENSE.md` also notes that
  its image build tooling derives from Universal Blue `image-template` and
  Bazzite (Apache-2.0) and that device support was adapted from ROCKNIX; those
  components retain their own licenses.
- Armada itself does not store proprietary firmware in its repository. This
  repository also downloads it at build time through `modules/hardware/firmware` from that
  separate repository and does not store it; see
  [PROPRIETARY.en.md](PROPRIETARY.en.md).

## Linux kernel and device trees

- Source: Linux 7.3.9, <https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.3.9.tar.xz>
  (SHA-256 `C042r/po3P6F/uRXXhdgBg+/XUexeU1j+VCcGl3MNK4=`), plus the patches,
  configuration and DTS under [pkgs/kernel/](pkgs/kernel/).
- License: GPL-2.0 for the kernel and kernel patches; the DTS files also carry
  BSD-3-Clause and other SPDX notices. Individual patches in
  [pkgs/kernel/patches/](pkgs/kernel/patches/) retain their own SPDX and
  copyright notices. See [LICENSES/GPL-2.0-only.txt](LICENSES/GPL-2.0-only.txt)
  and [LICENSES/BSD-3-Clause.txt](LICENSES/BSD-3-Clause.txt).
- The prebuilt kernel cache in [prebuilt/kernel/](prebuilt/kernel/) is a binary
  build of the kernel source and patches above.

### Source availability for the prebuilt kernel

The complete corresponding source for the prebuilt kernel is Linux 7.3.9 from
the URL above together with the patches and configuration in `pkgs/kernel/`.
The repository owner offers, for at least three years from the date a binary is
distributed from this repository, to provide a copy of that corresponding source
on request through <https://github.com/Aohgga/tb321fu-nixos/issues>. This offer
applies only to the prebuilt kernel binaries in `prebuilt/kernel/`.

## GUF296

- Source: <https://github.com/GUF296>.
- The Linux kernel branch at <https://github.com/GUF296/linux> retains the
  Linux GPL-2.0 license (`COPYING` states `GPL-2.0 WITH Linux-syscall-note`).
- GUF296's libssc, hexagonrpc and iio-sensor-proxy are licensed under
  GPL-3.0-only; the license text is in
  [LICENSES/GPL-3.0-only.txt](LICENSES/GPL-3.0-only.txt). This repository builds
  the sensor userspace from those source repositories.
- GUF296's build repositories (`tb321fu-sensor-debs`, `tb321fu-haptics-debs`)
  have no repository-level license file. Sensor data and haptics
  firmware/scripts are fetched from those upstream repositories at build time
  rather than stored here; see [PROPRIETARY.en.md](PROPRIETARY.en.md) for their
  license status.
- The Y700 camera changes come from GUF296's libcamera branch. The patches
  retain libcamera's LGPL-2.1-or-later
  ([LICENSES/LGPL-2.1-or-later.txt](LICENSES/LGPL-2.1-or-later.txt)) and
  PipeWire/WirePlumber's MIT license ([LICENSES/MIT.txt](LICENSES/MIT.txt)).

## Denial, Droidloom and denial-apps

- Sources: <https://github.com/denialwm/denial>,
  <https://github.com/denialwm/droidloom>,
  <https://github.com/denialwm/denial-apps>.
- License: GPL-3.0-or-later for the original project code; copyright Doctor
  Logix. Their notices are copied to
  [LICENSES/upstream/denial-LICENSE.txt](LICENSES/upstream/denial-LICENSE.txt),
  [LICENSES/upstream/droidloom-LICENSE.txt](LICENSES/upstream/droidloom-LICENSE.txt)
  and [LICENSES/upstream/denial-apps-LICENSE.md](LICENSES/upstream/denial-apps-LICENSE.md).
- The NixOS integration files `modules/apps/denial.nix` and
  `modules/apps/droidloom.nix` are adaptations of those projects and retain
  GPL-3.0-or-later.
- denial-apps application icons are CC BY-SA 4.0; other bundled components and
  media retain their own licenses and attribution notices.

## Phonewave and denial-gaming

- Sources: <https://github.com/denialwm/phonewave>,
  <https://github.com/denialwm/denial-gaming>.
- License: MIT; copyright notices are in
  [LICENSES/upstream/phonewave-LICENSE.txt](LICENSES/upstream/phonewave-LICENSE.txt)
  and [LICENSES/upstream/denial-gaming-LICENSE.txt](LICENSES/upstream/denial-gaming-LICENSE.txt).
  These packages are not distributed by this repository; the notices are kept
  for completeness and for compatibility with the device application stack.

## Noctalia and Umbriel

- Sources: <https://github.com/noctalia-dev/noctalia>,
  <https://github.com/noctalia-dev/umbriel>.
- License: MIT; copyright Noctalia Authors and Umbriel Authors. Notices are in
  [LICENSES/upstream/noctalia-LICENSE.txt](LICENSES/upstream/noctalia-LICENSE.txt)
  and [LICENSES/upstream/umbriel-LICENSE.txt](LICENSES/upstream/umbriel-LICENSE.txt).
- The Noctalia/UMBRIEL configuration and theme files in this repository are
  adapted from or written for those projects and retain their MIT license.

## Squeekboard

- Source: Squeekboard 1.43.1, `data/keyboards/terminal/us_wide.yaml`.
- License: GPL-3.0-or-later.
- The copied layout is `home/umbriel/squeekboard/us_wide.yaml`.

## Nvim / LazyVim

- License: Apache-2.0. The license text is in
  [LICENSES/Apache-2.0.txt](LICENSES/Apache-2.0.txt); this repository does not
  contain an Nvim/LazyVim configuration.
- Container plugins are not vendored here; they retain their own licenses.

## NixOS and Nixpkgs

- This repository builds against NixOS/Nixpkgs, which is MIT-licensed. No
  Nixpkgs source is vendored here.
- Packages installed unmodified from Nixpkgs are not vendored by this
  repository; their upstream licenses and Nixpkgs package metadata apply, so
  they are not listed individually here.

## Device-specific components

- Lenovo/Qualcomm firmware and GUF296 sensor data and haptics firmware/payloads
  have no open-source license in this repository. They are fetched from
  upstream at build time and not stored here; see
  [PROPRIETARY.en.md](PROPRIETARY.en.md).
- The `tb321fu-steam` wrapper code is MIT-licensed packaging; it downloads
  Valve's proprietary Steam client at runtime, which remains subject to Valve's
  terms.
