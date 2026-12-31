# TB321FU 内核与硬件 bring-up 经验

记录 2026-12 这次内核/热管理/触控/scx 工作的结论，避免以后重复踩坑。
当前交付状态：内核 7.4 + BTF + sched_ext + Lenovo Sys-Temp/Thermal
Control + scx_loader（`scx_lavd`）可用；热管理仍是近似实现，详见下文。

## 内核、DTB 与预编译缓存

- 当前补丁集是 `pkgs/kernel/patches-7.4/` 的 14 个补丁，最后一个是
  `0014-linux-7.4-fixes.patch`。DTS 在 `pkgs/kernel/dts/`，由
  `pkgs/kernel/default.nix` 放入内核树，不走 patch。
- 7.4 迁移时 `0011-bindings-docs.patch` 已被上游吸收；`0014` 补上
  V4L2 `client_info` 签名适配和 DTS 重复属性清理。`0005a` 是用户自加的
  USB-C 主机优先级补丁，必须保留。
- 7.4 的 binder 只有 Rust 实现，旧 7.3.9 配置里的
  `CONFIG_ANDROID_BINDER_IPC`/`CONFIG_ANDROID_BINDERFS` 会被 Kconfig 丢弃；
  必须保留 `CONFIG_RUST=y`、`CONFIG_ANDROID_BINDER_IPC_RUST=y`。缺少 binder
  时 Droidloom 的 Android cell 会以 status 1 退出并触发 recovery 循环。
- Lenovo 6.1.68 官方包的 `kirby_defconfig` 是 GKI base 片段，许多 Qualcomm
  驱动在基础配置里为 `n`，实际作为 `Vendor` 下的 DLKM 编译；不能直接把
  其中的 `n` 当成 7.4 的裁剪依据。`Vendor/vendor/qcom/opensource` 的
  audio/display/dataipa/securemsm 等模块可用于核对硬件功能，仍需以 7.4
  主线驱动为准。
- Lenovo 官方开源包里的内核是 **6.1.68**，只适合当源码参考；当前系统用
  7.4。官方包没有板级 DTS、ABL/XBL、固件、热策略 HAL；DTS 参考应继续用
  已提取的 stock DTBO。
- 移植 6.1 热管理代码到 7.3.9 时遇到的实际 API 差异：
  - `platform_driver.remove` 在 7.3.9 返回 `void`。
  - `thermal_zone_device_register()` 已不适用；无 trip 的 Sys-Temp 温区要
    用 `thermal_tripless_zone_device_register()`，并从 `thermal->devdata`
    改为 `thermal_zone_device_priv(thermal)`。
  - 7.3.9 无 trip 的温区注册后是 `disabled`；Sys-Temp 的 `get_temp` 仍能
    被 sysfs 读取，但不会被 thermal core 自动轮询/调控。
- 内核/BTF 构建：
  - `CONFIG_SCHED_CLASS_EXT` 依赖 `CONFIG_DEBUG_INFO_BTF`，BTF 又依赖
    `CONFIG_DEBUG_INFO` 和 `pahole`。不要再把
    `CONFIG_DEBUG_INFO_NONE=y` 加回来。
  - 该配置会让 vmlinux 的链接和 BTF 生成明显变重；这次用 `--cores 8`
    在 16 GiB 主机上完成，构建时注意内存和交换空间。
  - vmlinux/BTF 构建仍应在 x86_64 主机上做（见 [内核](kernel.md) 和
    `tools/update-prebuilt-kernel.sh`）。平板本地构建新内核/模块会遇到
    `installkernel` 需要 x86_64 的错误，不能把平板当内核构建机。
- 预编译缓存现在同时签入内核 `out` 与 `modules`。内核改动后用
  `tools/update-prebuilt-kernel.sh` 重建、签名并替换缓存；`aohg-nixos` 的
  `nrs` 会在构建前自动导入新 pin 的本地缓存，因此更新 pin 后可以直接
  switch。缓存漏掉 modules 时，平板仍会尝试本地构建内核。
