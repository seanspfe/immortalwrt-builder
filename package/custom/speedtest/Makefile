#
# Copyright (C) 2026 Sean
#
# This is free software, licensed under the GNU General Public License v3.
#

include $(TOPDIR)/rules.mk

PKG_NAME:=speedtest
PKG_VERSION:=1.2.0
PKG_RELEASE:=1

# Ookla does not publish sources for the CLI, only a tarball with a static
# binary, so this package installs it as-is. The version in the file name is
# the marketing version; the binary reports 1.2.0.84.
PKG_SOURCE:=ookla-speedtest-$(PKG_VERSION)-linux-x86_64.tgz
PKG_SOURCE_URL:=https://install.speedtest.net/app/cli/
PKG_HASH:=skip
PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk

define Package/speedtest
  SECTION:=net
  CATEGORY:=Network
  TITLE:=Ookla Speedtest CLI
  URL:=https://www.speedtest.net/apps/cli
  DEPENDS:=@TARGET_x86_64
endef

define Package/speedtest/description
 The official Ookla command line client for measuring latency, jitter, packet
 loss, download and upload bandwidth. Installed from Ookla's prebuilt tarball;
 Ookla publishes no source for it.
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
	$(TAR) -xzf $(DL_DIR)/$(PKG_SOURCE) -C $(PKG_BUILD_DIR)
endef

define Build/Compile
	# Prebuilt upstream binary; nothing to compile.
endef

define Package/speedtest/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/speedtest $(1)/usr/bin/speedtest
endef

$(eval $(call BuildPackage,speedtest))
