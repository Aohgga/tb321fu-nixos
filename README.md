# tb321fu-nixos

NixOS 26.11 for the Lenovo Legion Y700 2025 (TB321FU / SM8650).

This is a single-device repository: no `hosts/` layer. The flake exposes
`nixosConfigurations.tb321fu` and builds the image with `images/`.

## Layout

| Path | Purpose |
|---|---|
| `user/config/{system,startup,desktop,apps}` | This tablet's system configuration, classified like a desktop profile |
| `user/modules/` | Non-core modules owned by this tablet configuration (desktop, theme, apps, input, userland) |
| `user/home` | Personal UMBRIEL/Noctalia settings and dotfiles |
| `modules/` | Minimal base-system modules only: enough to boot to a tty (hardware, Btrfs, persistence, boot slot, reboot) |
| `resources/` | Firmware, fonts, app payloads, boot resources |
| `images/` | Super/Btrfs-root image build |
| `pkgs/` | Custom packages and the patched kernel |
| `tools/` | Build and image scripts |
| `secrets/` | Ignored private material |

See `docs/design.md` for the structure and `docs/legacy-README.md` for the
older hardware/build notes.

## Tablet

The repository is meant to be cloned into the tablet's persistent
`/etc/nixos` location, then rebuilt locally:

```bash
sudo nixos-rebuild switch --flake /etc/nixos#tb321fu
```

`nixos-rebuild build` needs no root; `switch`, `boot` and `test` need root.
Ordinary service, user and package changes can be rebuilt on the tablet.
Changes affecting the initrd or kernel may still require an external build
because the device store does not carry the image's initrd build inputs.

## Private configuration

Mihomo's `config.yaml` is intentionally excluded. On the tablet, keep the
private profile in the persistent runtime directory:

```text
/persistent/var/lib/mihomo-config/config.yaml
```

The image seeds only the public geodata (`GEOIP.metadb`, `GEOSITE.dat`).
Do not commit proxy profiles, keys or network credentials; use `secrets/` or
`private/`, both ignored.

## Image build

```bash
nix build .#images.tb321fu.boot   # or super / rootfs
```

The image outputs and `images/out/` are ignored by git.
