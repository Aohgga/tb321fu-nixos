# 启动项误删后的救援

## 根因

世代不小心误删：原有的 systemd-boot 启动项被删除。新启动项启动后黑屏，旧启动项已不存在，无法回退。rootfs 和 `/nix` 子卷未损坏。

## 救援镜像

- 路径：[images/tb321fu-rescue.img.7z](../../images/tb321fu-rescue.img.7z)
- 压缩后约 85 MiB；解压后 2 GiB
- SHA-256：`dc60a2799842699143ce57155edabc281f665b93305970da6feb816702071870`
- 只刷 `super`，不要刷 `userdata`；使用设备上现有的 rootfs

## 使用

```bash
7z x images/tb321fu-rescue.img.7z
fastboot flash super tb321fu-rescue.img
```

启动后自动从现有 rootfs 生成最新的 systemd 启动项并重启。日志在 `/boot/tb-rescue.log`。

此镜像依赖现有 rootfs 和 Nix 世代；rootfs 损坏时需另行恢复 rootfs。
