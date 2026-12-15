# TR3000 OpenWrt

面向 Cudy TR3000 v1 256MB 的 OpenWrt 构建与维护项目。设备标识为 `cudy,tr3000-256mb-v1`。官方 OpenWrt 已直接支持该设备，因此本仓库以同步上游和维护最小构建配置为主，不复制或分叉设备支持代码。

## 目标

- 跟随官方 OpenWrt 正式版本，固定每次构建所使用的上游版本。
- 在不改写设备树、分区、启动链和镜像定义的前提下构建 TR3000 256MB 固件。
- 按需集成 iStore 应用商城、Maofan LuCI 主题和简体中文。
- 记录 feeds、配置、软件包来源、构建结果和硬件验收证据。

## 当前基线

- 官方 OpenWrt 正式版：`v25.12.6`，commit `64900e756efa667774214f9c6b17c113222e01f7`。
- 目标：MediaTek Filogic，设备配置名 `cudy_tr3000-256mb-v1`。
- 上游设备标识：`cudy,tr3000-256mb-v1`。
- 上游镜像大小限制：235520 KiB。
- 上游设备包包括 USB 3.0、MT7915E、MT7981 固件和无线工作固件。

这些信息来自 OpenWrt v25.12.6 的设备树和 Filogic 镜像定义。每次同步时都要重新核对上游事实，不把本仓库中的数字当作长期不变的常量。

## 明确的定制项

1. iStore 应用商城及其上游声明的运行依赖。
2. `luci-theme-maofan`，设为首次启动默认 LuCI 主题。
3. LuCI 默认简体中文，并保留英文语言选项。

Maofan 仪表盘、数据采集服务、STUN 工具和 iStore 商城中的第三方应用不属于当前预装范围。除非验证发现运行必需，不修改 OpenWrt 设备树、内核、驱动、启动链、分区或升级格式。

## 构建原则

OpenWrt 上游源码在构建时获取，不作为本仓库的嵌套源码副本提交。构建输入应固定 OpenWrt 版本和外部 feed / 软件包版本，并保存最终配置、来源清单、日志和产物校验和。预计构建目标为 `bin/targets/mediatek/filogic/` 下的 TR3000 256MB sysupgrade 镜像。实际文件名和元数据以所固定的上游版本为准。

刷机前须确认当前设备身份与该目标一致，并备份设备唯一数据。Phase、原子任务、依赖关系和并行建议见 [Phase 任务拆分](docs/phases/README.md)。设备事实和上游参考见 [设备说明](docs/device.md)。发布步骤见 [同步与发布](docs/release-process.md)。

GitHub Actions 每周日 03:17 UTC 检查 OpenWrt 官方最新稳定正式版并打包。每次成功构建会发布一个带日期、run ID 和完整来源清单的 GitHub prerelease。也可通过 Actions 手动指定官方正式版 tag。镜像发布以 sysupgrade.bin 为主，同时附上配置、构建信息、来源版本和 SHA256。实机兼容性仍需通过 sysupgrade -T 验证后再刷写。

构建与默认界面配置位于 config/、files/、scripts/、versions.env 和 .github/workflows/。公开仓库不保存路由器密码或部署私钥。

## 本机 Kiri 测试

先在 Kiri Ubuntu 24.04 容器中安装 OpenWrt 构建依赖，再以普通用户构建。源码和构建树需位于 Kiri 容器自己的 Linux 文件系统，不能从 macOS bind mount 直接编译，因为 OpenWrt 要求大小写敏感文件系统。缓存目录和输出目录可挂载到工作区。

```sh
kiri run -d --name tr3000-builder \
  -v "$PWD:/workspace" ubuntu:24.04 sleep infinity
kiri exec tr3000-builder useradd -m -s /bin/bash builder
kiri exec -u builder -e HOME=/home/builder tr3000-builder \
  bash -lc 'git clone https://github.com/0ct/tr3000-openwrt.git ~/tr3000-config'
```

在 Ubuntu 容器中安装构建依赖后执行：

    apt-get update
    apt-get install -y build-essential clang cmake flex bison gawk gettext git \
      libncurses-dev libssl-dev python3 python3-setuptools python3-pyelftools \
      rsync swig time unzip zlib1g-dev file wget curl ccache xsltproc \
      libelf-dev ecj fastjar libfuse-dev zstd libzstd-dev jq

警告和错误摘录保存在构建产物的 build-diagnostics.txt，完整日志保存在 build.log。上游其他设备的 Device Tree 编译告警和未选中包的依赖扫描告警会保留供审阅，构建成功与否由完整编译退出状态、目标镜像检查和 SHA256 校验决定。

```sh
kiri exec -u builder -e HOME=/home/builder \
  -e OPENWRT_RELEASE=v25.12.6 \
  -e OPENWRT_DL_DIR=/workspace/.work/openwrt-dl \
  -e CCACHE_DIR=/workspace/.work/ccache \
  tr3000-builder \
  bash -lc 'cd ~/tr3000-config && bash scripts/build.sh ~/tr3000-work /workspace/out'
```

本机验收通过后，再从 GitHub Actions 手动运行 Scheduled OpenWrt build。Actions 使用 Node.js 24 版本的 v7 artifacts/actions，缓存 OpenWrt 下载和 ccache，并完成远端复核及 prerelease 发布。

## 参考来源

- [OpenWrt TR3000 256MB 设备树](https://github.com/openwrt/openwrt/blob/v25.12.6/target/linux/mediatek/dts/mt7981b-cudy-tr3000-256mb-v1.dts)
- [OpenWrt Filogic 镜像定义](https://github.com/openwrt/openwrt/blob/v25.12.6/target/linux/mediatek/image/filogic.mk)
- [iStore 应用商城及包定义](https://github.com/istoreos/istore)
- [Maofan LuCI 主题](https://github.com/huladabang/luci-theme-maofan)
- [OpenWrt 官方构建文档](https://openwrt.org/docs/guide-developer/toolchain/buildsystem_essentials)
