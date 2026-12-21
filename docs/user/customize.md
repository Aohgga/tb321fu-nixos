# 定制

在 GitHub 上 fork 仓库并 clone 自己的 fork，或者直接修改本地仓库。

## 入口文件

- [config/configuration.nix](../../config/configuration.nix)：主机配置入口，导入功能模块以及三个配置值文件。
- [config/system.nix](../../config/system.nix)：启动展示、主用户、Nix/overlay、时区/语言、网络、服务、Flatpak、XDG 等系统值。
- [config/desktop.nix](../../config/desktop.nix)：UMBRIEL/Noctalia、输入法、mouselook、ydotool 和主题。
- [config/apps.nix](../../config/apps.nix)：应用包和功能开关。
- `hardware-configuration.nix`：导入 TB321FU 硬件和 Btrfs 模块。
- `modules/`：启动链、硬件和各功能封装的实现；每个功能通过 `tb321fu.*.enable` 在 `config/` 开启。
- `pkgs/`、`resources/`：包和静态资源。
- [config/flake.nix](../../config/flake.nix)：仓库自己的主机配置 flake；设备层由根 flake 的 `nixosModules.tb321fu` 提供。

## 修改用户名和密码

`aohg` 这个用户名还出现在部分桌面、输入和应用模块里。最简单是保留用户名只改密码：

```nix
# config/system.nix
users.users.${config.tb321fu.primaryUser.name} = {
  initialPassword = "你的密码";
  # ...
};
```

如果要换用户名，全局搜索 `aohg` 并逐处修改，再构建验证。

## 启用或关闭功能

功能开关位于 `config/` 的三个值文件中；模块提供的选项和默认值见[模块清单](../reference/modules.md)。例如：

```nix
# config/apps.nix
tb321fu.apps.steam.enable = true;
tb321fu.apps.denialApps.enable = true;
```

设备和启动必需模块默认开启；如果宿主自己提供文件系统或启动链，需要相应关闭 `tb321fu.system.btrfs.enable`、`tb321fu.system.bootSlot.enable` 等选项，避免重复定义。

## 添加软件和模块

- 独立软件包定义放 `pkgs/`；某个模块私有的包放对应 `modules/` 目录。
- 自定义 NixOS 模块放 `modules/`，再在 `config/configuration.nix` 中导入。
- 配置值放三个值文件；不要把模块实现塞进 `config/`。
- 新增文件后执行 `git add`，否则 flake 中的 Nix 看不到。
- 新包必须带中文注释说明为什么需要创建它；版本更新时同步 URL、`hash` 和[资源来源记录](../reference/resources.md)。

## 重建和发布

```bash
git add .
sudo nixos-rebuild switch --flake ./config#tb321fu
```

或者重新制作镜像并刷入，见[安装](install.md)。不要提交 Wi-Fi 密码、密钥或真实登录凭据；私有边界见[私有材料](../maintainer/private.md)。
