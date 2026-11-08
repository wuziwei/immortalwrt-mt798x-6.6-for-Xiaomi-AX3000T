# PonWrt 6.18 for ZNXT ZN504XG-D (Airoha AN7581)

基于上游 [`pbs05/ponwrt`](https://github.com/pbs05/ponwrt)（ImmortalWrt Master / Linux `6.18`）与 [`wuziwei/immortalwrt-mt798x-6.6-for-Xiaomi-AX3000T`](https://github.com/wuziwei/immortalwrt-mt798x-6.6-for-Xiaomi-AX3000T) 工程化架构定制的 **兆能 ZN504XG-D (`znxt_zn504xg-d`)** 专属云编译仓库。

> **最新编译固件发布 Release**：[**ZN504 固件下载 (2026.11.08-1612)**](https://github.com/wuziwei/immortalwrt-mt798x-6.6-for-Xiaomi-AX3000T/releases/tag/2026.11.08-1612)
> - **常规升级固件 (Web / SSH)**：[`ponwrt-airoha-an7581-znxt_zn504xg-d-squashfs-sysupgrade.itb`](https://github.com/wuziwei/immortalwrt-mt798x-6.6-for-Xiaomi-AX3000T/releases/download/2026.11.08-1612/ponwrt-airoha-an7581-znxt_zn504xg-d-squashfs-sysupgrade.itb)
> - **U-Boot 救砖/底层刷机包**：[`ponwrt-airoha-an7581-znxt_zn504xg-d-initramfs-recovery.itb`](https://github.com/wuziwei/immortalwrt-mt798x-6.6-for-Xiaomi-AX3000T/releases/download/2026.11.08-1612/ponwrt-airoha-an7581-znxt_zn504xg-d-initramfs-recovery.itb)

## ✨ 核心特性

1. **Airoha AN7581 原生 PON 光猫全栈驱动**
   - 内置 `kmod-airoha-xpon`、`kmod-airoha-en7572` (BOSA)、`kmod-phy-airoha-en8811h` (2.5G PHY)、`airoha-en7581-npu-firmware` (NPU 硬件加速)。
   - 内置 `airoha-pond`、`airoha-ponctl`、`luci-app-pon`（支持 GPON / XG-PON / XGS-PON O5 光猫注册、SN/LOID/Password/MAC 伪装及 BOSA 校准卷管理）。
2. **Momo + Sing-Box Beta 最新版（编译期 Go 1.25 源码注入）**
   - 每次云编译自动拉取 [`SagerNet/sing-box`](https://github.com/SagerNet/sing-box) 最新 Pre-Release 版本（如 `v1.15.0-alpha.13`+），使用 `Go 1.25` 静态精简编译并注入真实版本号。
   - 禁用独立 `/etc/init.d/sing-box` 服务，交由 `momo`（`core_only='1'`）独占调度。
   - 解除 `momo` 默认 `60MiB` 硬编码限制，针对 ZN504XG-D 的 512MB RAM 放宽至 `128MiB`，并预设 `224.0.0.0/4`、`239.0.0.0/8` 组播流量直连绕行。
3. **动态域名解析 DDNS-Go**
   - 内置 `ddns-go` + `luci-app-ddns-go` + `luci-i18n-ddns-go-zh-cn`。
4. **电信 4K IPTV 双栈引擎**
   - **PON 层**：内置 `luci-app-iptv`，支持在光猫拨号/桥接时直接绑定电信 IPTV 业务 VLAN / 组播 VLAN。
   - **应用层**：内置 `msd_lite`（默认监听 `4022` 端口，配置 8MB 环形大缓存 + 4 线程）与 `udpxy`（备用），搭配 8MB UDP 内核缓冲调优（`99-custom-net-optimization.conf`）。
   - **智能播放列表**：内置广东深圳电信全分类 `/www/iptv.m3u`，并通过 `95-iptv-m3u-ip` 热插拔脚本自动随 ZN504 当前 LAN IP 动态替换播放列表中的 IP 地址。
5. **系统与审美调优**
   - **Vantage 控制台主题与网络监控看板**（小米 AX3000T 同款，开箱默认启用；同时内置经典 Argon 离线主题作为备选）。
   - ZRAM `zstd` 压缩（256MB 交换区 + 每日凌晨 04:30 自动碎片整理）。
   - `ttyd` 自动免密登录、`nlbwmon` 带宽监控、`ramfree` 内存释放。
6. **Airoha AN7581 硬件密码协处理器硬件加速 (Inside Secure SafeXcel EIP-93)**
   - 彻底解决 Airoha AN7581 物理 CPU 缺失 ARMv8 CPU AES 扩展指令集导致的软算性能瓶颈与发热。
   - 驱动级激活片上基地址 `0x1fb70000` 的 **Inside Secure SafeXcel EIP-93 独立硬件密码协处理器 (`kmod-crypto-hw-eip93`)**。
   - 内置 `kmod-cryptodev` 向用户空间暴露 `/dev/crypto` 硬件设备。
   - 深度集成 OpenSSL 硬件加速引擎插件 (`libopenssl-devcrypto`) 与 `/etc/ssl/modules.cnf.d/devcrypto.cnf`，将 AES (ECB/CBC/CTR)、DES/3DES 及 SHA/HMAC 等加解密计算全量卸载至硬件协处理器执行，实现高吞吐、低延迟、超低 CPU 负载。
7. **CPU 动态按需调频与能耗温控 (`cpufreq`)**
   - 内置 `kmod-cpufreq-dt` 与 `luci-app-cpufreq`，默认启用 `schedutil` 动态按需调频策略。
   - 待机与轻载时自动将 4 核 Cortex-A53 降频至 600MHz，高吞吐时阶梯跃升至 1.0GHz / 1.2GHz，彻底解决光猫 75°C+ 持续高温积热。
8. **硬件流卸载 (PPE Flow Offloading) 与局域网维护增强**
   - 开启 Firewall4 硬件流卸载（`flow_offloading='1'` 与 `flow_offloading_hw='1'`），打通 Airoha AN7581 专属 PPE 硬件直通加速。
   - 开箱内置 `xupnpd`（DLNA IPTV 直播推流）、`luci-app-arpbind`（IP/MAC 静态防漂移绑定）、`luci-app-autoreboot`（计划定时健康自愈重启）。
   - 环境变量注入 `alias iperf3='iperf3 -A 3'`，强制独占 4 核中的 Core 3 测速，彻底避开网卡与系统软中断。

