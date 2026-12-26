# Linux 7.4 patch set for TB321FU

The active kernel is upstream Linux **7.4** (`cdn.kernel.org`) plus the
fourteen grouped patches in `patches-7.4/` (order in `series-7.4`). They are
the TB321FU-only rebase of the `armada-tb321fu` 7.2.6 series, previously
rebased to 7.3.9 and now to 7.4.

The old 7.3.9 and 7.2.6 series are kept for reference. The 7.4 set drops
`0011-bindings-docs.patch` because 7.4 already contains the qcom GCC
power-domain binding changes. `0014-linux-7.4-fixes.patch` contains the
compile/DTB adaptations: the V4L2 `client_info` signatures for
`gc13a0`/`y700-smartsens` and removal of duplicate DTS properties.

## Groups

| Patch | Contents |
| --- | --- |
| `0001-drm-display.patch` | MSM display, DSI, DPU, panel and DRM helper changes, including the TB321FU BOE/CSOT NT36523 panel and display stability fixes; the controller core is the 7.4 upstream driver |
| `0002-audio.patch` | AW882xx speakers, WCD939x/SoundWire/HPH PCM, AudioReach TDM and q6apm/q6prm fixes |
| `0003-input-haptics-light-backlight.patch` | Novatek NT36523 touchscreen, AW86937 haptics, KTZ8866 backlight and TB321FU ambient light sensor |
| `0004-media-camera.patch` | WL2868C regulator, GC13A0/Y700/OV13B10 sensors and CAMSS fixes |
| `0005-usb-typec.patch` | PS5169 redriver, UCSI/GLINK, DWC3 and alt-mode fixes |
| `0005a-usb-typec-host-priority.patch` | User-authored USB-C host-priority patch; keeps a gamepad working while the other port charges or connects to a PC |
| `0006-wireless-bluetooth.patch` | ath12k WCN7850 fixes and Wi-Fi/Bluetooth MAC from the SoC serial |
| `0007-power-regulator-thermal-rtc.patch` | battmgr charging/current properties, RPMh regulator and tsens fixes |
| `0008-platform-clk-bus.patch` | SM8650 GCC/PCIe, UFS, power-domain, soundwire and interconnect fixes |
| `0009-arm64-core-compat.patch` | arm64 unaligned-atomics and compat-input support |
| `0010-dts.patch` | SM8650/SM8550/SM8450 DTSI prerequisites |
| `0012-bluetooth-hci-qca-crash-loop.patch` | WCN7850 hci_qca crash/recovery-loop backport |
| `0013-lenovo-thermal.patch` | Lenovo Sys-Temp and Thermal Control drivers, adapted to the 7.4 thermal API |
| `0014-linux-7.4-fixes.patch` | Linux 7.4 compatibility fixes: V4L2 client-info signatures and duplicate DTS property cleanup |

The kernel configuration was generated on 7.3.9 and is carried forward to
7.4; the old 7.3.9/7.2.6 descriptions remain in
[kernel-patches-7.3.9.md](kernel-patches-7.3.9.md) and
[kernel-patches-7.2.6.md](kernel-patches-7.2.6.md).

Linux 7.4 removed the C binder driver; the configuration enables the Rust
binder driver through `CONFIG_RUST=y` and `CONFIG_ANDROID_BINDER_IPC_RUST=y`.
Droidloom's Android cell requires the resulting binderfs/binder devices.
