# 安装

本页是手动安装流程；也可以使用 [AI 安装](ai-install.md)。

## 1. 准备

- 一台 x86_64 Linux 构建机，安装支持 flakes 的 Nix；下文命令需要 `git`。
- 一台 TB321FU、USB 线、`adb` 和 `fastboot`。
- 平板 bootloader 已解锁，数据已备份。刷写镜像会清空整个 `userdata`。
- 制作镜像需要网络和较大磁盘空间；首次构建会比较久。

## 2. 克隆仓库

```bash
git clone https://github.com/Aohgga/tb321fu-nixos.git
cd tb321fu-nixos
```

## 3. 定制系统

见[定制](customize.md)。至少确认主用户、密码、桌面/应用选择和 Wi-Fi 配置。不要提交 Wi-Fi 密码、密钥或真实登录凭据。

## 4. 制作镜像

Nix 只能看到 git 可见的文件，先执行：

```bash
git add .
./tools/build-image.sh
```

脚本会生成：

```text
images/out/boot.img
images/out/super.img
images/out/rootfs.img
images/out/flash.sh
images/out/SHA256SUMS
```

仓库提供两套镜像：

- **完整镜像**：使用 `config/configuration.nix`，默认输出到 `images/out/`。
- **纯 TTY 精简镜像**：使用 `config/minimal.nix`，只有 root（密码 `nixos`）、NetworkManager 和 SSH；默认输出到 `images/out/minimal/`，构建命令为 `./tools/build-image.sh --variant minimal`。

两套镜像的 rootfs 都把完整仓库放在 `/etc/nixos`；完整镜像对应 `config#tb321fu`，精简镜像对应 `config#tb321fuMinimal`。

内核已经预编译并随仓库提供，不需要先编译内核。首次构建会下载系统包和 Droidloom/Denial 官方包，耗时较长。使用 flake 时，修改后未加入 git 的新文件 Nix 看不到，因此构建前要 `git add .`。

## 5. 刷入

先备份数据并确认 bootloader 已解锁，然后：

```bash
cd images/out
./flash.sh
```

精简镜像在 `images/out/minimal/` 执行同样的命令。

脚本会要求输入 `YES` 确认。它会选择当前 boot slot 刷入 `boot.img`，刷入 `super.img`，并用 `rootfs.img` 覆盖 `userdata`；**`userdata` 会被清空，包括所有系统和个人数据**。也可以按脚本末尾的提示手动使用 `adb`/`fastboot`。

## 6. 首次使用

1. 开机进入系统启动菜单，选择 NixOS。
2. 第一次启动可能较慢。
   精简镜像默认进入 tty1，使用 `root` / `nixos` 登录；SSH 使用同一个 root 账号。完整镜像继续使用下面的 greetd 流程。
3. 开机由 greetd 显示 UMBRIEL 登录界面（Noctalia Greeter）。确认用户 `aohg` 并输入密码（默认 `nixos`）登录；点击密码输入框时登录键盘才弹出，点键盘上的 `Hide` 可收起、再点输入框会重新打开，登录面板不会因键盘上移。数字和符号在 `?123`、`#+=` 页。右下角有电源/重启按钮，登录后尽快执行 `passwd` 改密码。
4. 连接 Wi-Fi，检查网络和显示方向。
5. 登录 greeter 由独立的 UMBRIEL compositor 运行；登录成功后切换到 `aohg` 自己的 UMBRIEL/Noctalia 会话。登录界面的会话菜单按已安装的 Wayland 会话生成，当前有 Umbriel、Denial。
6. 需要 Android 应用时执行 `droidloomctl start`，首次按提示完成 Droidloom 初始化。
7. 进入 UMBRIEL 后，顶栏的键盘按钮手动开关独立屏幕键盘（桌面使用 `tb321fu-keypad`，锁屏使用 Noctalia 插件键盘）；锁屏默认只显示“显示键盘”按钮。Noctalia 的 Settings → Security → Noctalia Greeter 可以用 `Sync Now` 把当前配色、字体和输出排列同步到登录界面；本机已为 `aohg` 配置免密同步。`Auto-Sync Greeter` 当前未开启，需要自动同步时在该页打开。Kitty 默认使用 fish，其他终端的 shell 不变。
8. 系统启用了 zram 压缩交换区，大小为可见内存（MemTotal）的 100%。
9. 相机栈由 `libcamera`/PipeWire 提供；画质目前只达到扫码水平，推荐使用 GNOME Camera（`flatpak install flathub org.gnome.Snapshot`）。Denial 的 Camera 应用仍由 Phonewave 的 `braun` 服务提供，没有 TB321FU 的镜头校准，颜色尚未调校。
10. UMBRIEL 已安装 AntiMicroX 并设为自启动（`--tray --eventgen uinput`）；打开它配置手柄到键盘/鼠标的布局即可，不需要 Steam。只有使用 X11/XTest 事件生成时才需要 UMBRIEL 的 `x11_input_allow`。
11. 电源菜单可执行 `/run/current-system/sw/bin/tb321fu-antimicrox-toggle` 开关 AntiMicroX；运行时以 `--tray --eventgen uinput` 启动，再次执行则结束进程。

这台设备的 16GB 物理内存中约 2.4GiB 被高通平台固件、安全世界、多媒体等保留，Linux 可见内存约 13.63GiB；zram 不会增加可见内存。`fastfetch` 的电池行隐藏了电池型号，只显示电量、剩余时间和充放电状态。

如果改过用户名或初始密码，请使用你自己的值。

## 7. 之后修改系统

镜像内自带完整仓库，路径是 `/etc/nixos`；也可以在平板上克隆到例如 `~/.config/tb321fu-nixos`：

```bash
cd /etc/nixos
git pull
# 修改 config/configuration.nix、config/ 或 modules/
```

```bash
git add .
sudo nixos-rebuild switch --flake ./config#tb321fu
# 精简镜像使用：
sudo nixos-rebuild switch --flake ./config#tb321fuMinimal
```

不想在平板上构建时，就修改构建机上的仓库，重新制作镜像并刷入。修改 initrd 仍需要构建机或完整的 initrd 构建输入；内核升级属于维护操作，见[内核与预编译缓存](../maintainer/kernel.md)。
