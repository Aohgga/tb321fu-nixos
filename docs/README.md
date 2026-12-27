# 文档

仓库文档按读者和维护边界分为用户、维护、参考三组。根目录的 [`README.md`](../README.md)、[`AGENTS.md`](../AGENTS.md) 和 [`skills/tb321fu-nixos/SKILL.md`](../skills/tb321fu-nixos/SKILL.md) 是工具链入口；其余正文放在本目录。

## 用户文档

- [安装](user/install.md)：准备、构建镜像、刷入、首次启动和更新系统。
- [使用](user/usage.md)：Droidloom、UMBRIEL、屏幕键盘、热点和日常行为。
- [屏幕键盘](user/keypad.md)：独立键盘的触发、CSS、预留、模糊和锁屏回退。
- [定制](user/customize.md)：修改配置值、应用、用户名、功能和模块。
- [限制](user/limitations.md)：已知缺口、私有配置和安全边界。
- [AI 安装](user/ai-install.md)：让 AI 协助安装的提示词和工作流程。

## 维护文档

- [架构](maintainer/architecture.md)：两层 flake、目录结构、启动链、配置分层和镜像/内核关系。
- [构建与检查](maintainer/build.md)：求值、构建、镜像、rebuild、aarch64 工具和检查脚本。
- [内核与预编译缓存](maintainer/kernel.md)：内核构建、签名缓存、模块导入和验证。
- [包与资源](maintainer/packages.md)：包来源、版本更新、固件和第三方资产规则。
- [私有材料](maintainer/private.md)：密钥、私有文件和构建安全边界。
- [经验记录](maintainer/experience.md)：内核、热管理、触控、scx、显示和登录环境的 bring-up 记录。
- [启动项误删救援](maintainer/rescue.md)：救援镜像、启动项误删后的恢复流程和排查陷阱。
- [7.4 内核补丁](maintainer/kernel-patches-7.4.md)、[7.3.9 旧补丁](maintainer/kernel-patches-7.3.9.md) 与 [7.2.6 旧补丁参考](maintainer/kernel-patches-7.2.6.md)。

## 参考

- [flake 与模块导出](reference/flake.md)：根设备 flake、config 主机 flake、输出和在 aohg-nixos 中的引用方式。
- [模块清单](reference/modules.md)：设备模块、功能模块、选项、声明和新增方式。
- [配置](reference/configuration.md)：config flake、配置入口、三个值文件及功能边界。
- [home 点文件](reference/home.md)：Stow 风格目录约定。
- [资源来源与校验值](reference/resources.md)：固件、内核、应用包和第三方资产的来源及哈希。

## 约定

- `user/` 放普通用户需要执行和理解的步骤，不写签名密钥、缓存重建或维护细节。
- `maintainer/` 放实现、构建、内核、包、私有材料和历史经验。
- `reference/` 放可供查询的结构、清单、配置和资产数据。
- 用户可见行为变化同步 `user/`；维护方式变化同步 `maintainer/` 和 `AGENTS.md`；结构或模块变化同步 `reference/`。
- 修改文档后检查相对链接和命令；文档移动时同步更新全仓库引用。
- 许可证和第三方声明按法律惯例保留在根目录及 `LICENSES/`；它们不是本目录的普通说明文档。
