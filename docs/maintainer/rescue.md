# 启动项误删后的救援与启动链恢复

## 结论

这次事故的直接原因是在切换启动链时**误删了原有的 systemd-boot 启动项**。新的 dinit 启动项无法完成启动，而旧启动项已经被删除，设备没有可回退的启动路径，表现为黑屏和反复重启。rootfs 和 `/nix` 子卷本身没有损坏。

修复方式是用一个独立的救援 initrd 启动，挂载现有 rootfs，找到最新的 systemd 世代（本次是 `system-169-link`），把该世代的 `kernel`、`initrd` 和 `init` 路径重新写入 `super`，生成 `latest-systemd.conf`，然后重启进入系统。

## 事故现象

- 旧 systemd-boot 启动项已不在启动菜单中。
- 新的 dinit 项启动后黑屏，随后反复重启。
- 旧备份 `super` 中还有更早的 systemd 世代（54–61），但它们使用的旧内核/initrd 与当前 rootfs 不匹配，无法启动。
- 手工创建的带 `latest` 字样的启动项如果沿用旧内核/initrd，同样不能作为恢复入口。
- 当前 `/nix/var/nix/profiles/system` 指向 dinit 世代（本次为 `system-170-link`）；最近的 systemd 世代是 `system-169-link`。

## 根因

直接原因是**误删启动项**：切换启动链时清掉了 systemd-boot 的旧条目。新启动链启动失败后，设备没有可回退的 systemd-boot 入口。

后续排查中又遇到几个会妨碍恢复的问题：

1. NixOS 世代顶层的 `/init` 是普通文件（由 systemd 二进制复制而来），**不是符号链接**；用 `readlink /init` 判断 systemd 世代会得到空值。
2. 世代顶层中的 `kernel`、`initrd` 是绝对路径符号链接；在救援 initrd 里直接用 `[ -e /rootfs$target/kernel ]` 或 `cp -L` 会按当前 initrd 的根目录解析链接，错误地判断为缺失。
3. `/nix` 是独立 Btrfs 子卷；只挂载 userdata 根不会看到完整的 `/nix/store` 和 `/nix/var/nix/profiles`。
4. U-Boot 的 USB ACM 串口只在 U-Boot 阶段存在；进入 Linux 后这个平板不会提供可用 UDC，不能把“Linux USB 串口”作为恢复通道。
5. 救援 initrd 必须先创建 `/proc`、`/sys`、`/dev` 再挂载；否则后续配置会失败。

## 最终恢复路径

救援 initrd 执行的流程：

1. 挂载 `super`（`/dev/sda10`）到 `/mnt`，用于读写启动项和日志。
2. 挂载 `userdata`（`/dev/sda16`）的 Btrfs 根到 `/rootfs`。
3. 挂载 `subvol=nix` 到 `/rootfs/nix`。
4. 遍历 `/rootfs/nix/var/nix/profiles/system-*-link`。
5. 通过世代顶层的 `systemd` 符号链接（或 `init-interface-version` 文件）识别 systemd 世代，忽略 dinit 世代。
6. 取最新的 systemd 世代，复制其 `kernel`、`initrd` 到 `super` 的 `/latest-kernel`、`/latest-initrd`；复制时把绝对符号链接目标映射到 `/rootfs` 下。
7. 写入 `/loader/entries/latest-systemd.conf`，设置 `init=<世代顶层>/init`；把 `loader.conf` 默认项指向它。
8. 只有确认生成启动项后才自动重启；没有找到 systemd 世代时停留在 initrd 并写入日志，避免无限重启。

本次恢复的实际结果：

- `rootfs mount rc=0`
- `nix mount rc=0`
- 当前 profile：`system-170-link`（dinit）
- 最新 systemd：`system-169-link`
- 目标：`/nix/store/sx6llsv77c5dahqyvi7idg7izrpv7z8y-nixos-system-tb321fu-26.11.20261215.1a16474`

## 救援镜像

仓库中的救援镜像：

- [images/tb321fu-rescue.img.7z](../../images/tb321fu-rescue.img.7z)
- 压缩后约 85 MiB；解压后的超级分区镜像为 2 GiB
- SHA-256：`dc60a2799842699143ce57155edabc281f665b93305970da6feb816702071870`

镜像内容：

- FAT32、4K 逻辑扇区、卷标 `Y700BOOT`
- `EFI/BOOT/BOOTAA64.EFI` 和 `EFI/systemd/systemd-bootaa64.efi`
- 当前 7.3.9 内核与 `sm8650-lenovo-tb321fu` DTB
- `rescue-shell.cpio.gz` 救援 initrd
- 只保留一个默认入口 `serial-rescue-efi-gz.conf`；没有普通系统菜单项
- 不包含 rootfs；它使用设备上现有的 `userdata`

## 使用与恢复步骤

1. 解压：

   ```bash
   7z x images/tb321fu-rescue.img.7z
   ```

2. 只刷写 `super`，不要写 `userdata`：

   ```bash
   fastboot flash super tb321fu-rescue.img
   ```

   如果设备只能走 EDL，则按现有 EDL 流程只写 `super` 分区。

3. 启动平板。启动后救援 initrd 会：

   - 读取现有 rootfs 和 nix 子卷；
   - 选择最新的 systemd 世代；
   - 写入 `latest-systemd.conf` 并设为默认；
   - 自动重启到新入口。

4. 重启后检查：

   ```bash
   ping -c 2 192.168.2.18
   ssh aohg@192.168.2.18
   ```

5. 成功进入系统后查看救援日志：

   ```bash
   cat /boot/tb-rescue.log
   ```

   如果无法进入系统，可在 U-Boot 阶段读取同一日志；Linux 阶段没有 USB 串口。

## 注意

- 刷写 `super` 会替换当前启动菜单；不会清空 `userdata`。仍建议在刷写前备份当前 `super`。
- 救援不会改写 `/nix/var/nix/profiles/system`。本次恢复后 profile 仍指向 `system-170-link`（dinit）；需要的 systemd 启动项由 `latest-systemd.conf` 提供。是否把 profile 切回 systemd 应另行处理。
- 该镜像依赖设备上仍存在的 rootfs 和 NixOS 世代；rootfs 或 `/nix` 丢失时需要恢复 rootfs，而不是这个救援镜像。
- 镜像只识别 systemd 世代；若 `system-*-link` 中没有 systemd 世代，救援会停留在 initrd 并记录日志，不会自动重启。
- 硬编码的 DTB 路径与镜像中的 7.3.9 内核对应；以后更换内核或 DTB 时需要重新制作救援镜像。
