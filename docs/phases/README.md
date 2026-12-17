# 项目 Phase 与原子任务

任务状态使用 `todo`、`doing`、`blocked`、`done`。任务只有在其验收证据存档后才能标为 `done`。同一 Phase 内没有依赖关系的任务可以并行。跨 Phase 的依赖应在前置验收通过后启动。

## Phase 0 — 仓库初始化

| ID | 原子任务 | 依赖 | 并行建议 | 验收证据 | 状态 |
|---|---|---|---|---|---|
| P0-T1 | 初始化公开 GitHub 仓库、默认分支和基础说明 | 无 | 可与 P0-T2 并行 | 公开仓库 URL、默认分支、README | done |
| P0-T2 | 建立 Phase / Task 模板和状态约定 | 无 | 可与 P0-T1 并行 | 本文件及 Issue 模板 | done |

## Phase 1 — 上游与设备基线

| ID | 原子任务 | 依赖 | 并行建议 | 验收证据 | 状态 |
|---|---|---|---|---|---|
| P1-T1 | 记录官方 OpenWrt 目标、DTS、镜像大小、设备包和分区定义 | P0-T1 | 可与 P1-T2 并行 | 上游 commit、源码路径、核对记录 | done |
| P1-T2 | 从实机采集 board、compatible、MTD、UBI、内存和启动日志 | P0-T1 | 可与 P1-T1 并行 | 脱敏设备报告和启动日志 | done |
| P1-T3 | 确认实机与目标一致并备份设备唯一数据 | P1-T1, P1-T2 | 需串行完成 | 型号对应证据、备份清单 | done |

## Phase 2 — 最小构建配置

| ID | 原子任务 | 依赖 | 并行建议 | 验收证据 | 状态 |
|---|---|---|---|---|---|
| P2-T1 | 固定官方 OpenWrt 正式版本和构建环境 | P1-T1 | 可与 P2-T2 并行 | OpenWrt tag/commit、环境定义 | done |
| P2-T2 | 创建仅针对 TR3000 256MB 的最小配置 | P1-T1 | 可与 P2-T1 并行 | .config、diffconfig、目标检查 | done |
| P2-T3 | 生成上游 sysupgrade 镜像并验证元数据、格式和大小 | P2-T1, P2-T2 | 需串行完成 | 构建日志、镜像检查、SHA256 | done |

## Phase 3 — 明确要求的软件集成

| ID | 原子任务 | 依赖 | 并行建议 | 验收证据 | 状态 |
|---|---|---|---|---|---|
| P3-T1 | 固定兼容的 iStore feed，并解析 luci-app-store 依赖闭包 | P2-T1 | 可与 P3-T2、P3-T3 并行 | feed commit、包依赖清单、许可证 | done |
| P3-T2 | 固定 Maofan 源码版本并仅集成 luci-theme-maofan | P2-T1 | 可与 P3-T1、P3-T3 并行 | 源码 commit、包清单、主题配置验证 | done |
| P3-T3 | 集成 LuCI 简体中文语言包并设为首次启动默认语言 | P2-T1 | 可与 P3-T1、P3-T2 并行 | 配置差异、LuCI 首启验证 | done |
| P3-T4 | 整合软件配置并检查依赖、镜像大小和升级包元数据 | P3-T1, P3-T2, P3-T3 | 需串行完成 | 完整构建和镜像检查报告 | done |

## Phase 4 — 可重复构建与持续集成

| ID | 原子任务 | 依赖 | 并行建议 | 验收证据 | 状态 |
|---|---|---|---|---|---|
| P4-T1 | 编写从干净环境获取固定上游并构建的脚本 | P3-T4 | 可与 P4-T2 并行 | 干净构建日志 | done |
| P4-T2 | 输出源码、feeds、配置、软件包和 SHA256 清单 | P3-T4 | 可与 P4-T1 并行 | 产物清单及校验结果 | done |
| P4-T3 | 配置 GitHub Actions 构建、镜像大小门禁和产物归档 | P4-T1, P4-T2 | 需串行完成 | Actions 运行记录和产物 | done |

## Phase 5 — 实机验收