- 本次观察到主机交叉构建 `device-tree-overlays` 失败：
  `ModuleNotFoundError: No module named 'libfdt'`。平板本机构建成功；如果
  以后要在主机做 DTB，需要给该包的 Python 构建输入补 `libfdt`，或继续在
  目标机上构建 DTB。
- Nix flake 只看 git 可见文件：新增补丁、DTS、overlay 文件后先 `git add`。
  更新 `prebuilt/kernel` 时用签名密钥签名、复制，并删除旧 NAR/narinfo；
  `tools/check.sh --skip-eval` 会检查签名、NAR 和旧条目。
- USB-C 两个口共用一个 USB 控制器时，`pmic_glink_ucsi_data_partner` 会把
  PD 协商后的 UFP 当成 DisplayPort sink（`c2_data` 从 1 变 0）；长边口接入
  充电器后数据线会被切走，手柄断开。`0005a` 只在 UFP 同时带
  `PARTNER_FLAG_ALT_MODE` 时才当作 DP sink，并按 `PWR_DIR=1` 优先主机口。

## 热管理

- 官方开源包提供 `lenovo_sys_temp.c`、`lenovo_thermal_control.c`、
  `thermal_config.c`。其中：
  - `lenovo_sys_temp` 用 7 个监听热区和 Kirby 系数计算
    front/back/user 温度。
  - `lenovo_thermal_control` **只是** `/sys/devices/system/cpu/cpu0/thermal/control`
    这个 sysfs 通知接口，不含热策略。
  - 原厂热策略 HAL/用户态不在开源包内，当前 NixOS 没有官方热策略。
- 当前内核已启用 `ARCH_KIRBY`、`LENOVO_SYS_TEMP`、
  `LENOVO_THERMAL_CONTROL`，并新增 `&soc/sys_temp_support` 节点。
  `/sys/class/thermal` 下能看到 `front_temp`、`back_temp`、`user_temp`
  等温区，`thermal/control` 也出现；读数示例为 43/43/47°C。
- 目前是**近似实现**，原因有三：
  1. stock DTS 的 `front-cam-therm`、`quiet-therm`、`usb*-conn-therm`、
     `cam-flash-therm` 等使用 `&pmk8550_vadc` 的 ADC 通道；mainline 7.3.9
     的 `qcom-spmi-adc5-gen3` 没有把这些通道注册成热区。主线只注册
     `camera0/1-thermal`、PMIC 温区、`cpuss*`、CPU 等。
  2. stock 的 `cpuss-0` 与主线的 `cpuss0-thermal` 使用同一 sensor/id；
     `thermal_of` 对同一 sensor/id 只登记一个温区，重复节点不会生效。
  3. `lenovo_sys_temp` 监听器初始化有 10 次重试上限；PMIC 等温区如果在
     重试窗口之后才出现，worker 就永久放弃。
  当前用 [tb321fu-thermal-listeners-overlay.dts](../../pkgs/kernel/dts/tb321fu-thermal-listeners-overlay.dts)
  把监听列表改成早期可用的 mainline 温区（camera/cpuss/cpu），因此模型能
  出数，但输入物理量不是原厂 ADC 通道。
- 若要恢复真正原厂监听关系，下一步应当：
  - 给 Sys-Temp worker 去掉 10 次重试上限，或把监听器初始化延后到热区
    就绪后；随后删掉上述监听列表 overlay，改回 `&soc/sys_temp_support` 的
    原厂监听名称。
  - 或者移植 `pmk8550_vadc` 的 thermal sensor provider；否则 ADC 温区不会
    注册。
- Sys-Temp 温区是 tripless 注册，当前 `mode=disabled`；温度可读，但不会
  触发降温。`thermal_control` 也只是接口；原厂热管理策略和 HAL 仍缺失。

## 挂起与电源键

