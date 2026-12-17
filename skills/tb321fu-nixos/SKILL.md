---
name: tb321fu-nixos
description: 维护 Aohgga/tb321fu-nixos 单平板 NixOS 仓库时使用：区分无 flake 的基础层与可选的个人 flake/channel 层，修改 user 配置、DSH、镜像、包来源、预编译内核和检查脚本，并支持 AI 安装。
---

# TB321FU 单平板配置维护

## 分层

- 基础层不使用 flake，也不含用户：`default.nix`、`base/`、`modules/`、`pkgs/kernel`、`pkgs/firmware`、`resources/boot`、`resources/firmware`、`prebuilt/kernel/`、`images/`、`tools/`。基础层只到 tty，必须先定制个人层才能登录。
- 个人层在 `user/`：`config/`、`modules/`、`home/`、`pkgs/`、`resources/`。
- 个人层可选 flake：`user/flake.nix`；或不使用 flake 使用 channel：`user/default.nix`（系统）、`user/images.nix`（镜像）、`user/result.nix`（共用求值）。
- 根目录不放 `flake.nix`；flake 只属于个人层。DSH、Noctalia、UMBRIEL、Denial、Droidloom、持久化、音频/触摸/摄像头都是个人内容。

## 用户文档与维护文档

- `README.md` 面向普通用户：推荐 AI 安装、clone、定制、镜像、刷入、首次使用、日常修改。
- 维护命令、签名、测试、DSH 构建、AI 安装规则放 `AGENTS.md`；不要把维护命令写回 README。
- 修改用户可见步骤时同步 README；修改维护方式时同步 AGENTS。

## 包来源

- 不提交 `*.pkg.tar.zst`。Droidloom、Denial、Denial 应用由 `user/pkgs/*` 的 `fetchurl` 下载；Denial 应用使用官方包仓库。
- 更新版本时同步 hash 和对应资源说明。
- 仓库不使用 Git LFS；只有 `prebuilt/kernel/` 是预编译缓存。
- 不新增自己的 Cachix workflow；上游 Noctalia/UMBRIEL 的 Cachix substituter 保留。

## 内核缓存

- `base/prebuilt-kernel.nix` 用 `builtins.path` 加入本地 substituter；公钥为 `tb321fu-kernel-1`，私钥不入库。
- 更新、签名和缓存替换命令在 `AGENTS.md`；不要放进 README。
- 缓存不含 `linux-modules-shrunk`、initrd 构建输入、DSH 或其他包。

## 私有配置

- Mihomo `config.yaml` 不入库；运行期位于 `/persistent/var/lib/mihomo-config/config.yaml`。
- 不提交代理节点、Wi-Fi、密钥、DSH 凭据；`secrets/`、`private/`、`user/resources/mihomo/config.yaml` 不提交。
- 用 `tools/check.sh` 检查基础/个人入口、内核缓存、意外预编译目录和 `pkg.tar.zst`。

## 工作流

1. 读 `README.md`、`docs/design.md`、`AGENTS.md`。
2. 修改后在 flake 模式 `git add -N .`，让 Nix 看见新文件。
3. 求值基础层用 `nix-instantiate`；个人 flake 用 `nix eval ./user#...`；channel 用 `nix-instantiate ./user/default.nix`。
4. aarch64 构建使用 `tools/nix-aarch64.sh`；镜像用 `tools/build-image.sh`（channel 设置 `TB321FU_IMAGE_MODE=channel`）。
5. 提交前运行 `tools/check.sh`，检查 `git status`、私有文件、内核缓存和包来源。

## DSH

- DSH 只属于个人层：flake 输入在 `user/flake.nix`，channel 用 `user/result.nix` 的 `fetchGit`；包在 `user/pkgs/dsh.nix`。
- 验证个人完整系统 `./user#nixosConfigurations.tb321fu.config.system.build.toplevel`；完整 aarch64 构建尚未端到端验证。
- 预生成 presets 在 `user/pkgs/dsh-presets/`；DSH 数据不入库。

## 常见坑

- aarch64 包不能直接在 x86_64 上裸 `nix build`。
- 修改 initrd 后，平板本地 switch 可能因缺少 initrd 构建输入失败；走宿主机镜像。
- 内核源固定；不要为了构建通过改内核输入。
- 不把个人内容放回根目录或基础层；不把维护命令写进 README。
