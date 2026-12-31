# 构建与检查

## 前置条件

- Nix 支持 flakes；aarch64 产物在 x86_64 构建机上用 `tools/nix-aarch64.sh` 构建。
- 新文件或移动后的文件必须先 `git add -N .` 或 `git add`；flake 只读取 git 可见文件。
- 配置值、模块和 flake 的路径约定见[架构](architecture.md) 和[参考](../reference/flake.md)。

## 求值

根设备 flake：

```bash
nix eval --json .#nixosModules --apply 'x: builtins.attrNames x'
```

主机配置：

```bash
nix eval --raw ./config#nixosConfigurations.tb321fu.config.system.build.toplevel.drvPath
```

镜像输出求值：

```bash
nix eval --json ./config#images.tb321fu --apply 'x: builtins.attrNames x'
nix eval --json ./config#images.tb321fuMinimal --apply 'x: builtins.attrNames x'
```

## 构建镜像

```bash
git add .
./tools/build-image.sh
./tools/build-image.sh --variant minimal
```

`images.tb321fu` 使用完整 `config/configuration.nix`，收集到 `images/out/`；`images.tb321fuMinimal` 使用 `config/minimal.nix`（仅 root/nixos、NetworkManager、SSH、TTY），收集到 `images/out/minimal/`。两个 rootfs 都把完整仓库写到 `/etc/nixos`，供设备上执行 `nixos-rebuild switch --flake /etc/nixos/config#tb321fu` 或 `#tb321fuMinimal`。

脚本通过 `tools/nix-aarch64.sh` 构建 config flake 的对应 `images.*` 输出，每个目录收集：

```text
images/out/boot.img
images/out/super.img
images/out/rootfs.img
images/out/flash.sh
images/out/SHA256SUMS
images/out/minimal/boot.img
images/out/minimal/super.img
images/out/minimal/rootfs.img
images/out/minimal/flash.sh
images/out/minimal/SHA256SUMS
```

镜像输出不提交。`boot_a` 只在刷机流程中更新；`nixos-rebuild switch` 不会更新它。

## 平板本地 rebuild

```bash
git add .
sudo nixos-rebuild switch --flake ./config#tb321fu
```

`build` 不需要 root；`switch`、`boot`、`test` 需要 root。平板不应本地构建内核/模块；`aohg-nixos` 的 `nrs` 会在构建前导入新 pin 的本地预编译缓存，但前提是 `tb321fu-nixos` 的 `prebuilt/kernel/` 已包含匹配的 `out` 与 `modules`。缓存缺失时，平板会尝试构建内核并在 `installkernel` 上报 x86_64 要求。内核变更应先用 `nixos-rebuild boot`，重启验证后再日常 `switch`，并保留旧 generation。

## aarch64 工具

`tools/nix-aarch64.sh` 在非特权 user namespace 中注册静态 qemu，并使用私有 chroot Nix store；不修改宿主机的 binfmt 或 root store。内核的 derivation 本身是 `x86_64-linux`，由 `tools/update-prebuilt-kernel.sh` 直接在私有 store 中构建并刷新 `prebuilt/kernel/`。

```bash
tools/nix-aarch64.sh build ./config#nixosConfigurations.tb321fu.config.boot.kernelPackages.kernel
TB321FU_NIX_STORE=... tools/nix-aarch64.sh build ./config#...
```

没有 `qemu-aarch64-static` 时，脚本会从 `nixpkgs#pkgsStatic.qemu-user` 取用。部分主机交叉构建输入可能缺失（例如 `device-tree-overlays` 的 Python `libfdt`）；必要时在目标机原生构建 DTB，或补齐构建输入。

## 检查

```bash
./tools/check.sh
```

`tools/check.sh` 检查：

- 根和 config flake、锁文件、配置入口、内核 `out`/`modules` 缓存的签名、NAR 及与当前配置的匹配；
- 意外 prebuilt 目录、禁止提交的 `pkg.tar.zst`、私有材料、Cachix workflow 残留；
- config flake 的 `nixosConfigurations.tb321fu` 和 `tb321fuMinimal` 求值。

`--skip-eval` 可跳过求值。提交前运行 `tools/check.sh --skip-eval` 并检查 `git diff --cached`。

## 构建陷阱

- 不要在 x86_64 主机裸跑 aarch64 的 `nix build`；使用 `tools/nix-aarch64.sh`。
- 修改 initrd 后仍可能需要完整 initrd 构建输入；预编译内核不覆盖这部分。
- `tb321fu-nixos` 的 `prebuilt/kernel/` 缺少匹配的 `modules` 时，平板会在构建系统时尝试本地构建内核并触发 x86_64 `installkernel` 错误；先在 x86_64 构建机运行 `tools/update-prebuilt-kernel.sh`。
- 网络或缓存访问异常时先诊断 Nix daemon 和网络本身，不要默认永久绕过网络配置；相关现场记录见[经验记录](experience.md)。
- 不要为了构建通过而修改内核固定输入或删除功能。
- 小改动不要单独提交；一批完整改动验证后再提交，历史整理优先 amend/合并。
