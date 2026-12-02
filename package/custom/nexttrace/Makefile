#
# Copyright (C) 2026 Sean
#
# This is free software, licensed under the GNU General Public License v3.
#

include $(TOPDIR)/rules.mk

PKG_NAME:=nexttrace
PKG_VERSION:=1.7.6
PKG_RELEASE:=1

# Upstream ships prebuilt binaries only for this package: the newest tags
# require Go 1.27, while OpenWrt's toolchain is Go 1.26, so a source build
# would pin an older release. The binary is statically linked and needs no
# runtime libraries beyond libc.
PKG_SOURCE:=nexttrace_linux_amd64
PKG_SOURCE_URL:=https://github.com/nxtrace/NTrace-core/releases/download/v$(PKG_VERSION)
PKG_HASH:=skip
PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk

define Package/nexttrace
  SECTION:=net
  CATEGORY:=Network
  TITLE:=NextTrace visual route tracing CLI
  URL:=https://github.com/nxtrace/NTrace-core
  DEPENDS:=@TARGET_x86_64
endef

define Package/nexttrace/description
 NextTrace is an open source visual route tracking CLI tool. This package
 installs the upstream static binary; it does not build from source.
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
	$(CP) $(DL_DIR)/$(PKG_SOURCE) $(PKG_BUILD_DIR)/nexttrace
endef

define Build/Compile
	# Prebuilt upstream binary; nothing to compile.
endef

define Package/nexttrace/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/nexttrace $(1)/usr/bin/nexttrace
	$(LN) nexttrace $(1)/usr/bin/ntr
endef

$(eval $(call BuildPackage,nexttrace))
