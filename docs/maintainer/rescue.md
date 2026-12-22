# 启动项误删后的救援

## 根因

世代不小心误删：原有的 systemd-boot 启动项被删除。新启动项启动后黑屏，旧启动项已不存在，无法回退。rootfs 和 `/nix` 子卷未损坏。

恢复过程中自制的错误救援镜像无法生成有效的启动项，会回到救援 initrd，造成反复重启；这不是新启动项本身造成的。

## 救援镜像

- 路径：[images/tb321fu-rescue.img.7z](../../images/tb321fu-rescue.img.7z)
- 压缩后约 85 MiB；解压后 2 GiB
- SHA-256：`dc60a2799842699143ce57155edabc281f665b93305970da6feb816702071870`
- 镜像包含救援 initrd、systemd-boot、内核和 DTB，不含 rootfs 和普通系统菜单
- 只刷 `super`，不要刷 `userdata`；启动后使用设备上现有的 rootfs

## 使用

```bash
7z x images/tb321fu-rescue.img.7z
fastboot flash super tb321fu-rescue.img
```

启动后，救援 initrd 会挂载现有 rootfs，识别最新的 systemd 世代，把该世代的 `kernel`、`initrd` 和 `/init` 写入 `super`，生成 `latest-systemd.conf` 并设为默认；只有写入成功才自动重启。

成功后查看日志：

```bash
cat /boot/tb-rescue.log
```

看到 `entry written` 和 `latest systemd=` 即表示启动项已生成。没有生成时，救援会停留在 initrd 并写入日志，不会再循环重启。

## 关键点

- 通过 `system-*-link` 的 `systemd` 符号链接或 `init-interface-version` 判断 systemd 世代；`/init` 是普通文件，不是符号链接。
- `kernel`、`initrd` 是绝对符号链接；在救援 initrd 中复制时必须解析目标并加上 `/rootfs` 前缀。
- `/nix` 是单独子卷，必须单独挂载。
- U-Boot 的 USB ACM 只在 U-Boot 阶段可用；Linux 阶段没有 USB 串口。
- 只识别 systemd 世代；救援依赖现有 rootfs 和 Nix 世代，rootfs 损坏时需另行恢复 rootfs。
