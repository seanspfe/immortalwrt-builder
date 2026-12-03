#
# Copyright (C) 2026 Sean
#
# This is free software, licensed under the GNU General Public License v3.
#
# First-boot defaults that cannot be expressed in /etc/config: the shipped
# dropbear binds to the LAN interface only, and fw4's input chain drops
# everything from tailscale0, so a freshly flashed router cannot be reached
# over the tailnet until someone edits both by hand.

include $(TOPDIR)/rules.mk

PKG_NAME:=uci-defaults
PKG_VERSION:=1
PKG_RELEASE:=1
PKG_LICENSE:=GPL-3.0

PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk

define Package/uci-defaults
  SECTION:=utils
  CATEGORY:=Utilities
  TITLE:=First-boot defaults for tailnet access
  DEPENDS:=+dropbear +firewall4 +tailscale
  PKGARCH:=all
endef

define Package/uci-defaults/description
 Runs once on first boot: lets dropbear listen on every address and opens SSH
 and the Web ports on tailscale0 only. Also installs the S81tailscale-dns
 service, which turns off Tailscale's DNS takeover once tailscaled is up: the
 preference cannot be set at S10, the daemon is not listening yet.
 Every step is idempotent, so re-running the scripts is harmless.
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
endef

define Build/Compile
	# Shell script only.
endef

define Package/uci-defaults/install
	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) ./files/98-root-shell $(1)/etc/uci-defaults/
	$(INSTALL_BIN) ./files/99-tailscale-access $(1)/etc/uci-defaults/

	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./files/tailscale-dns-init $(1)/etc/init.d/tailscale-dns

# The rc.d link is what actually starts a service, and a package baked into an
# image never runs its postinst on the device, so the link is created here
# rather than by 'enable'.
	$(INSTALL_DIR) $(1)/etc/rc.d
	$(LN) ../init.d/tailscale-dns $(1)/etc/rc.d/S81tailscale-dns
endef

$(eval $(call BuildPackage,uci-defaults))
