#!/bin/bash
#=============================================================
# Description: PonWrt DIY script part 2 (After Update feeds)
# Target: ZNXT ZN504XG-D (Airoha AN7581)
#=============================================================

# 0. 移除上游 packages feed 中强依赖 C++23 的 gn/libcronet/naiveproxy 依赖，彻底根除编译报错
rm -rf feeds/packages/devel/gn feeds/packages/libs/libcronet feeds/packages/net/naiveproxy
sed -i 's/+sing-box//g' package/luci-app-momo/momo/Makefile 2>/dev/null || true

# 1. 默认管理 IP 与基础系统信息保持上游 192.168.1.1（保留配置 sysupgrade 时会自动继承您的 192.168.1.3）
# 如需全新刷机也默认固定 192.168.1.3，可取消下方注释：
# sed -i 's/192.168.1.1/192.168.1.3/g' package/base-files/files/bin/config_generate

# 2. 移除 Argon 主题内置的必应每日在线壁纸请求（实现纯本地零延迟秒开登录页）
sed -i 's/OnlineWallpaper/None/g' feeds/luci/themes/luci-theme-argon/ucode/template/themes/argon/header_login.ut 2>/dev/null || true

# 3. 扩容 uhttpd 并发请求队列阈值（解决 LuCI 多并发 RPC 轮询偶发卡死）
sed -i 's/option max_requests 3/option max_requests 20/g' package/network/services/uhttpd/files/uhttpd.config 2>/dev/null || true

# 4. 配置 ttyd 网页终端默认免密自动登录 root
sed -i 's|/bin/login|/bin/login -f root|g' feeds/packages/utils/ttyd/files/ttyd.config 2>/dev/null || true

# 5. 内置编译注入最新 Sing-Box Pre-Release (Beta/Alpha) 内核二进制
echo ">>> 正在拉取 SagerNet/sing-box 最新 Pre-Release 源码并执行 ARM64 纯净精简编译..."
GO_VER="1.25.5"
wget -qO- "https://go.dev/dl/go${GO_VER}.linux-amd64.tar.gz" | tar -C /tmp -xzf -
export PATH="/tmp/go/bin:$PATH"

# 动态获取 SagerNet/sing-box 仓库最新发布版本 Tag (含 Pre-release / Beta / Alpha)
SB_TAG=$(curl -s "https://api.github.com/repos/SagerNet/sing-box/releases" | grep -m 1 '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/')
[ -z "$SB_TAG" ] && SB_TAG="v1.15.0-alpha.13"
echo ">>> 锁定最新 Sing-box 版本: $SB_TAG"

git clone --depth=1 --branch "$SB_TAG" https://github.com/SagerNet/sing-box.git /tmp/sing-box-src
pushd /tmp/sing-box-src
# 注入 constant.Version 确保 sing-box version 输出真实版本号，并启用 QUIC / WireGuard / uTLS / Clash API / Tailscale
CGO_ENABLED=0 GOOS=linux GOARCH=arm64 go build -v -trimpath \
  -tags "with_quic,with_wireguard,with_utls,with_clash_api,with_tailscale" \
  -ldflags "-X 'github.com/sagernet/sing-box/constant.Version=${SB_TAG#v}' -s -w -buildid=" \
  -o /tmp/sing-box-latest ./cmd/sing-box
popd

mkdir -p files/usr/bin
cp -f /tmp/sing-box-latest files/usr/bin/sing-box
chmod +x files/usr/bin/sing-box
rm -rf /tmp/go /tmp/sing-box-src /tmp/sing-box-latest
echo ">>> Sing-box ($SB_TAG) ARM64 编译与注入完成！"

# 6. 彻底废除 feeds 中独立 sing-box 服务的开机自启（交由 momo 纯核心模式全权接管，杜绝双进程抢占）
if [ -f feeds/packages/net/sing-box/files/sing-box.init ]; then
    sed -i 's/START=99/ENABLED=0\n#START=99/g' feeds/packages/net/sing-box/files/sing-box.init
    sed -i '/procd_open_instance/i \	[ "$ENABLED" = "1" ] || return 0' feeds/packages/net/sing-box/files/sing-box.init
fi

# 7. 彻底解除 Momo 启动脚本对 Go 堆内存的 60MB 死锁硬编码（防止高并发时触发 GC 假死断流）
# ZN504XG-D 拥有 512MB 物理内存（可用约 428MiB），将堆内存上限设为宽裕的 128MiB
if [ -f package/luci-app-momo/momo/files/momo.init ]; then
    sed -i '/GOMEMLIMIT=60MiB/d' package/luci-app-momo/momo/files/momo.init
    sed -i '/GOGC=30/d' package/luci-app-momo/momo/files/momo.init
fi
if [ -f package/luci-app-momo/momo/files/momo.config ]; then
    sed -i "s/option env_go_mem_limit '60MiB'/option env_go_mem_limit '128MiB'/g" package/luci-app-momo/momo/files/momo.config
    sed -i "/option env_go_gc '30'/d" package/luci-app-momo/momo/files/momo.config
fi

# 8. 为 IPv6 客户端注入 30 秒 RA 路由通告防抖（避免上游光猫高频发送 RA 导致 netifd 频繁重刷路由）
if [ -f package/network/ipv6/odhcp6c/files/dhcpv6.sh ]; then
    sed -i '/proto_init_update "\$iface" 1/a \	proto_export "RA_HOLD=30"' package/network/ipv6/odhcp6c/files/dhcpv6.sh
fi
