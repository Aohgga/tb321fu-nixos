# 限制与已知缺口

- 预编译缓存只有内核；其他自建包和 initrd 构建输入仍需网络或本地构建。
- 热管理只有内核 Sys-Temp/Thermal Control 和主线温区映射；没有原厂热策略 HAL。`front_temp`/`back_temp`/`user_temp` 可读，但不参与自动降频。
- 触控只保留手指输入；没有启用 `novatek,pen-support` 和手写笔 MP 测试参数。
- Droidloom、Denial 和 Denial 应用的包在构建时从上游下载，首次构建需要网络。
- 修改 initrd 仍可能需要构建机和完整构建输入。
- 刷机会擦除 userdata；首次刷入前务必解锁 bootloader 并备份。
- 系统 `libcamera`/PipeWire 相机栈已启用；画质目前只达到扫码水平，推荐使用 GNOME Camera（Flatpak `org.gnome.Snapshot`）。
- Denial Camera 仍通过 Phonewave 的 `braun` 服务提供；没有 TB321FU 的镜头校准，颜色未调校。
- UMBRIEL/Noctalia 的 DSI 显示名使用本地回退描述；没有 EDID 时上游会显示 `(null) (null) (DSI-1)`。
- Denial Settings 的 Hotspot 行是上游占位项；NetworkManager 热点本身可用，见[使用](usage.md#droidloomumbriel-与热点)。

## 私有材料

`secrets/`、`private/` 和真实凭据不要提交；Wi-Fi 密码、密钥和其他个人网络信息也不要放进仓库。详见[私有材料](../maintainer/private.md)。

## 上游与许可

设备支持、内核、启动链、应用和固件的来源见[资源来源与校验值](../reference/resources.md)。许可证全文和逐项声明见根目录的 [LICENSE.md](../../LICENSE.md)（中文）/ [LICENSE.en.md](../../LICENSE.en.md)（English）、[THIRD_PARTY_NOTICES.md](../../THIRD_PARTY_NOTICES.md)/[THIRD_PARTY_NOTICES.en.md](../../THIRD_PARTY_NOTICES.en.md) 和 [PROPRIETARY.md](../../PROPRIETARY.md)/[PROPRIETARY.en.md](../../PROPRIETARY.en.md)；第三方许可证在 [LICENSES/](../../LICENSES/)。
