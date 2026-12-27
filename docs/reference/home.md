# home 点文件

`home/` 按 GNU Stow 类似的包布局组织：每个应用一个目录，文件保留相对 `$HOME` 的路径。

- Nix 不部署、不覆盖这些文件，也不使用 `stow` 命令；该布局只用于手动组织、复制或版本管理用户点文件。
- 当前包包括：`noctalia`、`kitty`、`antimicrox`、`yazi`、`umbriel`。
- `noctalia` 包含 `~/.config/noctalia/` 和 `~/.local/state/noctalia/settings.toml`。
- `antimicrox` 还包含 `~/Documents/gamepad.gamecontroller.amgp` 手柄映射。
- `umbriel` 包含 `~/.config/umbriel/config.toml`，其中配置独立键盘的热角、`Mod+Shift+Escape`、layer 模糊规则和 layer 动画。
- 不要添加 SSH/GPG 私钥、浏览器 profile、token 或其他秘密。
- `home/` 本身不是 Nix 安装逻辑。
