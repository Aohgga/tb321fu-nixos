# AGENTS.md

本仓库是单台 TB321FU 平板的 NixOS 配置。没有 `hosts/`，不要重新引入。动手前读 `README.md` 和 `docs/design.md`；只做任务要求内的改动。

## 目录边界

| 内容 | 位置 |
|---|---|
| 本机系统值（账户、硬件值、引导、语言、基础包） | `user/config/system/` |
| 启用的服务/应用清单 | `user/config/startup/` |
| 桌面/显示/输入/主题配置入口 | `user/config/desktop/` |
| 应用配置入口 | `user/config/apps/` |
| 本机的非核心模块 | `user/modules/{desktop,apps,hardware}/`、`user/modules/apps/dsh.nix` |
| 用户个人文件/点文件 | `user/home/` |
| 只够启动到 tty 的基础模块 | `modules/`：hardware、Btrfs、persistence、boot-slot、reboot |
| 静态资源 | `resources/` |
| 镜像构建 | `images/` |
| 自建包/内核/DSH | `pkgs/` |
| 工具脚本 | `tools/` |
| 文档 | `docs/`、仓库根 README |

- 顶层 `modules/` 只允许最小基础系统；桌面、主题、输入、应用、DSH、sensors/haptics 等非核心模块放 `user/modules/`。
- 模块提供选项/实现，不默认替用户 enable；启动决定写 `user/config/startup/`。现有代码中若有历史自启用，改动时按此规则收敛。
- `user/config` 的 `system/desktop/apps` 是配置值/导入入口，不要把这些值直接塞回模块。
- `resources/` 只放静态文件；不要把 Nix 逻辑或个人配置放进去。
- 不再创建 `hosts/`。flake 只构建 `nixosConfigurations.tb321fu`。
- 内核输入由 `pkgs/kernel` 单独固定；不要在普通配置修改中改变内核源或重新引入内核重编。

## 私有配置与体积

- 禁止提交：mihomo 的 `config.yaml`、Wi-Fi 密码、密钥、DSH 凭据、任何个人网络信息。
- Mihomo 配置放平板运行期的 `/persistent/var/lib/mihomo-config/config.yaml`；镜像只带公开 geodata。
- `secrets/`、`private/` 和 `resources/mihomo/config.yaml` 在 `.gitignore` 中。
- `resources/droidloom/droidloom-base-*.pkg.tar.zst` 用 Git LFS 保存；不要把它改成普通 Git blob。改动前确认宿主机和 clone 端都安装了 `git-lfs`。
- 不提交 `images/out/`、`result*`、`*.img`、镜像备份。

## 构建与验证

- Nix 只能看到 git 可见文件：新建/改动后先 `git add -N .` 或 `git add`。
- aarch64 构建使用 `tools/nix-aarch64.sh`；不要在宿主机直接裸跑 `nix build` 去找 aarch64 输出。
- 常规验证顺序：`nix eval` → 包构建 → NixOS toplevel 构建 → 镜像表达式求值；需要刷机时再构建镜像。
- 平板本地 rebuild：`sudo nixos-rebuild switch --flake /etc/nixos#tb321fu`。`build` 不需要 root，`switch/boot/test` 需要 root。
- 修改 initrd/内核后，本地 switch 可能因缺少 initrd 构建输入失败；应走宿主机镜像/缓存路径。
- 不要因为一次构建失败就改变内核固定输入或删除功能。
- 仓库级约束见 `skills/tb321fu-nixos/SKILL.md`。

## DSH

- DSH 从固定 flake input 构建，当前 profile 与宿主机一致（`pkgs/dsh.nix`）；不要改成未验证的 upstream profile。
- 上游 CI 支持 `aarch64-linux`；构建验证使用 `.#packages.aarch64-linux.dsh`。
- DSH 凭据和会话数据属于用户运行期数据，放 home/persistent，不入库。

## Cachix

- 目标公开 cache：`tb321fu`；只缓存内核和自建包，不缓存镜像。
- 写入需要 GitHub secret `CACHIX_AUTH_TOKEN`。不要把 token、Cachix 登录凭据写入仓库；禁止用其他用户的缓存凭据。
- 缓存尚未写入时，不要把 `resources/mihomo/config.yaml` 或其他私有材料当作缓存回退。
- 修改缓存范围时同步 `.github/workflows/cachix.yml` 与 README。

## 编辑规则

- 不重排、不批量格式化现有 Nix 文件；改动保持原有顺序与缩进。
- 不顺手重构无关模块；不添加未要求的选项、注释或文件。
- 新功能同时更新 README/设计文档；涉及隐私时检查 `.gitignore`。
- 涉及镜像、内核、initrd、DSH、Cachix 的改动必须给出实际求值/构建验证结果；未验证的部分明确说明。
