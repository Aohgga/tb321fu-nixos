# Repository layout

This repository is a single-tablet NixOS configuration. There is no `hosts/`
layer: the tablet is the only system, so the flake builds
`nixosConfigurations.tb321fu` directly from `user/`.

- `user/config/system` — system values (account, hardware, filesystem,
  persistence, Nix, locale).
- `user/config/startup` — which services and applications are enabled.
- `user/config/desktop` — UMBRIEL/Greeter, input, Qt, XDG.
- `user/config/apps` — application modules enabled for this tablet.
- `user/modules` — non-core modules owned by this tablet configuration
  (desktop, theme, apps, input, userland).
- `user/home` — personal UMBRIEL/Noctalia configuration and dotfiles.
- `modules` — the minimal base system, enough to boot to a tty: hardware,
  Btrfs, persistence, boot slot and reboot.  Desktop and application modules
  do not live here.
- `resources` — static firmware, fonts, app payloads and boot resources.
- `images` — super/Btrfs-root image construction.
- `pkgs` — custom packages and the patched kernel.
- `tools` — build and image scripts.
- `secrets` — untracked private material; nothing sensitive is committed.

Private runtime files such as the mihomo profile are **not** in git. On the
tablet they live under `/persistent/var/lib/mihomo-config/config.yaml`; the
image builder only seeds the public geodata.
