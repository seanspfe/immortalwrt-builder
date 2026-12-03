#
# Copyright (C) 2026 Sean
#
# This is free software, licensed under the GNU General Public License v3.
#
# Defaults that cannot be expressed in /etc/config alone: the shipped dropbear
# binds to the LAN interface only, fw4's input chain drops everything from
# tailscale0, netifd installs no route for the tailnet range, and Tailscale
# turns MagicDNS on by default. A freshly flashed router needs all four fixed
# before it can be reached over the tailnet.

include $(TOPDIR)/rules.mk

PKG_NAME:=uci-defaults
PKG_VERSION:=1
PKG_RELEASE:=2
PKG_LICENSE:=GPL-3.0

PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk

define Package/uci-defaults
  SECTION:=utils
  CATEGORY:=Utilities
  TITLE:=Defaults for tailnet access
  DEPENDS:=+dropbear +firewall4 +tailscale
  PKGARCH:=all
endef

define Package/uci-defaults/description
 Three scripts that run on the router itself:

 97-tailscale-route     adds the 100.64.0.0/10 route netifd does not create
 98-root-shell          logs root in with zsh
 99-tailscale-access    dropbear on all addresses, fw4 accepts tailscale0

 and one hotplug handler, 30-tailscale-dns, which turns off Tailscale's DNS
 takeover when tailscale0 comes up. It has to be hotplug rather than an init
 script: the preference can only be set once the daemon is listening, and a
 USE_PROCD init script without a procd instance is never run by rcS.
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
endef

define Build/Compile
	# Shell scripts only.
endef

define Package/uci-defaults/install
	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) ./files/97-tailscale-route $(1)/etc/uci-defaults/
	$(INSTALL_BIN) ./files/98-root-shell $(1)/etc/uci-defaults/
	$(INSTALL_BIN) ./files/99-tailscale-access $(1)/etc/uci-defaults/

	$(INSTALL_DIR) $(1)/etc/hotplug.d/iface
	$(INSTALL_BIN) ./files/30-tailscale-dns $(1)/etc/hotplug.d/iface/
endef

$(eval $(call BuildPackage,uci-defaults))
