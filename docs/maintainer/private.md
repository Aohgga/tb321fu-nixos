# 私有材料

私有材料不进入仓库。禁止提交：

- Wi-Fi 密码和其他个人网络信息；
- SSH/GPG 密钥、登录凭据、浏览器 profile、token；
- `secrets/`、`private/` 中任何真实材料；
- 任何个人网络信息。

仓库内的 `secrets/`、`private/` 只保留占位说明或不应提交的材料；`tools/check.sh` 会检查 git 跟踪的私有路径。

## AI 操作安全

- AI 不得读取、打印或提交真实密钥和凭据；需要时只报告文件是否存在。
- 不得把用户文件、登录信息或私有配置放进 `config/`、`resources/` 或 `docs/`。
- 刷机和清空 userdata 等不可逆操作前，按[AI 安装](../user/ai-install.md) 和 [AGENTS.md](../../AGENTS.md) 取得授权。
- 构建和网络故障先诊断 Nix daemon 和网络本身，不要默认永久修改全局网络配置。
