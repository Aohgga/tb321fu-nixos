# Home dotfiles

This directory is organized in a GNU Stow-like package layout: one package
per application, with each file keeping its home-relative path.

Nix does not deploy or overwrite these files, and no `stow` command is used.
The layout is only for manual organization and copying into `$HOME`.

Current packages: `noctalia`, `kitty`, `antimicrox`, `yazi`.

- `noctalia` contains `~/.config/noctalia/` and
  `~/.local/state/noctalia/settings.toml`.
- `antimicrox` also contains the gamepad controller mapping from
  `~/Documents/gamepad.gamecontroller.amgp`.
- Never add Mihomo, SSH/GPG, browser profiles, tokens, or other secrets.
