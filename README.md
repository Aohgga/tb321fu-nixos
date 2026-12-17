# tb321fu-nixos

Lenovo Legion Y700 2025（TB321FU / SM8650）的 NixOS 26.11 配置。flake 提供 `nixosConfigurations.tb321fu`。

## 目录

| 路径 | 内容 |
|---|---|
| `user/config/system/` | 本机的系统配置：账户、硬件值、引导/文件系统、Nix、语言、基础包 |
| `user/config/startup/` | 启动清单：启用哪些服务和应用 |
| `user/config/desktop/` | 显示、Greeter、输入、主题、XDG |
| `user/config/apps/` | 应用配置入口 |
| `user/modules/` | 非核心模块：桌面、主题、输入、应用、DSH、sensors/haptics |
| `user/home/` | 用户个人配置与点文件（UMBRIEL/Noctalia） |
| `modules/` | 只够启动到 tty 的精简基础系统：硬件、Btrfs、持久化、boot slot、reboot |
| `resources/` | 固件、字体、运行资源、启动镜像资源 |
| `prebuilt/` | 预编译内核的本地 Nix binary cache |
| `images/` | super/Btrfs-root 镜像构建 |
| `pkgs/` | 自建包、内核、DSH 包 |
| `tools/` | 镜像/构建脚本 |
| `secrets/`、`private/` | 私有材料；不纳入 git |

边界规则：`modules/` 不放桌面、应用或用户偏好；桌面/应用等非系统模块放 `user/modules/`。`user/config/startup/` 是启用服务/应用的清单，模块本身不替用户决定启用什么。

## 预编译内核

内核单独做成仓库内的本地 Nix binary cache，克隆仓库后不需要重新编译内核。

### 缓存内容

`prebuilt/kernel/` 只包含一个内核输出：

```text
prebuilt/kernel/
├── nix-cache-info
├── dg02m5zf5nq02f3cvhf6fw8p0xa92jai.narinfo
└── nar/1lwcikmix4canraccww0rgjp3mf9z9w4sx650qqhcp7gw1m4hr3y.nar.xz
```

对应 store path：

```text
/nix/store/dg02m5zf5nq02f3cvhf6fw8p0xa92jai-linux-tb321fu-aarch64-unknown-linux-gnu-7.3.9
```

- 内核版本：7.3.9，目标架构 aarch64。
- 该 store path 约 214 MiB，压缩后的 NAR 约 19 MB，因此是普通 Git 文件，不使用 Git LFS。
- 缓存只包含内核包本身；不包含 `linux-modules-shrunk`、initrd 构建输入、其他自建包或 DSH。
- 缓存签名密钥为 `tb321fu-kernel-1`。私钥不进入仓库。

### 自动使用方式

`user/config/system/prebuilt-kernel.nix` 把缓存目录加入 substituter，并配置公钥：

```nix
nix.settings = {
  substituters = lib.mkAfter [
    "file:///etc/nixos/prebuilt/kernel"
  ];
  trusted-public-keys = lib.mkAfter [
    "tb321fu-kernel-1:6kjLf6BQTIAcmp/R89N7WskUxwWD8QnNedZtjIxazqM="
  ];
};
```

仓库按前面的方式 clone 到 `/etc/nixos` 时，NixOS 构建会自动使用这个缓存，不需要额外命令。若仓库不在 `/etc/nixos`，需要同步修改该文件里的路径。

### 验证

在平板上可以直接确认缓存已经可读：

```bash
nix path-info --store file:///etc/nixos/prebuilt/kernel \
  /nix/store/dg02m5zf5nq02f3cvhf6fw8p0xa92jai-linux-tb321fu-aarch64-unknown-linux-gnu-7.3.9
```

查看缓存文件：

```bash
cat prebuilt/kernel/nix-cache-info
cat prebuilt/kernel/dg02m5zf5nq02f3cvhf6fw8p0xa92jai.narinfo
```

`narinfo` 中应包含 `Sig: tb321fu-kernel-1:...`。

### 更新内核缓存

修改内核源码、配置或补丁后，按以下流程重建缓存：

```bash
STORE="$HOME/.cache/tb321fu-nixroot"
KEY="$HOME/.cache/tb321fu-kernel-key.sec"

# 1. 编译内核输出（x86_64 宿主机交叉构建）
KERNEL="$(nix --store "$STORE" build --no-link --print-out-paths \
  .#packages.x86_64-linux.tb321fu-kernel)"

# 2. 用现有私钥签名
nix --store "$STORE" store sign --key-file "$KEY" "$KERNEL"

# 3. 写入仓库内缓存
nix --store "$STORE" copy --to "file://$PWD/prebuilt/kernel" "$KERNEL"
```

