# tb321fu-nixos

Lenovo Legion Y700 2025（TB321FU / SM8650）的 NixOS 26.11 配置。仓库只服务这一台平板，没有 `hosts/`；flake 直接提供 `nixosConfigurations.tb321fu`。

## 目录

| 路径 | 内容 |
|---|---|
| `user/config/system/` | 本机的系统配置：账户、硬件值、引导/文件系统、Nix、语言、基础包 |
| `user/config/startup/` | 启动清单：启用哪些服务和应用 |
| `user/config/desktop/` | 显示、Greeter、输入、主题、XDG |
| `user/config/apps/` | 应用配置入口 |
| `user/modules/` | 这台平板的非核心模块：桌面、主题、输入、应用、DSH、sensors/haptics |
| `user/home/` | 用户个人配置与点文件（UMBRIEL/Noctalia） |
| `modules/` | 只够启动到 tty 的精简基础系统：硬件、Btrfs、持久化、boot slot、reboot |
| `resources/` | 固件、字体、运行资源、启动镜像资源 |
| `images/` | super/Btrfs-root 镜像构建 |
| `pkgs/` | 自建包、内核、DSH 包 |
| `tools/` | 镜像/构建脚本 |
| `secrets/`、`private/` | 私有材料；不纳入 git |

边界规则：`modules/` 不放桌面、应用或用户偏好；桌面/应用等非系统模块放 `user/modules/`。`user/config/startup/` 是启用服务/应用的清单，模块本身不替用户决定启用什么。

## 构建

宿主机为 `x86_64-linux`，aarch64 构建通过 `tools/nix-aarch64.sh`（qemu + 私有 chroot store）完成，直接 `nix build` 会报平台不匹配。

```bash
# 先让 git 看见新文件（Nix 只会读取 git 可见的仓库文件）
git add -N .

# NixOS 系统
./tools/nix-aarch64.sh build --no-link --print-out-paths \
  .#nixosConfigurations.tb321fu.config.system.build.toplevel

# 内核（x86_64 交叉构建）
TB321FU_NIX_STORE="$HOME/.cache/tb321fu-nixroot" ./tools/nix-aarch64.sh build \
  .#packages.x86_64-linux.tb321fu-kernel

# DSH（aarch64）
./tools/nix-aarch64.sh build --no-link --print-out-paths \
  .#packages.aarch64-linux.dsh

# 其他自建包
./tools/nix-aarch64.sh build .#packages.aarch64-linux.denial
```

镜像：

```bash
./tools/build-image.sh
```

输出在 `images/out/`，不进 git。内核保持固定输入，修改平板常规配置不会触发内核重编。

## 平板

先把仓库 clone 到平板的持久化 `/etc/nixos` 位置（仓库使用 Git LFS，见下）。平板当前配置已包含 `git-lfs`；首次 clone 前若还没有，可以用 `nix shell nixpkgs#git-lfs` 临时提供：

```bash
nix shell nixpkgs#git-lfs -c bash -c \
  'git lfs install && git clone git@github.com:Aohgga/tb321fu-nixos.git /etc/nixos'
cd /etc/nixos && nix shell nixpkgs#git-lfs -c git lfs pull
```

本地 rebuild：

```bash
sudo nixos-rebuild switch --flake /etc/nixos#tb321fu
```

`nixos-rebuild build` 不需要 root，`switch`/`boot`/`test` 需要 root。普通服务、用户、包和配置变更可在平板本地完成；修改 initrd 或内核仍需要外部构建，因为平板 store 没有完整 initrd 构建输入。启动菜单保留多个 generation；root wipe 会清理 root/home，persistent 数据在 `/persistent`。

## DSH

DSH 使用本机同款 profile 和 bundles，以固定 revision 接入：

```text
deepseek-harness.nix @ d864658ffcbc2515dcb13e94bee0977ad198b8ba
NixKits            @ b9686774f6a5fa88e1efaf04d24ec7b194b4eaa9
```

包在 `pkgs/dsh.nix`，入口为 `.#packages.aarch64-linux.dsh`；安装后命令为 `dsh`。上游 CI 构建 `aarch64-linux`，本仓沿用同一 profile。

## 私有配置

Mihomo 的 `config.yaml` 不在仓库中，镜像只预置公开的 `GEOIP.metadb` 和 `GEOSITE.dat`。平板运行期配置位于：

```text
/persistent/var/lib/mihomo-config/config.yaml
```

不要把代理节点、Wi-Fi 密码、密钥或 DSH 登录凭据提交到仓库。`secrets/`、`private/` 和 `resources/mihomo/config.yaml` 均被忽略。

## Cachix

公开缓存名为 `tb321fu`。`.github/workflows/cachix.yml` 构建并推送：

- x86_64：`tb321fu-kernel`
- aarch64：`denial`、`denial-apps`、`denial-steam`、`droidloom`、`dsh`、`firmware`、`flclash`、`luciole`、`mouselook`、`pingfang`、`plymouth-theme`、`steinerd-bridge`、`tb321fu-sensors`、`tb321fu-haptics`、`zen`

不推送镜像。上传需要 GitHub 仓库 secret `CACHIX_AUTH_TOKEN`；这是 Cachix 的写入凭据，不是 git 密码。需先在 [cachix.org](https://cachix.org) 登录并创建同名公开 cache。创建后把公钥加入 NixOS 的 `trusted-public-keys`，或运行 `cachix use tb321fu`；当前仓库还没有可用的公钥，所以尚未把该缓存设为 substituter。

## Git LFS

`resources/droidloom/droidloom-base-*.pkg.tar.zst` 超过 GitHub 普通文件限制，使用 Git LFS 存储。clone 前需安装 `git-lfs`，否则该文件是 LFS 指针，构建会失败。

## 说明

- 仓库没有 `hosts/`；这台平板就是唯一系统。
- `docs/design.md` 是结构说明，`docs/legacy-README.md` 保留旧版硬件和镜像资料。
- `AGENTS.md` 是后续维护和 agent 的规则，`skills/tb321fu-nixos/SKILL.md` 是仓库级 skill。
