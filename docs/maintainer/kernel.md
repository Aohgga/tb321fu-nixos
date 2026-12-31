# 内核与预编译缓存

## 当前内核

- 版本：Linux 7.4；目标架构 aarch64。
- 启用 `DEBUG_INFO_BTF`、`SCHED_CLASS_EXT`、`LENOVO_SYS_TEMP`、`LENOVO_THERMAL_CONTROL`。
- Linux 7.4 只包含 Rust binder；配置必须保留 `CONFIG_RUST=y` 和 `CONFIG_ANDROID_BINDER_IPC_RUST=y`，Droidloom 依赖 binderfs/binder 接口。
- 当前裁剪配置只保留 `ARCH_QCOM`/`ARCH_KIRBY`，启用 `FORTIFY_SOURCE`、`HARDENED_USERCOPY` 和默认 PSI；关闭其他 ARM64 平台、Xen/KVM/VFIO/VirtIO、Hibernation/Kexec/CrashDump、未使用的网络/GPU/文件系统及调试子系统。Rust binder、SELinux、BTF、sched_ext 和 Droidloom 所需的文件系统保留。
- 系统默认运行 `scx_loader`（`scx_lavd`）。
- 热管理仍是近似实现：Sys-Temp 使用主线温区映射，不是原厂 ADC 通道，也没有原厂热策略 HAL。详见[经验记录](experience.md) 和[7.4 补丁](kernel-patches-7.4.md)。

## 配置与输入锁定

- 根 [flake.nix](../../flake.nix) 的 `nixpkgs` 输入用于构建 `tbKernel`；config [flake.nix](../../config/flake.nix) 的 `nixpkgs` 跟随根 flake 的 `tb321fu/nixpkgs`，因此内核与主机使用同一 nixpkgs 版本。
- 修改根 flake 的 `nixpkgs` 或内核输入会改变内核 derivation，可能使预编译缓存失配；必须重新构建、签名并更新 `prebuilt/kernel/`。
- `config/flake.nix` 中 `tb321fu` 的 `nixpkgs` follows 是保持内核缓存匹配的关键；不要把主机更新成独立 nixpkgs 而忘记重新生成缓存。
- 修改内核源码、配置或补丁后，也要求平板导入匹配的模块输出，或直接使用主机交叉构建后的完整系统。

## 构建

内核的 derivation 是 `x86_64-linux`，必须在 x86_64 构建机上构建；平板不能作为新内核/模块的构建机。

```bash
./tools/update-prebuilt-kernel.sh
```

脚本在私有 store `$HOME/.cache/tb321fu-nixroot` 中构建内核的 `out` 和 `modules` 输出，用 `$HOME/Documents/tb321fu-kernel-key/tb321fu-kernel-key.sec` 签名，并整体替换 `prebuilt/kernel/`，同时移除旧 NAR/narinfo。`TB321FU_NIX_STORE` 和 `TB321FU_KERNEL_KEY` 可覆盖默认路径。

修改 nixpkgs、内核配置、补丁或 DTS 后必须运行一次；否则缓存仍指向旧内核，平板会在构建系统时尝试本地构建新内核的 modules。

缓存签名密钥为 `tb321fu-kernel-1`；公钥在 `modules/system/prebuilt-kernel-impl.nix`，私钥不入库。重新生成密钥时同步更新公钥。

## 缓存范围

- `prebuilt/kernel/` 包含内核的 `out` 和 `modules` 两个输出。
- 不包含 `dev`、`linux-modules-shrunk`、initrd 构建输入或其他自建包。
- `modules/system/prebuilt-kernel-impl.nix` 用 `builtins.path` 把缓存加入 store，因此不依赖仓库 clone 位置。
- `tools/check.sh` 逐个校验所有 narinfo 的签名、narinfo/NAR 和旧条目，并在求值模式下核对缓存是否对应当前配置的内核 `out` 与 `modules`。

## 构建陷阱

- BTF 构建较重；7.4 已启用 `DEBUG_INFO_BTF` 和 `SCHED_CLASS_EXT`，不要重新加入 `CONFIG_DEBUG_INFO_NONE=y`。
- 7.4 的 binder 是 Rust 实现；不要禁用 `CONFIG_RUST` 或 `CONFIG_ANDROID_BINDER_IPC_RUST`，否则 Droidloom 的 Android cell 会因找不到 binderfs/binder 设备而反复退出。
- 内核/BTF 不要在平板上直接构建。
- 平板不应本地构建内核。`aohg-nixos` 的 `nrs` 会在构建前导入新 pin 的本地预编译缓存；前提是 `prebuilt/kernel/` 已包含匹配的 `out` 与 `modules`。缓存漏掉 modules 时，平板会尝试构建内核并在 `installkernel` 上报 `required system: x86_64-linux / current system: aarch64-linux`。
- 主机交叉构建 `device-tree-overlays` 曾因 Python `libfdt` 缺失失败；可在目标机原生构建 DTB，或补齐构建输入。
- 内核改动用 `nixos-rebuild boot`，重启验证后再日常 `switch`，保留旧 generation 作为回退。
- 内核补丁和 DTS 来源见[7.4 补丁](kernel-patches-7.4.md)、[7.3.9 旧补丁](kernel-patches-7.3.9.md)、[7.2.6 旧补丁](kernel-patches-7.2.6.md)；完整 bring-up 记录见[经验记录](experience.md)。

## 验证

- 缓存应同时匹配当前配置的内核 `out` 和 `modules`：

```bash
./tools/check.sh
# 只校验缓存与仓库结构，跳过 flake 求值：
./tools/check.sh --skip-eval
```

- 平板启动后核对：

```bash
uname -r
sysctl kernel.sched_ext_enabled 2>/dev/null || true
cat /sys/kernel/btf/vmlinux >/dev/null && echo btf-ok
systemctl status scx_loader
ls /sys/class/thermal/thermal_zone*/type
```

热管理边界和待办见[经验记录](experience.md)。
