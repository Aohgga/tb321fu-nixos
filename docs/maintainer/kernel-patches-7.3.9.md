# Linux 7.3.9 patch set for TB321FU (previous)

This is the previous 7.3.9 set. The active kernel is now Linux 7.4; see
[kernel-patches-7.4.md](kernel-patches-7.4.md).

The active kernel is upstream Linux **7.3.9** (`cdn.kernel.org`) plus the
fourteen grouped patches in `patches-7.3.9/` (order in `series-7.3.9`).  The
patches are a TB321FU-only rebase of the `armada-tb321fu` 7.2.6 series
(`enij90/armada-tb321fu`, commit
`af373b1b0545ecb6796c0cba734429e7a71102f4`), merged with the 7.3.9 tree.

The old 7.2.6 series (`pkgs/kernel/patches/`, `series`, `series.clean` and
[kernel-patches-7.2.6.md](kernel-patches-7.2.6.md)) is kept for reference and
is not used by the build.

## Groups

| Patch | Contents |
| --- | --- |
| `0001-drm-display.patch` | MSM display, DSI, DPU, panel and DRM helper changes, including the TB321FU BOE/CSOT NT36523 panel, touch panel support and display stability fixes; external-DP controller core is the 7.3.9 upstream driver |
| `0002-audio.patch` | AW882xx speaker amplifiers, WCD939x/SoundWire/HPH PCM, AudioReach TDM and secondary-TDM support, q6apm/q6prm fixes |
| `0003-input-haptics-light-backlight.patch` | Novatek NT36523 touchscreen, AW86937 haptics, KTZ8866 backlight, TB321FU ambient light sensor |
| `0004-media-camera.patch` | WL2868C regulator, GC13A0/Y700 SmartSens/OV13B10 sensors and CAMSS fixes |
| `0005-usb-typec.patch` | PS5169 redriver, UCSI/GLINK, DWC3 and alt-mode fixes |
| `0005a-usb-typec-host-priority.patch` | When both USB-C ports carry USB data, prefer the port where the tablet is the USB host so a controller stays connected; do not treat a PD-negotiating UFP without ALT_MODE as a DisplayPort sink; C1 remains the fallback |
| `0006-wireless-bluetooth.patch` | ath12k WCN7850 fixes and Wi-Fi/Bluetooth MAC from the SoC serial |
| `0007-power-regulator-thermal-rtc.patch` | battmgr charging/current properties, RPMh regulator and tsens fixes |
| `0008-platform-clk-bus.patch` | SM8650 GCC/PCIe, UFS, power-domain, soundwire and interconnect fixes |
| `0009-arm64-core-compat.patch` | arm64 unaligned-atomics and compat-input support used by x86/FEX user space |
| `0010-dts.patch` | SM8650/SM8550/SM8450 DTSI prerequisites |
| `0011-bindings-docs.patch` | GCC DT binding updates needed by the DTS patches |
| `0012-bluetooth-hci-qca-crash-loop.patch` | Backport of the WCN7850 hci_qca crash/recovery-loop fix: flush pending TX before closing the serdev port and cancel the queued error_reset work during retry |
| `0013-lenovo-thermal.patch` | Lenovo Sys-Temp and Thermal Control drivers, adapted to the 7.3.9 thermal API; adds `ARCH_KIRBY` and the thermal Kconfig/Makefile entries |

The two TB321FU DTS files (`dts/sm8650-lenovo-tb321fu.dts` and its CSOT
overlay) are installed by `pkgs/kernel/default.nix`, not carried as patches.
The RTC-offset and thermal-listener DT overlays are NixOS
`hardware.deviceTree.overlays`, compiled separately from the kernel.

## Deliberately not carried from the armada 7.2.6 series

- Board, panel, touchscreen, gamepad, haptic, audio-codec and camera support
  for other handhelds (SM8250, SM8750, SM7750, AYN/AYANEO/KONKR/Retroid/etc.).
  Most of those patches were unrelated to TB321FU and were removed before the
  rebase.
- Armada's experimental external-DP HDR, DSC, YCbCr and DP-to-HDMI converter
  handling.  The DP controller/display core comes from upstream 7.3.9; only
  shared DRM/HDMI-audio helper pieces that survived the merge are present.
  The DPU's armada DP DSC/YCbCr call sites are kept compiling through
  `msm_drv.h` stubs that report those features unavailable.
- Armada's 7.3 backports that are already in 7.3.9, and upstream UFS fixes
  that 7.3.9 already contains.

The kernel configuration is generated on 7.3.9 with:
`make ARCH=arm64 defconfig` followed by
`scripts/kconfig/merge_config.sh .config .../config.overrides` and
`make olddefconfig`.

The port's config overrides enable `CONFIG_SCHED_CLASS_EXT`,
`CONFIG_DEBUG_INFO`/`CONFIG_DEBUG_INFO_BTF`, `CONFIG_ARCH_KIRBY`,
`CONFIG_LENOVO_SYS_TEMP` and `CONFIG_LENOVO_THERMAL_CONTROL`, and disable the
unrelated large `DRM_NOUVEAU`, `MLX4` and `MLX5` drivers. BTF was previously
disabled because full DWARF is memory-heavy on the 16 GiB host; it is now
required for sched_ext. Build with `tools/nix-aarch64.sh` on the host, not on
the tablet. The `scx.rustscheds` libbpf build needs the clang/headers
workaround documented in [experience.md](experience.md).
