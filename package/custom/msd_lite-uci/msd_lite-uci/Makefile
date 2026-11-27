#
# The msd_lite package from feeds only ships the upstream XML configuration
# (/etc/msd_lite/msd_lite.conf) and no procd service.  luci-app-msd_lite, on
# the other hand, is written against a UCI configuration named "msd_lite" and
# hides its menu entry unless /etc/config/msd_lite exists.
#
# This package supplies the missing half: a UCI schema, a procd init script
# that renders the UCI values into the XML file msd_lite actually reads, and
# the default instance so the LuCI page appears after a fresh flash.
#

include $(TOPDIR)/rules.mk

PKG_NAME:=msd_lite-uci
PKG_VERSION:=1.0
PKG_RELEASE:=1
PKG_LICENSE:=GPL-2.0

include $(INCLUDE_DIR)/package.mk

define Package/msd_lite-uci
  SECTION:=net
  CATEGORY:=Network
  SUBMENU:=IPTV
  TITLE:=UCI configuration and procd service for msd_lite
  DEPENDS:=+msd_lite
  PKGARCH:=all
endef

define Package/msd_lite-uci/description
 UCI configuration, procd init script and default instance for msd_lite.
 Renders /etc/config/msd_lite into the XML file the daemon reads, which is
 what luci-app-msd_lite expects.
endef

define Package/msd_lite-uci/conffiles
/etc/config/msd_lite
endef

# This package has no source tree: it only ships the UCI defaults and the
# procd init script.  Without these overrides the default Build/Compile
# would descend into an empty build directory and fail with
# "No targets specified and no makefile found".
define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
	$(CP) ./files/. $(PKG_BUILD_DIR)/
endef

define Build/Compile
endef

define Package/msd_lite-uci/install
	$(INSTALL_DIR) $(1)/etc/config $(1)/etc/init.d
	$(INSTALL_CONF) ./files/msd_lite.config $(1)/etc/config/msd_lite
	$(INSTALL_BIN) ./files/msd_lite.init $(1)/etc/init.d/msd_lite
endef

$(eval $(call BuildPackage,msd_lite-uci))
