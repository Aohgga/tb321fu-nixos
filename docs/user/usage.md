# 使用

刷写 `rootfs.img` 会清空整个 `userdata`，包括 `/`、`/home`、`/nix` 和个人数据。

## 相机

- 系统使用 `libcamera`/PipeWire 相机栈；Y700 主摄支持自动对焦，画质目前只达到扫码水平。
- 推荐安装并使用 GNOME Camera（Flatpak `org.gnome.Snapshot`）：

  ```bash
  flatpak install flathub org.gnome.Snapshot
  ```

- Denial Camera 继续通过 Phonewave 的 `braun` 服务；它保留不变，但没有 TB321FU 的镜头校准。

## Droidloom、UMBRIEL 与热点

- Droidloom 的 Android UI 大小由 **每单位输出缩放的 DPI** 控制。Denial 设置里的 Droidloom 档位和这里的 `droidloomctl` **共用同一个** `~/.config/droidloom/density-v1.json`，不是 Denial/UMBRIEL 两套独立值。使用：

  ```bash
  droidloomctl dpi 150
  ```

  数值越小，窗口内容越小；160 是 Android 的基准密度。Denial 设置中的 466/396 预设也是写这个文件；在 Denial 重新选择预设会覆盖当前会话的值。
  `tb321fu-droidloom-density` 用户服务会在会话启动时按桌面写入：**Denial 为 195.5，UMBRIEL 为 150**。因此 Denial Settings 或 `droidloomctl` 的临时修改不会永久改变另一会话；下次进入会话时会被重写。
- Droidloom 的 UMBRIEL 服务排在 `umbriel.service` 之后启动，并随 `graphical-session.target` 停止，避免 UMBRIEL 的 seat/touch 设备尚未就绪。`After=` 只是排序，不是 `Requires=`；Denial 会话下 UMBRIEL 服务未启动，Droidloom 仍可正常启动（已实测）。若某个会话仍出现无法触摸，可临时执行 `systemctl --user restart droidloom.service` 后重新打开应用。
- UMBRIEL/Noctalia 在 DSI 面板没有 EDID 时会由 wlroots 生成 `(null) (null) (DSI-1)` 的显示描述；这是上游名称回退问题，当前没有修改 UMBRIEL 或 Noctalia。
- 桌面触屏键盘由独立程序 `tb321fu-keypad` 提供（源码 `pkgs/tb321fu-keypad/`，由 `config/desktop.nix` 安装），支持热角、`Mod+Shift+Escape`、Noctalia 顶栏按钮和 CSS 自定义。旧的 Noctalia 插件 `tb321fu/keypad` 只保留给锁屏 `lockscreen-keypad@DSI-1`；该插件不修改 UMBRIEL 或 Noctalia。greetd 登录键盘仍由 Noctalia Greeter 客户端内置。详见[屏幕键盘](keypad.md)。
- NetworkManager 热点依赖 `dnsmasq` DHCP/DNS 服务，已将其加入 NetworkManager 的运行 PATH。可直接在系统网络设置中创建热点，或使用 `nmcli device wifi hotspot ifname wlp1s0 ...`；WCN7850 的 AP 模式已由 NetworkManager 识别为可用。**Denial Settings 里的 Hotspot 行是上游 denial-apps 的占位项**（其 README 明确写着尚未实现），不能从那里开关；需要使用热点时请用 `nmcli`。

## 挂起与电源键

- TB321FU 挂起使用 `s2idle`；从锁屏恢复时，电源键只负责唤醒屏幕，不会打开 Noctalia 会话菜单。解锁后电源键仍可打开会话菜单。

更多实现细节见[经验记录](../maintainer/experience.md)。
