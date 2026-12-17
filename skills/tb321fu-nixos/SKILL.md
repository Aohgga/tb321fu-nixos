---
name: tb321fu-nixos
description: 维护 Aohgga/tb321fu-nixos 单平板 NixOS 仓库时使用：修改 user/config 与 user/modules、精简 modules、资源/镜像/工具、DSH aarch64、Cachix、构建验证和 Git LFS 约束。
---

# TB321FU 单平板配置维护

## 先判边界

- 只启动到 tty 的基础模块：`modules/{hardware,system}/`（hardware、btrfs、persistence、boot-slot、reboot）。
- 桌面、主题、输入、应用、DSH、userland 等非核心模块：`user/modules/`。
- 本机系统值：`user/config/{system,startup,desktop,apps}`；个人文件/home：`user/home/`。
- 不再创建 `hosts/`；flake 只构建 `nixosConfigurations.tb321fu`。
- `resources/` 是静态资源；`images/` 是镜像构建；`pkgs/` 是自建包。

## 私有配置

- Mihomo `config.yaml` 不入库；运行期位于 `/persistent/var/lib/mihomo-config/config.yaml`。
- 不提交代理节点、Wi-Fi、密钥、DSH 凭据；`secrets/`、`private/`、`resources/mihomo/config.yaml` 已忽略。
- 大文件 `resources/droidloom/droidloom-base-*.pkg.tar.zst` 走 Git LFS；clone/build 前需安装 `git-lfs`。

## 工作流

1. 读 `README.md`、`docs/design.md`、`AGENTS.md`。
2. 修改后 `git add -N .`，让 Nix 看见新文件。
3. 求值：`./tools/nix-aarch64.sh eval ...` 或宿主机 `nix eval`（aarch64 输出）。
4. 构建：`./tools/nix-aarch64.sh build --no-link ...`；镜像用 `./tools/build-image.sh`。
5. 平板本地：`sudo nixos-rebuild switch --flake /etc/nixos#tb321fu`。
6. 提交前检查 `git status`、私有文件、镜像输出和大文件。

## DSH

- 使用 `pkgs/dsh.nix` 和固定输入 `deepseek-harness` / `nixkits`，保持宿主机同款 profile/bundles。
- 验证 `.#packages.aarch64-linux.dsh`；上游 CI 构建 aarch64。
- DSH 数据在 home/persistent，不入库。

## Cachix

- 公共 cache：`tb321fu`；只推内核和自建包，不推镜像。
- 需要 GitHub secret `CACHIX_AUTH_TOKEN`；先创建同名 Cachix cache 和 token。
- 当前未配置缓存公钥；创建后用 `cachix use tb321fu` 或把公钥加入 NixOS 配置。
- 工作流：`.github/workflows/cachix.yml`。

## 常见坑

- aarch64 包不能直接在 x86_64 上裸 `nix build`，会报 platform mismatch。
- 修改 initrd/内核后，平板本地 switch 可能因缺少 initrd 构建输入失败；走宿主机镜像/缓存。
- 内核源固定；不要为了构建通过改内核输入。
- 不格式化/重排现有 Nix 文件；不顺手重构无关模块。
