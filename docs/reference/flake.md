# flake 与模块导出

## 根 flake

[flake.nix](../../flake.nix) 是设备模块库：

- 输入只有 `nixpkgs`，用于交叉构建 `pkgs/kernel`。
- 输出只有：
  - `nixosModules.tb321fu`
  - `nixosModules.default`（等价别名）
- 模块导入 [base.nix](../../base.nix)，并把 `tbKernel` 注入为 NixOS 模块参数。
- 不定义 `nixosConfigurations`、`images`，不引用 `nix-flatpak`、`qtengine`、`nixpkgs-unstable`。

导出的最小设备层包含：

- `hardware-configuration.nix`（硬件与 Btrfs）
- `tb321fu-boot-slot`
- `prebuilt-kernel`
- `tb321fu-reboot`
- `tb321fu-audio`
- `tb321fu-camera`
- `tb321fu-sensors`
- `tb321fu-gpu-devfreq`

这些模块的选项和默认值见[模块清单](modules.md)。根模块不包含 `config/`、`tb321fu-primary-user`、桌面和应用。

## config 主机配置 flake

[config/flake.nix](../../config/flake.nix) 是仓库自己的主机配置：

- 输入：
  - `tb321fu`：`path:..`，即根设备 flake。
  - `nixpkgs`：跟随 `tb321fu/nixpkgs`，因此主机和内核使用根 flake 的 nixpkgs 锁定版本。
  - `nixpkgs-unstable`
  - `nix-flatpak`
  - `qtengine`（`nixpkgs` follows `nixpkgs`）
- 输出：
  - `nixosConfigurations.tb321fu`
  - `nixosConfigurations.tb321fuMinimal`（纯 TTY 精简配置）
  - `images.tb321fu`（`boot`、`super`、`rootfs`、`uboot`）
  - `images.tb321fuMinimal`（同上，使用精简配置）
- 主机配置模块列表：

```nix
modules = [
  tb321fu.nixosModules.tb321fu
  ./configuration.nix
  nix-flatpak.nixosModules.nix-flatpak
  qtengine.nixosModules.default
];
```

- `specialArgs` 提供 `unstablePkgs` 和 `tb321fuSrc`；`tb321fuSrc` 用于 [config/configuration.nix](../../config/configuration.nix) 引用根仓库的功能模块。
- 精简配置入口 [config/minimal.nix](../../config/minimal.nix) 只导入根设备模块，不启用桌面、Flatpak、Droidloom 等功能。
- flatpak 和 qtengine 只在这个配置 flake 中引用，不进入根设备 flake。
- 锁文件为 [config/flake.lock](../../config/flake.lock)。

主机自己的功能模块和值文件见[配置](configuration.md)；镜像入口由 [images/](../../images/) 和两个 `images.*` 输出提供。两个 rootfs 都把完整仓库放在 `/etc/nixos`。

## 在 aohg-nixos 或其他 flake 中引用

只需要把根 flake 作为输入，引用其最小设备模块：

```nix
{
  inputs.tb321fu.url = "github:Aohgga/tb321fu-nixos";

  outputs = { self, nixpkgs, tb321fu, ... }: {
    nixosConfigurations.tb321fu = nixpkgs.lib.nixosSystem {
      system = "aarch64-linux";
      modules = [
        tb321fu.nixosModules.tb321fu
        ./hosts/tb321fu/default.nix
      ];
    };
  };
}
```

或者使用别名 `tb321fu.nixosModules.default`。

宿主至少需要声明主机项：

```nix
{ ... }:
{
  nixpkgs.hostPlatform = "aarch64-linux";
  networking.hostName = "tb321fu";
  system.stateVersion = "26.11";
  nixpkgs.config.allowUnfree = true;
}
```

根模块没有声明 `tb321fu.primaryUser`，宿主不能设置这个选项；UMBRIEL、Denial、Droidloom、Steam、用户和其他功能需要在宿主中自行配置，仓库的功能模块不通过根 flake 导出。完整主机配置由 [config/flake.nix](../../config/flake.nix) 自己使用。

根设备模块的 `nixpkgs` 输入只用于内核；其他 flake 可以选择自己的 nixpkgs 版本。仓库自身的 config flake 选择跟随根 flake，以保持预编译内核缓存匹配。
