#
# Copyright (C) 2026 Sean
#
# This is free software, licensed under the GNU General Public License v3.
#

include $(TOPDIR)/rules.mk

PKG_NAME:=oh-my-zsh
PKG_VERSION:=2026.12
PKG_RELEASE:=1
PKG_LICENSE:=MIT
PKG_LICENSE_FILES:=LICENSE.txt

PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk

define Package/oh-my-zsh
  SECTION:=utils
  CATEGORY:=Utilities
  TITLE:=oh-my-zsh framework, trimmed (lib + git plugin + gallifrey theme)
  URL:=https://ohmyz.sh
  DEPENDS:=+zsh
  PKGARCH:=all
endef

define Package/oh-my-zsh/description
 A trimmed copy of oh-my-zsh: the framework core, the git plugin and the
 gallifrey theme only. It is installed into /etc/skel and /root so a fresh
 install already has a working prompt.
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
endef

define Build/Compile
	# Shell scripts only.
endef

define Package/oh-my-zsh/conffiles
/etc/skel/.zshrc
/root/.zshrc
endef

# INSTALL_CONF is plain `install -m0600`: unlike INSTALL_DIR it does not create
# the parent directory, so /etc/skel and /root have to exist first.
define Package/oh-my-zsh/install
	# oh-my-zsh.sh sources tools/check_for_upgrade.sh at startup, so the entry
	# script and tools/ are not optional. custom/ and cache/ must exist or the
	# framework warns on every shell.
	for d in /etc/skel/.oh-my-zsh /root/.oh-my-zsh; do \
		$(INSTALL_DIR) "$(1)$$d/lib" "$(1)$$d/plugins" "$(1)$$d/themes" \
			"$(1)$$d/tools" "$(1)$$d/custom" "$(1)$$d/cache"; \
		$(CP) ./files/oh-my-zsh.sh "$(1)$$d/"; \
		$(CP) ./files/lib/* "$(1)$$d/lib/"; \
		$(CP) ./files/plugins/git "$(1)$$d/plugins/"; \
		$(CP) ./files/themes/gallifrey.zsh-theme "$(1)$$d/themes/"; \
		$(CP) ./files/tools/* "$(1)$$d/tools/"; \
	done
	$(INSTALL_DIR) $(1)/etc/skel $(1)/root
	$(INSTALL_CONF) ./files/zshrc $(1)/etc/skel/.zshrc
	$(INSTALL_CONF) ./files/zshrc $(1)/root/.zshrc
endef

# OpenWrt logs in as root; point it at zsh so a fresh flash lands in the
# configured shell instead of ash. Guarded by IPKG_INSTROOT so the build host
# is never touched, and by an existence check because zsh is a dependency but
# the order is not guaranteed on every install path.
define Package/oh-my-zsh/postinst
#!/bin/sh
[ -n "${IPKG_INSTROOT}" ] && exit 0
if [ -x /usr/bin/zsh ]; then
	chsh -s /usr/bin/zsh root 2>/dev/null ||
		sed -i 's|^root:\(.*\):/bin/ash$|root:\1:/usr/bin/zsh|' /etc/passwd
fi
exit 0
endef

$(eval $(call BuildPackage,oh-my-zsh))
