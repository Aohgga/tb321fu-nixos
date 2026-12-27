# 模块清单

这里的“模块”指 NixOS 模块。flake 的导出和加载方式见[flake](flake.md)。

## 根设备模块

根 flake 导出的 `nixosModules.tb321fu` 导入 [base.nix](../../base.nix)。选项全部默认 `true`：

| 模块 | 选项 | 默认 | 用途 |
|---|---|---:|---|
| `modules/hardware/tb321fu-hardware.nix` | `tb321fu.hardware.enable` | `true` | 固件、图形、蓝牙和设备硬件 |
| `modules/hardware/tb321fu-audio.nix` | `tb321fu.hardware.audio.enable` | `true` | 音频 UCM、WirePlumber、触摸/背光 udev |
| `modules/hardware/tb321fu-camera.nix` | `tb321fu.hardware.camera.enable` | `true` | Y700 libcamera/PipeWire 相机栈 |
| `modules/hardware/tb321fu-sensors.nix` | `tb321fu.hardware.sensors.enable` | `true` | 传感器和触觉反馈用户态 |
| `modules/hardware/tb321fu-gpu-devfreq.nix` | `tb321fu.hardware.gpuDevfreq.enable` | `true` | Adreno GPU devfreq 下限 |
| `modules/system/tb321fu-btrfs.nix` | `tb321fu.system.btrfs.enable` | `true` | Btrfs 子卷和挂载 |
| `modules/system/tb321fu-boot-slot.nix` | `tb321fu.system.bootSlot.enable` | `true` | 标记 Qualcomm A/B 启动槽成功 |
| `modules/system/prebuilt-kernel.nix` | `tb321fu.system.prebuiltKernel.enable` | `true` | 注册预编译内核 substituter |
| `modules/system/tb321fu-reboot.nix` | `tb321fu.system.reboot.enable` | `true` | 启动菜单重启到 fastboot/EDL |

`tb321fu-hardware` 和 `tb321fu-btrfs` 由根 [hardware-configuration.nix](../../hardware-configuration.nix) 导入。`tbKernel` 由根 flake 注入；`prebuilt-kernel` 只注册缓存，不选择其他内核。

## 仓库主机的功能模块

这些模块由 [config/configuration.nix](../../config/configuration.nix) 导入，目前**不通过根 flake 的 `nixosModules` 导出**。默认值来自 `lib.mkEnableOption` 或 `lib.mkOption`；仓库主机在三个值文件中启用。

| 模块 | 选项 | 默认 | 仓库主机 |
|---|---|---|---|
| `modules/system/tb321fu-primary-user.nix` | `tb321fu.primaryUser.name`（必填） | 无默认 | `"aohg"` |
| 同上 | `tb321fu.primaryUser.extraGroups` | `[]` | 由模块追加 |
| 同上 | `systemDirs`、`systemFiles`、`homeDirs`、`homeFiles` | `[]` | 在 `config/system.nix` 设置 |
| `modules/desktop/tb321fu-umbriel.nix` | `tb321fu.desktop.umbriel.enable` | `false` | `true` |
| `modules/desktop/tb321fu-session.nix` | `tb321fu.desktop.session.enable` | `false` | `true` |
| `modules/desktop/tb321fu-mouselook.nix` | `tb321fu.desktop.mouselook.enable` | `false` | `true` |
| `modules/desktop/tb321fu-noctalia-keypad.nix` | 无选项 | — | Noctalia 键盘插件，保留给锁屏 |
| `modules/apps/denial.nix` | `programs.denial.enable` | `false` | `true` |
| 同上 | `programs.denial.polkitAgent.enable`、`programs.denial.ddc.enable` | `true`、`true` | 默认 |
| `modules/apps/droidloom.nix` | `programs.droidloom.enable` | `false` | `true` |
| 同上 | `programs.droidloom.gapps` | `false` | `true` |
| `modules/apps/denial-apps.nix` | `tb321fu.apps.denialApps.enable` | `false` | `true` |
| `modules/apps/tb321fu-antimicrox.nix` | `tb321fu.apps.antimicrox.enable` | `false` | `true` |
| `modules/apps/tb321fu-steam.nix` | `tb321fu.apps.steam.enable` | `false` | `true` |

`tb321fu-noctalia-keypad` 没有独立开关，导入后立即生效；它依赖 `home/noctalia/` 里的锁屏键盘插件源。桌面键盘由 `config/desktop.nix` 安装的独立 `tb321fu-keypad` 程序提供，不是 Nix 模块。

## 内部实现

以下文件不是独立的 flake 模块，不直接导入：

- `modules/*/*-impl.nix`：包装模块调用的实现。
- `modules/apps/denial-apps-package/`、`modules/apps/tb321fu-steam-package/`：包定义。
- `modules/desktop/mouselook/`、`modules/desktop/keypad-focus-fcitx5/`：本地子包/插件源。
- `modules/hardware/firmware/`：固件包。
- `modules/hardware/tb321fu-camera-package/`：libcamera/PipeWire/WirePlumber 补丁和包组。
- `modules/hardware/tb321fu-sensors-package/`、`modules/hardware/tb321fu-haptics-package/`：GUF296 传感器和触觉源码包。

## 声明和新增模块

功能模块的典型声明：

```nix
{ config, lib, ... }:
{
  options.tb321fu.example.enable = lib.mkEnableOption "说明";

  config = lib.mkIf config.tb321fu.example.enable {
    # 实现
  };
}
```

- 设备必需模块：把文件放进 `modules/`，加入 [base.nix](../../base.nix)，根 flake 会自动包含；同时需要评估它是否应该进入最小设备层。
- 主机功能模块：放进 `modules/`，加入 [config/configuration.nix](../../config/configuration.nix)，在 `config/` 的值文件中开启；它属于 config flake，不进入根 flake。
- 值模块：只放启用开关和需要修改的值，放 `config/system.nix`、`config/desktop.nix` 或 `config/apps.nix`。
- 新增导出：如果确实要让其他 flake 引用某个功能模块，需要在根 flake 增加单独的 `nixosModules.<name>` 输出；当前没有这样做，以保持根 flake 精简。

## 配置值模块

`config/system.nix`、`config/desktop.nix`、`config/apps.nix` 是仓库主机配置使用的 NixOS 值模块，不是 flake 导出的模块。它们的内容和功能边界见[配置](configuration.md)。
