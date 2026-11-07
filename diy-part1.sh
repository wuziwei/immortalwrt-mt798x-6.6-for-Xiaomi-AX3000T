#!/bin/bash
#=============================================================
# Description: PonWrt DIY script part 1 (Before Update feeds)
# Target: ZNXT ZN504XG-D (Airoha AN7581)
#=============================================================

# 拉取 OpenWrt-momo 官方最新源码 (支持 Sing-box 1.12+ / 1.15 Beta 原生 TProxy 透明代理管理)
rm -rf package/luci-app-momo
git clone --depth=1 -b main https://github.com/nikkinikki-org/OpenWrt-momo.git package/luci-app-momo

# 拉取 Vantage 控制台风格主题与实时网络监控看板（小米 AX3000T 现用同款）
rm -rf package/luci-theme-vantage
git clone --depth=1 https://github.com/anothaDev/luci-theme-vantage.git package/luci-theme-vantage

