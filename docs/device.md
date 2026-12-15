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