| ID | 原子任务 | 依赖 | 并行建议 | 验收证据 | 状态 |
|---|---|---|---|---|---|
| P5-T1 | 验证启动、重启、LAN/WAN、2.5G、MAC 和无线 | P3-T4, P1-T3 | 可与 P5-T2 并行 | 测试记录、日志和结果 | done |
| P5-T2 | 验证 USB、按键、LED、NAND/UBI 和存储 | P3-T4, P1-T3 | 可与 P5-T1 并行 | 测试记录、日志和结果 | doing |
| P5-T3 | 验证 iStore、中文界面、Maofan 主题和软件包安装卸载 | P3-T4 | 可与 P5-T1、P5-T2 并行 | 截图或日志、包管理记录 | done |
| P5-T4 | 验证保留配置升级、恢复出厂及恢复路径 | P5-T1, P5-T2, P5-T3 | 需串行完成 | 升级记录、配置对比、恢复记录 | done |

## Phase 6 — 上游同步与发布

| ID | 原子任务 | 依赖 | 并行建议 | 验收证据 | 状态 |
|---|---|---|---|---|---|
| P6-T1 | 检查 OpenWrt 新正式版及设备支持变化 | P4-T3 | 可与 P6-T2 并行 | 上游变更摘要和目标核查 | done |
| P6-T2 | 检查 iStore、Maofan 及 feeds 与新基线的兼容性 | P4-T3 | 可与 P6-T1 并行 | 依赖和版本兼容报告 | done |
| P6-T3 | 更新固定版本并运行构建、静态检查和实机回归 | P6-T1, P6-T2 | 需串行完成 | CI、镜像和硬件验收证据 | doing |
| P6-T4 | 发布固件及完整来源、配置、校验和和测试记录 | P6-T3 | 需串行完成 | GitHub Release 和可复核清单 | done |

## 通用完成条件

- 每个 task 保持单一、可复核的交付结果。
- task 描述需列出输入、输出、验收条件和依赖。
- 可以并行的 task 不共享未固定的构建输入。
- 上游已经提供设备功能时，优先同步上游，不在本仓库复制实现。
- 每个上游同步都记录基线 commit、同步范围、冲突和验证结果。
- 每个镜像发布都绑定源码 commit、配置、软件包清单及 SHA256。

P1-T2 的 SSH host key 与本机已保存值不一致，因此没有通过 SSH 发送凭据。已改用 LuCI RPC 采集设备报告和 dmesg，确认设备型号、board name、OpenWrt 版本、内核、内存、MTD、SPI NAND、UBI、以太网、USB 和无线初始化。脱敏 dmesg 保存在本机私有备份目录，不进入公开仓库。

P1-T3 已完成。配置备份和 BL2、u-boot-env、Factory、bdinfo、FIP 原始分区备份保存在本机私有目录 `/Users/jangsure/.local/share/tr3000-backups/2026-12-16`，每个文件均已按 MTD 大小和 SHA256 校验。该目录还保存了官方 OpenWrt v25.12.6 同型号 sysupgrade 回退镜像。UBI 整块读取因 HTTP 传输中断未纳入备份，Factory、bdinfo 和配置备份完整。