如果重新生成签名密钥，需要同时更新 `prebuilt-kernel.nix` 里的公钥；私钥不要提交。替换内核后，旧缓存文件应从 `prebuilt/kernel/` 移除，避免仓库同时保留多个内核。

## 构建

宿主机为 `x86_64-linux`，aarch64 构建通过 `tools/nix-aarch64.sh`（qemu + 私有 chroot store）完成。先让 Nix 看见新文件：

```bash
git add -N .

# 检查私有文件、内核缓存和 flake 求值
./tools/check.sh
```

其余自建包和 NixOS 系统按需构建；内核请优先使用上面的预编译缓存：

```bash
# NixOS 系统
./tools/nix-aarch64.sh build --no-link --print-out-paths \
  .#nixosConfigurations.tb321fu.config.system.build.toplevel

# 镜像
./tools/build-image.sh
```

镜像输出在 `images/out/`，不进 git。

## 平板

把仓库 clone 到平板的持久化 `/etc/nixos` 位置。仓库中的 Droidloom 源包使用 Git LFS，clone 前需要 `git-lfs`；仓库配置已包含该包：

```bash
nix shell nixpkgs#git-lfs -c bash -c \
  'git lfs install && git clone git@github.com:Aohgga/tb321fu-nixos.git /etc/nixos'
cd /etc/nixos && nix shell nixpkgs#git-lfs -c git lfs pull
```

本地 rebuild：

```bash
sudo nixos-rebuild switch --flake /etc/nixos#tb321fu
```

`nixos-rebuild build` 不需要 root，`switch`/`boot`/`test` 需要 root。修改 initrd 仍需要外部构建或完整的 initrd 构建输入；预编译缓存只覆盖内核。启动菜单保留多个 generation；root wipe 会清理 root/home，persistent 数据在 `/persistent`。

## DSH

DSH 定义在 `pkgs/dsh.nix`，使用固定输入；没有放进预编译内核缓存。安装后的命令为 `dsh`。

## 限制

- `prebuilt/kernel/` 只有内核；不包含内核模块、initrd 构建输入、DSH、Droidloom、Denial 或其他自建包。
- 修改 initrd 仍可能需要外部构建或完整的 initrd 构建输入；预编译内核不能替代 initrd 构建。
- DSH 的完整 aarch64 构建尚未完成端到端验证，当前只已验证包求值。
- `resources/` 中 Droidloom/Denial 的 `.pkg.tar.zst` 是构建这些应用的输入，不是预编译缓存；没有放进 `prebuilt/`。
- 仓库中的 Droidloom 源包使用 Git LFS；首次 clone 必须安装 `git-lfs`。
- 内核缓存按 `/etc/nixos/prebuilt/kernel` 配置；仓库放在其他位置时需要修改 `prebuilt-kernel.nix` 的 file URL。

## 私有配置

Mihomo 的 `config.yaml` 不在仓库中，镜像只预置公开的 `GEOIP.metadb` 和 `GEOSITE.dat`。平板运行期配置位于：

```text
/persistent/var/lib/mihomo-config/config.yaml
```

不要把代理节点、Wi-Fi 密码、密钥或 DSH 登录凭据提交到仓库。`secrets/`、`private/` 和 `resources/mihomo/config.yaml` 均被忽略。

## Git LFS

`resources/droidloom/droidloom-base-*.pkg.tar.zst` 超过 GitHub 普通文件限制，使用 Git LFS 存储。clone 前需安装 `git-lfs`，否则该文件是 LFS 指针，构建会失败。

## 参考项目与上游

- [aohg-nixos](https://github.com/Aohgga/aohg-nixos)：模块分层、启动清单、UMBRIEL/Noctalia 用户配置、持久化和打包约定。
- [Droidloom](https://github.com/denialwm/droidloom)、[Denial](https://github.com/denialwm/denial)、[denial-apps](https://github.com/denialwm/denial-apps)、[Phonewave](https://github.com/denialwm/phonewave)、[denial-gaming](https://github.com/denialwm/denial-gaming)：设备应用、启动器和应用负载。
- Linux 7.3.9 内核、DTS 和补丁：Armada TB321FU、GUF296 以及 `pkgs/kernel/PATCHES.md` 中列出的上游工作。

完整的上游清单、许可证与设备限制见 `docs/legacy-README.md`。
