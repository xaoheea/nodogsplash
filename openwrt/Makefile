#
# OpenWrt nodogsplash package (APK format, kernel 6.12+)
# Source: https://github.com/xaoheea/nodogsplash
# Target: qualcommax/ipq60xx (JD Cloud AX1800 Pro / Arthur)
#
include $(TOPDIR)/rules.mk

PKG_NAME:=nodogsplash
PKG_VERSION:=5.0.2
PKG_RELEASE:=1

PKG_SOURCE_PROTO:=git
PKG_SOURCE_URL:=https://github.com/xaoheea/nodogsplash.git
PKG_SOURCE_DATE:=2025-08-27
PKG_SOURCE_VERSION:=7cf8d13b0d6f64b0d0e662cc858486fafd7a474e
PKG_MIRROR_HASH:=skip

PKG_MAINTAINER:=xaohe <https://github.com/xaoheea>
PKG_LICENSE:=GPL-2.0-or-later
PKG_LICENSE_FILES:=COPYING
PKG_BUILD_PARALLEL:=1

include $(INCLUDE_DIR)/package.mk

define Package/nodogsplash
  SUBMENU:=Captive Portals
  SECTION:=net
  CATEGORY:=Network
  DEPENDS:=+libpthread +libmicrohttpd-no-ssl +libjson-c \
           +iptables-nft \
           +iptables-mod-nat-extra \
           +iptables-mod-ipopt \
           +iptables-mod-conntrack-extra
  TITLE:=Open public network gateway daemon (Captive Portal)
  URL:=https://github.com/xaoheea/nodogsplash
endef

define Package/nodogsplash/description
  Nodogsplash is a Captive Portal that offers a simple way to
  provide restricted access to the Internet by showing a splash
  page to the user before Internet access is granted.
  .
  This package is built for OpenWrt with kernel 6.12+ (APK format).
  Source: https://github.com/xaoheea/nodogsplash
endef

# Cross-compile using the project's plain Makefile (no autotools needed)
define Build/Compile
	$(MAKE) -C $(PKG_BUILD_DIR) \
		CC="$(TARGET_CC)" \
		CFLAGS="$(TARGET_CFLAGS) -Isrc -DWITH_STATE_FILE" \
		LDFLAGS="$(TARGET_LDFLAGS) -pthread" \
		ENABLE_STATE_FILE=yes \
		STRIP=no
endef

define Package/nodogsplash/install
	$(INSTALL_DIR) $(1)/usr/lib/nodogsplash
	$(INSTALL_BIN) ./files/usr/lib/nodogsplash/restart.sh $(1)/usr/lib/nodogsplash/

	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/nodogsplash $(1)/usr/bin/
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/ndsctl $(1)/usr/bin/

	$(INSTALL_DIR) $(1)/etc/nodogsplash/htdocs/
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/resources/splash.html $(1)/etc/nodogsplash/htdocs/
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/resources/splash.css $(1)/etc/nodogsplash/htdocs/
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/resources/status.html $(1)/etc/nodogsplash/htdocs/

	$(INSTALL_DIR) $(1)/etc/nodogsplash/htdocs/images
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/resources/splash.jpg $(1)/etc/nodogsplash/htdocs/images/

	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) ./files/etc/config/nodogsplash $(1)/etc/config/

	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./files/etc/init.d/nodogsplash $(1)/etc/init.d/

	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) ./files/etc/uci-defaults/40_nodogsplash $(1)/etc/uci-defaults/
endef

define Package/nodogsplash/postrm
#!/bin/sh
uci -q delete firewall.nodogsplash
uci commit firewall
endef

define Package/nodogsplash/conffiles
/etc/config/nodogsplash
endef

$(eval $(call BuildPackage,nodogsplash))