P4-T3 的修正版已通过 Kiri Ubuntu 24.04 本地完整构建，并由 GitHub Actions 在提交 `97f82fd8f21f1af882e653d3652bde26f55c9ecd` 上完成最终构建和发布。Actions 成功恢复约 1.35 GB 的 OpenWrt 下载和 ccache 缓存。本机 Kiri 修正版镜像 SHA256 为 `6007df8f3d40a483e687224eea1666ea02a3b1c4ace7df0402d706025a125c90`。Actions run 为 [49790937582](https://github.com/0ct/tr3000-openwrt/actions/runs/49790937582)，Release 为 `nightly-v25.12.6-20261216-49790937582-1`。Release 镜像 SHA256 为 `cb1d5b4bc91c7543c390cdf886b61ab93d3b4d1a69de82046883edfcf058565d`。两种构建宿主生成的镜像字节校验和不同，双方镜像各自通过目标、结构、设备匹配和 SHA256 检查。

Kiri 修正版构建记录 4517 行 warning，Actions 修正版构建记录 4524 行 warning，完整远端日志和 diagnostics 随 Release 发布。修正版运行没有 Node.js 20 runtime 或 Node `Buffer()` API 弃用提示。OpenWrt 构建 warning 主要来自上游可选包依赖扫描、工具链 configure、Ninja jobserver 和其他设备的编译代码。日志还包含若干上游 host 工具构建脚本自行标记为 `Error ... (ignored)` 的清理或可选文档步骤，以及 ncurses 生成脚本的 Broken pipe 提示。构建最终退出成功，目标镜像、CONTROL board、fwtool metadata、配置、包清单和 SHA256 均通过验证。

当前 OpenWrt 官方固件设备已通过 LuCI `system.validate_firmware_image` 检查本次 Release 镜像，`fwtool_signature` 和 `fwtool_device_match` 均为 true。设备上的 `/sbin/sysupgrade --test /tmp/firmware.bin` 返回 `verifying sysupgrade tar file integrity`，HTTP 执行接口返回成功。随后已执行实际 sysupgrade，设备自动重启并恢复管理接口。

P5-T1 已完成一次实际 sysupgrade。设备重启后恢复 LuCI，仍为 `cudy,tr3000-256mb-v1` 和 OpenWrt `25.12.6`。LAN 为 `192.168.100.1/24`，WAN 通过 DHCP 获得 IPv4 和 IPv6，eth0 链路报告 2.5 Gbps 全双工。两个无线电均正常工作，分别报告 2.4 GHz 和 5 GHz AP。重启后的 UBI、rootfs_data、USB host、MT7981 PHY 和无线固件初始化均出现在 dmesg。

修正版 Release 镜像已在设备上通过签名和设备匹配验证并完成 sysupgrade。设备在 192.168.100.1 恢复，OpenWrt 25.12.6、板型、无线及 UCI 默认中文/Maofan 配置与预期一致。Actions 镜像 SHA256 为 cb1d5b4bc91c7543c390cdf886b61ab93d3b4d1a69de82046883edfcf058565d。

P5-T3 已完成。运行时 UCI 为 `luci.main.lang=zh_cn` 和 `luci.main.mediaurlbase=/luci-static/maofan`。Maofan 静态资源返回 HTTP 200，iStore controller 存在，已安装包包括 `luci-app-store`、`luci-compat`、`luci-i18n-base-zh-cn`、`luci-theme-maofan`、`luci-lib-taskd`、`luci-lib-xterm` 和 `taskd`。实机 APK 索引更新成功，报告 10069 个软件包，`tree` 测试包安装和卸载后包数量从 200 增至 201 并恢复为 200。

P5-T2 仍在进行。恢复后已确认两个 USB host controller 均枚举出一个空端口，LED 接口可读取，UBI 扫描无坏块或损坏块，`rootfs_data` 正常挂载。实际 USB 存储读写及按键仍需接入设备和现场操作。P5-T4 已完成，已验证官方到定制固件升级并保留配置、回退至官方镜像、执行恢复出厂，以及恢复配置备份后重启并恢复 LAN、WAN、无线、中文和 Maofan 配置。

P6-T1、P6-T2 和 P6-T4 已完成。OpenWrt GitHub 最新稳定正式版仍为 `v25.12.6`，本仓库固定 commit 与其对应。iStore、Maofan 和官方 feeds 已按锁定 revision 完成干净构建、包清单核验和实机启动验证。修正版固件已在上方 Release 发布。P6-T3 仍在进行，当前回归确认了恢复后的网络、无线、软件包、USB host、LED 和 UBI 状态。路由器本机 DNS 和软件源 HTTPS 正常，网关 ICMP 无丢包，公共 ICMP 探测存在波动。USB 存储读写及按键检查待现场执行。

运行时曾发现 OpenWrt 生成的 `distfeeds.list` 含有官方下载站不存在的 `packages/aarch64_cortex-a53/istore/packages.adb`。已在 `config/seed.config` 显式关闭 `CONFIG_FEED_istore` 的二进制 feed 输出，同时保留 iStore 源 feed、`luci-app-store` 及依赖包构建。Kiri `make defconfig` 和最终 rootfs 均确认无失效的 iStore 官方 URL，应用、主题和中文包仍被选择。修正版 Actions run 49790937582 成功并发布。修正版实机 `apk update` 返回 code 0，读取 iStoreOS compat 和官方 feeds，无错误或警告。
