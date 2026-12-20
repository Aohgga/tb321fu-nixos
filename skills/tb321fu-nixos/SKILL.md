---
name: tb321fu-nixos
description: 维护 Aohgga/tb321fu-nixos 单平板 NixOS 仓库时使用：根 flake + configuration.nix / hardware-configuration.nix，区分 config 与 modules，保留 boot_a/U-Boot 启动链，修改镜像、包来源、预编译内核和检查脚本，并支持 AI 安装。
---

# TB321FU 单平板配置维护

## 结构

- 根 `flake.nix` 定义 `nixosConfigurations.tb321fu` 和 `images.tb321fu`；输入是 `nixpkgs` 与 `nixpkgs-unstable`。
- 根 `configuration.nix` 是配置入口；`hardware-configuration.nix` 导入 TB321FU 硬件和 Btrfs 模块。
- `config/` 只放启用开关和需要修改的值，`modules/` 放启动链、硬件和各功能实现；不要把实现塞进 config。
- 官方选项使用 NixOS 默认值；修改值放 `config/`，启动必需值可留在启动模块。
- 保留设备启动链：ABL → `boot_a` U-Boot → `super` → systemd-boot → 内核/initrd/DTB。`images/` 负责 `boot.img`、`super.img`、`rootfs.img`。
- 系统使用 Mech 风格 impermanence（方案来自 [aohg-nixos](https://github.com/Aohgga/aohg-nixos) 仓库）：每次启动清空 `/` 和 `/home`，只保留
  `config/system/persistence/aohg.nix` 的白名单；`/persistent`、`/persist-home`
  可持有持久数据，仓库可放在 `.config/tb321fu-nixos` 等家目录白名单目录。
  完整列表见 README。
- `pkgs/` 放包，`home/` 是按类 Stow 包布局组织的用户点文件（不使用 stow，Nix 不部署），`resources/` 只放静态资源，`prebuilt/kernel/` 是唯一预编译缓存。
- 每个自定义包必须有中文注释说明创建原因。
- 不再有 `base/` 或 `user/` 分层，也不使用 channel；只维护根 flake。

## 用户文档与维护文档

- `README.md` 面向普通用户：推荐 AI 安装、clone、定制、镜像、刷入、首次使用、日常修改。
- 维护命令、签名、测试、AI 安装规则放 `AGENTS.md`；不要把维护命令写回 README。
- 修改用户可见步骤时同步 README；修改维护方式时同步 AGENTS。
- 内核、热管理、触控、scx 和官方开源包的 bring-up 结论放 `docs/experience.md`。
- 历史版 README 已删除；当前以 `README.md`、`docs/design.md` 和
  `docs/experience.md` 为准。

## 包来源

- 不提交 `*.pkg.tar.zst`。直接使用的包放 `pkgs/`；只给模块当依赖的包放模块目录。Droidloom/Denial 由 `fetchurl` 下载，Denial 应用在 `modules/apps/denial-apps-package`。
- 更新版本时同步 hash 和对应资源说明。
- 仓库不使用 Git LFS；只有 `prebuilt/kernel/` 是预编译缓存。
- 不新增自己的 Cachix workflow；上游 Noctalia/UMBRIEL 的 Cachix substituter 保留。
- 启动链的 U-Boot 由 `pkgs/u-boot` 在仓库内构建；GUF296 启动 loader 已移除。
  GUF296 仍保留传感器/振动运行时载荷来源和内核 GPL 补丁的署名来源，不要误删。

## 内核缓存

- `modules/system/prebuilt-kernel-impl.nix` 用 `builtins.path` 加入本地 substituter；公钥为 `tb321fu-kernel-1`，私钥不入库。
- 更新、签名和缓存替换命令在 `AGENTS.md`；不要放进 README。
- 缓存不含 `linux-modules-shrunk`、initrd 构建输入或其他自建包。
- 7.3.9 内核启用 BTF/sched_ext、Lenovo Sys-Temp/Thermal Control 和
  `scx_loader`；内核/BTF 在主机用 `tools/nix-aarch64.sh` 构建，平板不能直接
  编译内核/模块。Sys-Temp 当前使用主线温区映射，不是原厂 ADC 通道。

## 私有配置

- 通用功能优先使用官方模块；自定义模块只保留平板专属实现，并参照官方模块写法。
- Mihomo 使用官方 `services.mihomo`；`config.yaml` 不入库，运行期位于 `/persistent/var/lib/mihomo-config/config.yaml`。
- 不提交代理节点、Wi-Fi、密钥；`secrets/`、`private/`、`resources/mihomo/config.yaml` 不提交。
- 用 `tools/check.sh` 检查根 flake、配置入口、内核缓存、意外预编译目录和 `pkg.tar.zst`。

## 工作流

1. 读 `README.md`、`docs/design.md`、`docs/experience.md`、`AGENTS.md`。
2. 修改后 `git add -N .` 或 `git add`，让 Nix 看见新文件。
3. 求值：`nix eval --raw .#nixosConfigurations.tb321fu.config.system.build.toplevel.drvPath`。
4. aarch64 构建使用 `tools/nix-aarch64.sh`；镜像用 `tools/build-image.sh`。
5. 提交前运行 `tools/check.sh`，检查 `git status`、私有文件、内核缓存和包来源。

## 常见坑

- aarch64 包不能直接在 x86_64 上裸 `nix build`。
- 修改 initrd 后，平板本地 switch 可能因缺少 initrd 构建输入失败；走宿主机镜像。
- 内核改动后预编译缓存只有内核；平板本地系统构建前要先导入匹配模块，或
  在主机交叉构建系统。主机 `device-tree-overlays` 曾因 Python `libfdt`
  缺失失败，必要时在目标机原生构建 DTB。
- 内核源固定；不要为了构建通过改内核输入。
- 配置里的字体名不会自动安装字体；只修用户字体时可直接放到
  `~/.local/share/fonts` 并 `fc-cache`，不要为一个字体触发无关的系统/内核构建。
- 不要把用户文件或仓库副本放在未列入白名单的家目录路径；`~/tb321fu-nixos`
  重启后会消失。新增持久路径要改 `config/system/persistence/aohg.nix` 并重建。
- 刷写 `rootfs.img` 会清空 `/persistent` 和 `/persist-home`；`no-wipe` /
  `no-persistence` 只用于救援。
- 不替换 `boot_a` 上的 U-Boot，不把 `boot_a` 纳入 `switch`。
- 小改动不要单独提交；一批完整改动验证后只提交一个合并提交。
