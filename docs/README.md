# 文档导航

当前版本为 SF-Xray-Hop 1.1.3 正式版。归档文档保留其历史版本语境。首次使用先看系统安装和双机指南，日常维护看命令和运维，开发参考看设计、协议与验收。测试结果只以实际记录为准。

| 阅读目的 | 文档 |
|---|---|
| 2026-11-01 协议优化、三台生产状态与 TCP/UDP 验证 | [优化与验收](archive/protocol-optimization-20261101.md) |
| 当前正式版、安装入口和验证边界 | [1.1.3 发行说明](releases/1.1.3.md) |
| 正式发行、脚本 stable/pre 双向切换与旧身份连接 | [1.1.0 节点C实测](live-verification-1.1.0.md) |
| 0.2.5 Debian 13生命周期与暂停范围 | [候选验收](archive/release-candidate-0.2.5.md) |
| 0.2.5 Debian 13双机生命周期、长链接与重连实测 | [Debian 13实机验收](archive/vps-lifecycle-0.2.5-2026-10-01.md) |
| 0.2.4历史公开包、固定方向完整生命周期及重连限制 | [0.2.4实机验收](archive/vps-lifecycle-0.2.4-2026-10-01.md) |
| 公开包生命周期、0.2.3干净安装缺陷 | [真实生命周期记录](archive/vps-lifecycle-0.2.3-2026-10-01.md) |
| 冻结0.2.3、最终包／GUI／持续运行验收 | [发布候选清单](archive/release-candidate-0.2.3.md) |
| v0.2.2生产审查处理、当前发布门槛 | [审查修正](archive/audit-0.2.2.md) |
| 仓库重建、当前发行与历史证据 | [重建说明](archive/repository-2026-10-01.md) |
| 首次安装、环境要求 | [系统与安装](platforms.md) |
| 两台服务器操作、更换出口 | [双机连接指南](two-node-guide.md) |
| 数字菜单与命令 | [命令参考](cli.md) |
| 更新、恢复、诊断和测速 | [运维指南](operations.md) |
| 开发约束、状态和事务 | [设计说明](design.md) |
| Xray 协议与分享格式 | [协议依据](protocol.md) |
| 平台矩阵和实际测试记录 | [验收](testing.md) |
| 节点A中转 → 节点B落地的后续验收 | [固定方向实机记录](archive/vps-forward-2026-09-30.md) |
| v0.2.x R2 实际部署与故障测试 | [R2 实机记录](archive/vps-r2-2026-09-30.md) |
| v0.1.1 历史混合系统双跳 | [早期实机记录](archive/vps-2026-09-30.md) |
| v0.1.3 审查、修复与验证边界 | [审查处理](archive/audit-0.1.3.md) |

维护规则：命令和菜单变更同步更新指南；协议事实记录版本和来源；示例使用 example.com、文档保留地址与无效占位凭据。禁止提交真实凭据。根 README 仅作入口，不重复详细规范。

真实节点地址、名称、分享链接、客户端配置、现场日志和运维审计材料统一保存在仓库外的私有目录，不放入源码、文档、测试缓存或发行包。`tests/privacy.py` 检查工作文件、暂存区及本地全部 Git 对象（包括历史和本地快照），错误信息不打印敏感值；`.gitignore` 仅作为防止误添加的补充。

源码检出后可运行 `git config core.hooksPath .githooks` 启用本地提交、推送前检查；CI 同样执行隐私检查。

- [R2 产品交互实施与边界](r2-implementation.md)
- [用户提供的完整 R2 需求快照](requirements-r2.md)

- [Argon 建议复核与实施](archive/argon-review-20261101.md)

- [0.2.10 节点C实机验收](live-verification-0.2.10.md)
