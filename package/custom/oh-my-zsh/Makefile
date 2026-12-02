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

define Package/oh-my-zsh/install
	# Skeleton for new users
	$(INSTALL_DIR) $(1)/etc/skel/.oh-my-zsh
	$(CP) ./files/lib $(1)/etc/skel/.oh-my-zsh/
	$(CP) ./files/plugins $(1)/etc/skel/.oh-my-zsh/
	$(CP) ./files/themes $(1)/etc/skel/.oh-my-zsh/
	$(INSTALL_CONF) ./files/zshrc $(1)/etc/skel/.zshrc

	# OpenWrt logs in as root; give root the same setup
	$(INSTALL_DIR) $(1)/root/.oh-my-zsh
	$(CP) ./files/lib $(1)/root/.oh-my-zsh/
	$(CP) ./files/plugins $(1)/root/.oh-my-zsh/
	$(CP) ./files/themes $(1)/root/.oh-my-zsh/
	$(INSTALL_CONF) ./files/zshrc $(1)/root/.zshrc
endef

$(eval $(call BuildPackage,oh-my-zsh))