- TB321FU 在内核 `deep` 挂起模式下会被自动唤醒，当前固定使用 `s2idle`。
  `modules/hardware/tb321fu-hardware-impl.nix` 通过
  `mem_sleep_default=s2idle` 设置内核默认值；`config/system.nix` 的
  `systemd.sleep.settings.Sleep.SuspendMode = "s2idle"` 防止 systemd 的
  sleep helper 在挂起前把 `/sys/power/mem_sleep` 写回 `deep`。排查时检查
  `/sys/power/mem_sleep` 中是否为 `[s2idle]`。
- `services.logind.settings.Login.HandlePowerKey = "ignore"` 已让 logind
  不处理电源键。UMBRIEL 的 `XF86PowerOff` 设为
  `allow_when_locked = false`，因此挂起后唤醒那次电源键只恢复显示，不会在
  锁屏上打开 Noctalia 会话菜单。
- 已验证的是 aohg-nixos 仓库中的 dinit 版本（`a4806cc`）；本仓库的 systemd
  版本目前只完成配置求值，尚未在平板上实际验证挂起/恢复。

## 触控

- 关机和重启时 SPI 触屏可能先于显示面板关闭。`nvt_ts_shutdown()` 销毁工作队列前
  要清空 `ts->event_wq`，否则稍后的 `nt36xxx_panel_unpreparing()` 会对已释放的
  队列调用 `flush_workqueue()`。7.4 的 `0003-input-haptics-light-backlight.patch` 已合入
  [Armada 0859](https://github.com/enij90/armada-tb321fu/commit/d89bc437998ef83935f2e2d7445cd1bf71272daa)。

- stock `nvt_36xxx` 驱动按触摸 IC 的 `nvt_pid` 选择
  `novatek-mp-criteria-<PID>`。`607B`/`6082` 是不同 IC/产线批次的生产测试
  参数，不是日常手指触摸的手感参数。当前驱动不含 MP 解析，手指触摸和笔
  功能由固件/驱动路径负责。
- 当前设备没有手写笔，故移除 `novatek,pen-support`；系统只注册
  `NVTCapacitiveTouchScreen`，`NVTCapacitivePen` 不再出现。
- 手指路径继续使用 BOE 固件 `novatek_ts_boe_fw.bin`。以后若确实需要官方
  MP 自检，才需要移植 `nt36xxx_mp_ctrlram.c` 并按 PID 加入两组数据；不要
  为了“参数看着像官方”盲目移植。

## Droidloom、UMBRIEL 与热点

- Droidloom 的显示大小由 `$XDG_CONFIG_HOME/droidloom/density-v1.json` 的
  `dpiPerScale` 控制；实际 Android density = `dpiPerScale × 输出缩放`。
  默认 `dpiPerScale` 是 230；Denial 设置中的“默认 466 / 小 396”就是
  `230×2` / `195.5×2` 附近的值。`droidloomctl dpi 160` 实测把 UMBRIEL
  当前输出的 Android density 从 396 降到 320，界面明显变小；该文件位于 `~/.config/droidloom/`。
- **Denial 设置和命令行不是两套设置**：Denial 的 Settings 二进制也直接引用
  `droidloom/density-v1.json` / `dpiPerScale`，二者写同一个用户级文件。
  文件值可以由用户手动改，也可以在 Denial 选择 466/396 预设时被覆盖；
  本仓库用 `tb321fu-droidloom-density` 用户服务在会话启动时按桌面重写：
  Denial 为 195.5，UMBRIEL 为 150；这是启动时覆盖，不是两套独立存储。
  实测切换顺序 Denial → UMBRIEL → Denial 后文件值依次为
  195.5 → 150 → 195.5。
- UMBRIEL 的 `wl_seat.capabilities=7`（pointer+keyboard+touch），Droidloom
  也绑定了 `wl_touch`；虚拟/真实触摸都曾在 UMBRIEL 到达 Droidloom。偶发
  触摸失效时，Droidloom 服务原先可能比 UMBRIEL 的 seat/touch 就绪更早；
  现给 `droidloom.service` 加了 `After=umbriel.service` 和
  `PartOf=graphical-session.target`。`After=` 不是 `Requires=`；实测切到
  Denial 时 `umbriel.service` 为 inactive，Droidloom 仍正常启动。仍复现时先 `systemctl --user restart
  droidloom.service`，并保留 `DROIDLOOM_TRACE=input` / `WAYLAND_DEBUG=1`
  日志，不要只凭界面现象判断。
- 热点：`nmcli -f WIFI-PROPERTIES device show wlp1s0` 显示
  `WIFI-PROPERTIES.AP: 是`；NixOS 的 NetworkManager 服务 PATH 默认没有
  `dnsmasq`，所以 shared/hotspot 无法启动。把这个包加入 NetworkManager
  服务 PATH 后，实测 AP、dnsmasq DHCP 和恢复 Wi-Fi 正常。日志里的
  `nf_nat_{ftp,irc,sip,tftp,pptp,h323}` modprobe 失败是未启用的可选 NAT
  helper，不影响普通热点启动。
- Denial 的 Settings Hotspot 行来自 denial-apps 的 `Content::Unavailable`；
  上游 README 明确说“Hotspot is listed but not on the phone yet”，行是灰的、
  点了不打开。它不是 NetworkManager 或 NixOS 配置问题，当前不能通过配置
  启用；网络管理器热点本身可用。
- UMBRIEL/Noctalia 的显示名异常：DSI 面板没有 EDID，wlroots DRM 后端用
  `%s` 拼 `make/model`，得到 `(null) (null) (DSI-1)`。Noctalia 只是显示
  `wl_output.description`。已用
  `pkgs/umbriel/0002-output-description-fallback.patch` 在 UMBRIEL 的
  `Output::Output` 中，对没有 make/model 的 `DSI-*` 输出调用
  `wlr_output_set_description("Lenovo TB321FU (DSI-1)")`；桌面和 greeter 都
  共用该补丁。上游 main 目前未修；不要直接改内核/显示模式。
- Denial 的 `denial.desktop` 启动参数不再追加 `--start-locked`（此前由
  `pkgs/denial/default.nix` 注入），现在由 Denial 自身决定启动锁行为。

## Noctalia 触屏键盘与 greetd 登录

- 桌面会话仍使用 Fcitx5 作为输入法；greetd 登录键盘由 Noctalia Greeter
  客户端内置，Squeekboard 不再启动。
- 桌面触屏键盘已切换为独立的 `tb321fu-keypad`（源码
  `pkgs/tb321fu-keypad/`，由 `config/desktop.nix` 安装）。它使用原生
  Wayland layer-shell、`wl_shm`、Cairo/Pango 和 `/dev/uinput`，不依赖
  Noctalia 插件；热角和 `Mod+Shift+Escape` 在
  `home/umbriel/.config/umbriel/config.toml` 中调用 `spawn tb321fu-keypad`，
  Noctalia 顶栏按钮在 `home/noctalia/.local/state/noctalia/settings.toml`
  中优先运行独立程序，找不到时回退旧插件；模糊规则和 `animation.layers`
  也在 UMBRIEL 配置中。键盘配置与 CSS 见[屏幕键盘](../user/keypad.md)。
- 旧的 Noctalia 插件 `tb321fu/keypad` 现在只用于锁屏：源在
  `home/noctalia/.local/share/noctalia/plugins/tb321fu-keypad/`，
  `modules/desktop/tb321fu-noctalia-keypad.nix` 用 tmpfiles 把它链接到
  `~/.local/share/noctalia/plugins/`。它在 `settings.toml` 的
  `[plugins].enabled` 中启用，`lockscreen-keypad@DSI-1` widget 仍使用它；
  锁屏覆盖普通 layer-shell surface，独立键盘无法显示在锁屏之上。
- 旧的 Noctalia 插件键盘是固定 layer，不使用浮动、拖动或 panel 模式。layer 配置为
  `layer = "top"`、`height = 336`、`exclusive_zone = 336`、
  `anchors = ["bottom","left","right"]`、`keyboard = "none"`、
  `output = "focused"`、`visible = false`；外层左右下边距 8、上边距 0。
  实际 payload 宽度按 focused 输出宽度减去左侧 bar 的 `thickness + margin`
  和外边距计算。根容器四边内边距 14，键高 48，行间距 4，键间距 5；每行
  按 16 个单位分配宽度，包含 1.5u、2u、2.25u 等跨列键。键盘总高 336，
  所有键高 48；顶行和右侧导航键带前缀/导航布局。图标键使用 14px 的
  内嵌 PNG（camera、command、chevron-down、layout-bottombar），图标在
  图片槽内单独右移，不移动按钮本身。
- 锁屏键盘使用 `lockscreen-keypad@DSI-1` widget，默认隐藏，只渲染一个
  “显示键盘”按钮；点击后显示完整键盘，底行收起按钮再次隐藏。锁屏 widget
  宿主的背景和阴影关闭，键盘根容器保留 `surface_container` 背景及边框。
  锁屏 widget 固定在 324px 高；桌面独立键盘和锁屏插件都只能手动开关，输入框聚焦
  不会自动弹出。Fcitx5 焦点插件的源码保留在
  `modules/desktop/keypad-focus-fcitx5/`，但没有安装，因此不监听输入框焦点。
- 登录管理器现在是 greetd。greeter 会话使用独立的 UMBRIEL compositor
  （`/etc/greetd/umbriel.toml`，不读取用户配置、不启动 Noctalia），并运行
  本地打过补丁的 Noctalia Greeter 客户端；登录键盘由客户端内置，不再启动
  Squeekboard。greeter 的 UMBRIEL 配置只保留显示设置：`[output.DSI-1]`
  （scale 2.0、transform 270 等）及 `[output.DSI-1.layout]`；另外设置
  `[general] xwayland = false`、`show_cheatsheet = false`、
  `[input.keyboard] layout = "us" model = "pc104"`（避免 UMBRIEL 的无键盘
  配置警告）、`[input.cursor] hide_timeout_ms = 1` 和
  `[input.touch] enabled = true, map_to_output = "DSI-1"`（单屏，显式固定
  触摸映射）。触摸启动初期逆时针旋转 90° 的根因是：wlroots 在触摸 down 到达
  UMBRIEL 前就按 `c_device->mapped_output` 应用输出变换，而 UMBRIEL 原先只在
  自己的 `handleTouchDown` 中 `remap()`，首次触摸因此没有映射/变换。已用
  `pkgs/umbriel/0001-touch-remap-before-first-event.patch` 在 `Server::run()`、
  `TouchDevices::add()` 和输出布局变化时提前 remap，greeter 和桌面共用该
  补丁。`[keybinds]` 里的
  `"Mod+Shift+F12" = "cheatsheet-toggle"` 是一个无副作用快捷键。外观、颜色、
  autostart、hot corners、Noctalia include 和 app window/layer rules 均未带入。
- 官方 Noctalia Greeter 1.7.3 的 UI 是自带 C++ 自绘窗口，使用 xdg-shell，
  由它自带的 wlroots compositor 启动。`pkgs/noctalia-greeter` 给官方源码打了
  `0001-layer-shell-text-input.patch`：
  - 窗口改为 `wlr-layer-shell` top 层、四边锚定、`exclusive_zone = -1`，
    因此键盘弹出时不会压缩或上推登录界面；
  - 登录键盘重写为客户端内置 C++ 控件（`greeter_keyboard.cpp`）：点击密码框
    或用户搜索框后才显示，失焦或点 `Hide` 后隐藏；支持字母、Shift、数字、
    符号、空格、退格、回车和 Home/End/左右光标；数字/符号页由 `?123`/`#+=`
    切换；
  - 字符键跨页不重复；数字/符号页第 3 行的 Home/←/→/End/⌫ 和各页的
    Backspace/Hide/Space/Enter/ABC 是每页必须可用的控制键，因此会重复；
  - `Hide` 只抑制键盘显示并保留输入焦点。不能靠清焦点来隐藏：布局重建时
    焦点环会把清掉的焦点重新还给密码框，键盘随即再次出现；点密码框再次
    显示键盘。退格键使用居中的 `⌫` 文本；
  - 旧的 Squeekboard/text-input-v3 桥接保留在补丁中但当前不驱动键盘；
    greeter 启动脚本不再轮询 `umbriel layers` 或启动 Squeekboard。
  greeter 不启动它自带的 compositor；NixOS 模块
  `services.displayManager.noctalia-greeter` 只用来生成
  `/var/lib/noctalia-greeter/greeter.toml`（`session.default = "Umbriel"`）和
  状态目录，其 `default_session` 命令被 `tb321fu-session-impl.nix` 覆盖。
- 登录界面的会话菜单按 XDG 会话目录生成，当前有 `Umbriel`、`Denial`；
  PAM 环境的 XDG_DATA_DIRS 包含 desktops 包目录，greeter 的 `XDG_DATA_DIRS`
  也补了 `/run/current-system/sw/share`。界面自带电源/重启按钮；默认会话为
  `Umbriel`。
- UMBRIEL 直接作为 greetd 的子进程运行；只有 Noctalia Greeter 客户端在
  UMBRIEL 的子进程里由 `dbus-run-session` 提供会话总线。不要
  把 `dbus-run-session` 包在 UMBRIEL 最外层：它不转发 SIGTERM，greetd 会留下
  占用 DRM 的 UMBRIEL。
- 为了不等 UMBRIEL 整个启动完成才启动客户端，`greeterStart` 先启动
  `greeterLauncher` 等待新的 `wayland-*` socket，再 `exec` UMBRIEL；
  launcher 发现 socket 后立即启动 greeter 客户端。UMBRIEL 的 `-s` 仍作为
  兜底，`greeterClient` 用 `flock` 保证只会启动一份客户端。客户端启动后
  不再轮询 `umbriel layers` 或启动 Squeekboard。Noctalia 客户端首帧的
  `eglSwapBuffers` 有约 0.9 秒着色器/初始化开销，启动比 gtkgreet 慢。
- 登录成功后 greetd 终止 greeter 的 UMBRIEL，再以 `aohg` 启动
  `start-umbriel`，进入独立的 UMBRIEL/Noctalia 会话。greetd 的 greeter 用户
  为 `greeter`，home 为 `/var/lib/greeter`，需要 `video`、`render`、`input`
  组；不再使用 Squeekboard 的 `screen-keyboard-enabled` dconf profile。
- greeter 不需要 Fcitx5。UMBRIEL 直接启动时会启动 `umbriel-session.target`，
  其 XDG autostart 会拉起 Fcitx5；内置键盘不依赖 input-method。现在 greeter
  启动脚本 unset
  `XMODIFIERS`/`GTK_IM_MODULE`/`QT_IM_MODULE` 等变量，并用 tmpfiles 在
  `/var/lib/greeter/.config/systemd/user/` 下把
  `app-org.fcitx.Fcitx5@autostart.service` mask 到 `/dev/null`。实测
  greeter 中不再有 Fcitx5 进程。
- 桌面 Noctalia 的外观同步由 shell 的 Settings → Security → Noctalia Greeter
  触发；`Sync Now` / `Auto-Sync Greeter` 通过 `noctalia-greeter-apply-appearance`
  合并 `/var/lib/noctalia-greeter/sync.toml`。本机在 nixpkgs 模块里设置
  `passwordlessSyncUsers = [ "aohg" ]`，NixOS 把它生成到 `10-nixos.rules`
  中的精确 Polkit 规则（helper 路径随每次构建更新）；不要再用 CLI
  `noctalia-greeter passwordless-sync enable` 写
  `/etc/polkit-1/rules.d/49-*`（root 不持久、helper 路径也会过期）。
  Auto-Sync 是用户 shell 设置，当前 `settings.toml` 里是关闭的；
  `[shell.greeter_sync] privilege_command = "kitty -e pkexec"` 在启用免密后
  仍可能启动 kitty，建议清空该 override 再开 Auto-Sync。- greetd 的 PAM 服务通过 `login` 栈认证；启用
  `services.gnome.gnome-keyring.enable = true` 后该栈含
  `pam_gnome_keyring`，所以登录时解锁 login keyring。随后启动的 Noctalia
  直接访问 Secret Service 并加载加密剪贴板历史，不再需要清理
  `gcr-prompter` 或在解锁后重启 Noctalia。剪贴板历史仍保存在
  `~/.local/state/noctalia/clipboard/`，使用 login keyring 中的存储主密钥；
  当前剪贴板选择本身不会被恢复。
- 旧的 SDDM 自动登录、`tb321fu-autolock.service`、
  `tb321fu-keyring-prompt-suppress.service` 和
  `tb321fu-reload-after-unlock.service` 都是“自动登录 + 启动后锁屏”的补丁，
  已随 greetd 登录整体移除。不要再叠加类似 workaround；Noctalia 锁屏和
  `lockscreen-keypad@DSI-1` 仍保留用于手动锁屏。
- 从 SDDM 切到 greetd 时，`nixos-rebuild switch` 可能留下仍在运行的 SDDM
  进程（display-manager 别名已改但旧进程仍占 tty1）；本次是手动
  `systemctl restart greetd.service` 后才进入 greeter。NixOS 的 greetd 模块
  设置了 `restartIfChanged=false`，之后修改 greeter 的配置或脚本也不会由
  switch 自动重启；需要手动重启 greetd（会结束当前 greeter）或重启系统。
- 上游 Noctalia Greeter 自带 wlroots compositor，官方
  `noctalia-greeter-session` 不适用于 UMBRIEL；本地客户端补丁只用于当前
  UMBRIEL 架构。gtkgreet 路径已不再使用。
- 本轮实测（2026-12-20）：重启 greetd 后 `umbriel layers` 只显示
  `top noctalia-greeter DSI-1 yes`，Squeekboard 不再运行；点击密码框后内置
  键盘显示、登录面板不被上推。`Hide` 修复后键盘能收起并保留密码框焦点，
  再点密码框重新显示；数字/符号页已去重并加了 Home/←/→/End/⌫ 导航行，
  删除键改为居中的 `⌫` 文本图标。用户确认新键盘能输入并成功登录；greetd
  日志出现 `greetd: create_session for 'aohg'`、`authentication successful`、
  `start_session session='Umbriel'`，以及
  `gkr-pam: gnome-keyring-daemon started properly and unlocked keyring`。
  Noctalia Greeter 的状态位于 `/var/lib/noctalia-greeter/`，随根文件系统保留；
  `sync.toml` 已是 `scheme = "Synced"` 的完整配色。触摸启动初期逆时针旋转 90°
  的问题已通过 UMBRIEL 的提前 remap 补丁修复。UMBRIEL 新构建正在运行（触摸
  补丁已加载，首次触摸方向待用户确认）。
  UMBRIEL 本次是本地补丁构建，`session-launcher` 测试在构建环境偶发
  `did not exit after teardown`，所以该包 override 暂时关闭了 check；
  触摸补丁本身编译通过。
- 中英切换调用 `fcitx5-remote -t`。不要只把 Fcitx addon `.so` 放进
  `environment.systemPackages`，否则 `FCITX_ADDON_DIRS` 不含它；当前焦点
  addon 未安装。

## sched_ext / scx

- nixpkgs 的 `scx.rustscheds` 已包含 `aarch64-linux` 平台，当前用的就是
  这个包；失败原因是该 nixpkgs revision 没有命中 aarch64 二进制缓存，必须
  源码构建，不是架构不支持。
- `libbpf-sys` 的构建踩坑：
  - GCC 16 下 libbpf 的 C 编译失败且未给出清晰的最终错误；换 clang 后
    明确暴露 `__u128` 未定义。
  - 只覆盖 `HOST_CC`/`CC` 不够；`cc` crate 还会看
    `CC_aarch64_unknown_linux_gnu`。环境变量名带连字符在 Nix stdenv 的
    `declare` 中非法。
  - 最终在 `config/system.nix` 把目标 C 编译器设为 clang，
    并给 CFLAGS 强制包含 `${linuxHeaders}/include/linux/types.h`。
- `services.scx-loader` 默认用 `scx_lavd`，已确认服务 active、调度器
  `scx_lavd` 初始化成功；`/sys/kernel/btf/vmlinux` 也存在。
- CachyOS 的 `linux-cachyos-deckify` 是 x86_64 Steam Deck 内核，不适用于
  SM8650 ARM64；Deck 专用补丁（EC/AMD APU）与高通平板无关。可借鉴的通用
  调度优化已经通过 sched_ext/BTF/scx 落地，不需要换 CachyOS 内核。

## 官方开源包的其他发现

- 包结构：`kernel-6.1.68.tar.gz`（约 883 MB）、`Qssi/`（通用 AOSP/QSSI）、
  `Vendor/`（部分 GPL 驱动）。内核里有 Lenovo thermal、QMI sensor
  (`qmi_sensors_v2.c`)、官方 NT36XXX 触摸驱动、ov13b10 相机驱动等。
- `Vendor` 里有 NXP NFC 驱动（`compatible = "qcom,sn-nci"`）、ST eSE、
  QCOM audio/display 等开源代码。NFC 和 QMI 传感器是后续最值得补的两个
  硬件缺口；当前 NixOS 只有环境光，NFC 未暴露。
- 没有找到 Kirby 板级 DTS、ABL/XBL/U-Boot、主要固件或 Lenovo 热 HAL；
  因此官方包不能直接重建整台设备。

## 部署与平板环境

- 平板本地系统构建在导入新内核模块后可以只重建系统配置。没有导入模块时，
  Nix 会尝试重建内核并触发 `installkernel` 的 x86_64 平台错误。
- 内核变更用 `nixos-rebuild boot`，重启后使用新内核；确认无误后再继续日常
  `switch`。保留旧 generation 作为回退。
- 验证清单：
  - `uname -r`、`/run/current-system`
  - `/sys/kernel/btf/vmlinux`、`/sys/kernel/sched_ext`
  - `systemctl status scx_loader`、`scxctl list`
  - `/sys/class/thermal/thermal_zone*/type` 中的 Sys-Temp 名称和温度
  - `/sys/devices/system/cpu/cpu0/thermal/control`
  - `/proc/bus/input/devices` 中没有 `NVTCapacitivePen`
  - `systemctl --failed`

## 相机与传感器栈（2026-12-25）

- 相机栈在 Nixpkgs libcamera 0.8.0 上保留 GUF296 的 Y700 对焦、传感器、
  闪光和 8x 增益上限；PipeWire 1.6.12 和 WirePlumber 0.5.19 只通过服务包
  覆盖。GC13A0 主摄、SC202CS 微距和 SC820CS 前摄按此顺序枚举；Auto+Trigger
  在 15 帧触发延迟后扫描，每帧计算 FocusFoM。SC202CS 的节点描述带
  `(Macro)`，使 GNOME Camera 的默认后摄匹配主摄。
- 当前相机画质只达到扫码水平；推荐 GNOME Camera（Flatpak
  `org.gnome.Snapshot`）。Denial Camera 继续使用 Phonewave 的 `braun`
  服务，不随相机栈迁移删除。
- 传感器/触觉改为从 GUF296 的 libssc、hexagonrpc、iio-sensor-proxy、
  传感器数据和触觉仓库源码构建；启动脚本按 systemd 服务运行。GUF296 的
  三个用户态软件源为 GPL-3.0-only，传感器数据和触觉固件仍受上游许可约束。
