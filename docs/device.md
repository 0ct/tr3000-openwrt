# 设备与上游事实

## 已确认的构建目标

本项目目标为 Cudy TR3000 v1 256MB，设备树 compatible 为 `cudy,tr3000-256mb-v1`，不是标准 64MB `cudy,tr3000-v1`，也不是 `cudy,tr3000-v1-ubootmod`。

OpenWrt `v25.12.6`（commit `64900e756efa667774214f9c6b17c113222e01f7`）上游定义如下：

- Target 为 `mediatek/filogic`。
- 设备配置名为 `cudy_tr3000-256mb-v1`。
- 使用 DTS `mt7981b-cudy-tr3000-256mb-v1`。
- 设备兼容标识为 `R103`。
- UBI 区域起始地址为 `0x5c0000`，长度为 `0xe600000`。
- 镜像大小上限为 `235520 KiB`。
- 上游设备包包含 `kmod-usb3`、`kmod-mt7915e`、`kmod-mt7981-firmware`、`mt7981-wo-firmware`。

来源：[上游 DTS](https://github.com/openwrt/openwrt/blob/v25.12.6/target/linux/mediatek/dts/mt7981b-cudy-tr3000-256mb-v1.dts)，[上游 Filogic 镜像定义](https://github.com/openwrt/openwrt/blob/v25.12.6/target/linux/mediatek/image/filogic.mk)。

## 首次构建前采集的设备证据

在当前设备通过 SSH 和串口核对并归档以下信息。日志应删除密码、密钥和其他凭据。

    ubus call system board
    cat /proc/device-tree/compatible
    cat /proc/mtd
    cat /proc/meminfo
    dmesg | grep -Ei 'ubi|nand|spi|mt7981|ethernet'
    fw_printenv 2>/dev/null

设备管理地址、root 凭据和 SSH host key 只用于本地设备验证，不写入这个公开仓库或通用固件。实机连接前须核验 SSH host key，避免把凭据发送给未验证的主机。

## 保护项

- 不擦写或重建 Factory、bdinfo、BL2、FIP、U-Boot 环境分区。
- 保留 MAC 地址、无线校准数据和其他设备唯一数据。
- 不将普通 sysupgrade 镜像与 U-Boot 布局转换镜像混用。
- 任何升级先通过设备兼容性检查，并保存可恢复方案。

## 2026-12-16 实机只读核验

通过 LuCI RPC 获取设备状态，未通过 SSH host key 不一致的连接发送凭据。设备报告如下。

- Model：`Cudy TR3000 256MB v1`。
- Board name：`cudy,tr3000-256mb-v1`。
- 系统：OpenWrt `25.12.6`，revision `r33311-981c978eff`，target `mediatek/filogic`，kernel `6.12.112`。
- 系统报告总内存 `508645376` bytes。
- `/proc/mtd` 显示 BL2、u-boot-env、Factory、bdinfo、FIP 和 ubi 分区，其中 ubi 大小为 `0e600000`。

GitHub Actions 首版 Release 镜像通过设备的 LuCI `system.validate_firmware_image` 校验，`fwtool_signature` 和 `fwtool_device_match` 均为 true。设备执行 `/sbin/sysupgrade --test /tmp/firmware.bin` 输出 `verifying sysupgrade tar file integrity`，接口返回 HTTP 成功。测试文件随后从 `/tmp` 删除。

Release 镜像 SHA256：`86b4f63196185dfc80f983aa38f62148e83d8a614598e9425a6886cb1b4e4323`。完整 Release 和构建清单见 [GitHub Release](https://github.com/0ct/tr3000-openwrt/releases/tag/nightly-v25.12.6-20261215-49645861943-1)。

随后已通过 LuCI `cgi-exec` 执行实际 `/sbin/sysupgrade /tmp/firmware.bin`，设备连接在升级过程中关闭并自动恢复。重启后设备仍报告目标 board、OpenWrt `25.12.6`、LAN `192.168.100.1/24`，WAN DHCP 和 IPv6 均正常，eth0 报告 2.5 Gbps 全双工，两个无线电均处于工作状态。UCI 默认语言为 `zh_cn`，默认主题路径为 `/luci-static/maofan`。

升级前的配置备份、BL2、u-boot-env、Factory、bdinfo 和 FIP 分区原始副本保存在本机私有目录，并已完成大小和 SHA256 校验。官方 OpenWrt v25.12.6 同型号 sysupgrade 镜像也已保存作为回退材料。

回退镜像 SHA256：`1c022e987da0c7662d639cc9ae3d728d94cdba2a63a46a054313eecc44fae33c`。该镜像在设备上同样通过 `fwtool_signature` 和 `fwtool_device_match` 检查，完成 sysupgrade 后设备启动回官方 OpenWrt v25.12.6，先前 LAN、无线及 LuCI UCI 配置仍保留。随后再次升级至本项目 Release 定制镜像，最终设备运行定制镜像。

修正 iStore 官方 feed 列表后的 Release 为 [nightly-v25.12.6-20261216-49790937582-1](https://github.com/0ct/tr3000-openwrt/releases/tag/nightly-v25.12.6-20261216-49790937582-1)，SHA256 为 `cb1d5b4bc91c7543c390cdf886b61ab93d3b4d1a69de82046883edfcf058565d`。该镜像再次在设备上通过固件校验并完成升级，之后实机 `apk update` 成功更新 iStore compat 与官方软件源，安装和卸载测试也通过。

## 2026-12-17 恢复出厂与恢复后检查

已在设备上执行 `/sbin/firstboot -r -y` 恢复出厂，随后通过 `/sbin/sysupgrade --restore-backup /tmp/backup.tar.gz` 恢复实机配置备份并重启。配置备份来自实机运行配置，保存在上文所述私有备份目录。恢复后重新通过 LuCI RPC 核验，设备仍为 `cudy,tr3000-256mb-v1`、OpenWrt `25.12.6`，LAN 为 `192.168.100.1/24`，WAN DHCP 地址位于光猫的 `192.168.1.0/24` 网段，并正常获取 IPv6 前缀。`eth0` 链路为 2500 Mbps 全双工。

恢复后 LuCI UCI 为 `lang=zh_cn`、`mediaurlbase=/luci-static/maofan`。`radio0` 和 `radio1` 均处于 AP 模式，分别运行 2.4 GHz HE20 和 5 GHz HE80。AP 凭据和设备 MAC 地址不记录在公开文档中。APK 数据库中有 200 个已安装包，`luci-app-store`、`luci-compat`、`luci-i18n-base-zh-cn`、`luci-theme-maofan`、`luci-lib-taskd`、`luci-lib-xterm` 和 `taskd` 均已安装。

恢复后再次执行 APK 索引更新，返回 code 0，成功读取 iStoreOS compat 仓库及 OpenWrt 目标和各软件源索引，共报告 10069 个可用软件包。Maofan 的 `cascade.css` 和 `mobile.css` 静态资源分别返回 HTTP 200。

`/proc/mtd` 显示原有 BL2、u-boot-env、Factory、bdinfo、FIP 和 ubi 分区布局。`/proc/mounts` 显示 squashfs 根文件系统只读挂载，并从 `/dev/ubi0_2` 挂载 UBIFS `rootfs_data` overlay。启动日志显示 UBI 扫描到 1840 个 good PEB、0 个 bad PEB、0 个 corrupted PEB，并正常挂载 `rootfs_data`。两个 USB host controller 均已枚举，各有一个端口，当前没有连接设备。两个无线 LED trigger、红色电源灯和白色状态灯可通过系统 LED 接口读取。

恢复后检查期间，启动日志记录到一次 RTL8221B 2.5G PHY SerDes setup timeout 和 retry。当前 `eth0` 已协商至 2500 Mbps 全双工，状态接口未显示该错误持续重现。

## 2026-12-17 路由可用性复核

从路由器本机执行网络检查，LAN、WAN、WAN IPv6 接口均为 up，默认 IPv4 网关为 `192.168.1.1`，`eth0` carrier 为 up 且协商到 2500 Mbps 全双工。对光猫网关的两轮 ICMP 测试均为 0% 丢包。DNS 可解析 `openwrt.org` 和 iStore 主机。路由器对公共 ICMP 地址的采样有波动，曾对 `1.1.1.1` 收到 5/5、11/12 和 4/8 个响应，对 `9.9.9.9` 收到 7/8 个响应。该结果只反映 ICMP 探测，不足以证明实际应用流量丢包；此前恢复后 APK 索引更新通过 HTTPS 成功读取 iStoreOS compat 和 OpenWrt 软件源。

当前 2.4 GHz AP 有 6 个关联客户端，5 GHz AP 在该次检查时没有关联客户端。两组无线 AP 均处于 Master 模式且启用加密。管理电脑的公网路由经过本机 VPN 接口，因此没有将其公网访问结果计作经过 TR3000 的转发验收。
