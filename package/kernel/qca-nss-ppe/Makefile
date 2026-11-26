include $(TOPDIR)/rules.mk

PKG_NAME:=qca-nss-ppe
PKG_RELEASE:=3

# nss-ppe (PPE/VP/DS/rule/qdisc) and nss-dp (NSS ethernet dataplane) reference
# each other's symbols: nss-dp needs ppe_drv_*/ssdk_*, while qca-nss-ppe-vp and
# qca-nss-ppe-ds need nss_dp_vp_* and nss_dp_ppeds_*.  Kept in two packages the
# dependency graph is circular, make silently drops one edge and the build ends
# up running modpost for mac80211/ath12k before qca-nss-ppe has produced its
# Module.symvers.  Building both trees from one package removes the cycle: the
# two passes below resolve the mutual references locally.
PKG_SOURCE_URL:=https://git.codelinaro.org/clo/qsdk/oss/lklm/nss-ppe.git
PKG_SOURCE_PROTO:=git
PKG_SOURCE_DATE:=2026-08-10
PKG_SOURCE_VERSION:=01fa40d7b234e09f1722a938375e617851a5fc1a
PKG_MIRROR_HASH:=skip

# nss-dp is cloned exactly once: the tree is archived into dl/ and every later
# build unpacks that copy, so a rebuild never needs the network again.
NSS_DP_SOURCE_URL:=https://git.codelinaro.org/clo/qsdk/oss/lklm/nss-dp.git
NSS_DP_SOURCE_VERSION:=22555a9fce967f21f4772495844a5c2e0d501a95
NSS_DP_SOURCE_DATE:=2026-07-28
NSS_DP_SOURCE:=nss-dp-$(NSS_DP_SOURCE_DATE)-$(call version_abbrev,$(NSS_DP_SOURCE_VERSION)).tar.xz


PKG_BUILD_PARALLEL:=1
PKG_FLAGS:=nonshared
PKG_BUILD_DEPENDS:=qca-ssdk

include $(INCLUDE_DIR)/kernel.mk
include $(INCLUDE_DIR)/package.mk

# PPE, the NSS ethernet dataplane (nss-dp) and the virtual-port / Direct
# Switch modules reference each other's symbols, so they are shipped as one
# package: OpenWrt's dependency graph cannot express a cycle between packages,
# and a single ipk keeps the symbols self-contained for ipkg's dependency
# check.  Modules are loaded in the order listed here.
define KernelPackage/qca-nss-ppe
  SECTION:=kernel
  CATEGORY:=Kernel modules
  SUBMENU:=Network Devices
  TITLE:=Qualcomm NSS PPE and NSS ethernet dataplane
  DEPENDS:=@TARGET_qualcommbe +kmod-qca-ssdk
  FILES:= \
	$(PKG_BUILD_DIR)/drv/ppe_drv/qca-nss-ppe.ko \
	$(NSS_DP_DIR)/qca-nss-dp.ko \
	$(PKG_BUILD_DIR)/drv/ppe_vp/qca-nss-ppe-vp.ko \
	$(PKG_BUILD_DIR)/drv/ppe_ds/qca-nss-ppe-ds.ko
  # No AUTOLOAD: AutoLoad sorts the module names it is given, which would load
  # qca-nss-dp before qca-nss-ppe and break the symbol dependencies.  The load
  # order is written out by the install rule below instead.
endef

define KernelPackage/qca-nss-ppe/install
	$(INSTALL_DIR) $(1)/etc/modules.d $(1)/etc/modules-boot.d
	echo qca-nss-ppe > $(1)/etc/modules.d/31-qca-nss-ppe
	echo qca-nss-dp > $(1)/etc/modules.d/32-qca-nss-dp
	echo qca-nss-ppe-vp > $(1)/etc/modules.d/33-qca-nss-ppe-vp
	echo qca-nss-ppe-ds > $(1)/etc/modules.d/34-qca-nss-ppe-ds
	$(LN) ../modules.d/31-qca-nss-ppe $(1)/etc/modules-boot.d/31-qca-nss-ppe
	$(LN) ../modules.d/32-qca-nss-dp $(1)/etc/modules-boot.d/32-qca-nss-dp
	$(LN) ../modules.d/33-qca-nss-ppe-vp $(1)/etc/modules-boot.d/33-qca-nss-ppe-vp
	$(LN) ../modules.d/34-qca-nss-ppe-ds $(1)/etc/modules-boot.d/34-qca-nss-ppe-ds
endef

define KernelPackage/qca-nss-ppe/Description
  QSDK packet processing engine, virtual ports, Direct Switch and the NSS
  dataplane ethernet driver used by the BE6500.
endef

define KernelPackage/qca-nss-ppe-rule
  SECTION:=kernel
  CATEGORY:=Kernel modules
  SUBMENU:=Network Devices
  TITLE:=Qualcomm NSS PPE rule, policer and QoS driver
  DEPENDS:=@TARGET_qualcommbe +kmod-qca-nss-ppe
  FILES:=$(PKG_BUILD_DIR)/drv/ppe_rule/qca-nss-ppe-rule.ko
  AUTOLOAD:=$(call AutoLoad,53,qca-nss-ppe-rule,1)
endef

define KernelPackage/qca-nss-ppe-rule/Description
  PPE flow rules and hardware policer/QoS support.
endef

define KernelPackage/qca-nss-ppe-qdisc
  SECTION:=kernel
  CATEGORY:=Kernel modules
  SUBMENU:=Network Devices
  TITLE:=Qualcomm NSS PPE hardware schedulers and shapers
  DEPENDS:=@TARGET_qualcommbe +kmod-qca-nss-ppe +kmod-sched-core
  FILES:=$(PKG_BUILD_DIR)/drv/ppe_qdisc/qca-nss-ppe-qdisc.ko
  AUTOLOAD:=$(call AutoLoad,54,qca-nss-ppe-qdisc,1)
endef

define KernelPackage/qca-nss-ppe-qdisc/Description
  Hardware-backed PPE FIFO, HTB, TBL, PRIO, WRR, WFQ and RED qdiscs.
endef

QCA_SSDK_SYMVERS:=$(STAGING_DIR)/usr/share/qca-ssdk/qca-ssdk.symvers
NSS_DP_DIR:=$(PKG_BUILD_DIR)/nss-dp
NSS_DP_SYMVERS:=$(NSS_DP_DIR)/Module.symvers

PPE_BUILD_FLAGS:=ppe-drv=y ppe-vp=y ppe-ds=y
NSS_DP_BUILD_FLAGS:=dp-ppe-ds=y
ifneq ($(CONFIG_PACKAGE_kmod-qca-nss-ppe-rule),)
  # qca-nss-ppe-rule unconditionally wires RFS/COS/mirror/priority helpers
  # from its module entrypoint, so these companion objects must be selected
  # together with ACL/policer/QoS on IPQ53xx.
  PPE_BUILD_FLAGS+=ppe-rule=y PPE_ACL_ENABLED=y PPE_POLICER_ENABLED=y PPE_QOS_ENABLED=y PPE_RFS_ENABLED=y PPE_COS_MAP_ENABLED=y PPE_MIRROR_ENABLED=y PPE_PRIORITY_ENABLED=y PPE_RULE_IPQ53XX=y
endif
ifneq ($(CONFIG_PACKAGE_kmod-qca-nss-ppe-qdisc),)
  PPE_BUILD_FLAGS+=ppe-qdisc=y
endif

PPE_EXTRA_CFLAGS:= \
	-I$(PKG_BUILD_DIR)/exports \
	-I$(PKG_BUILD_DIR)/drv/exports \
	-I$(PKG_BUILD_DIR)/nss_debug/exports \
	-I$(STAGING_DIR)/usr/include/qca-ssdk \
	-I$(STAGING_DIR)/usr/include/qca-ssdk/api \
	-I$(STAGING_DIR)/usr/include/qca-ssdk/fal \
	-I$(STAGING_DIR)/usr/include/qca-ssdk/init \
	-I$(STAGING_DIR)/usr/include/qca-ssdk/ref \
	-I$(STAGING_DIR)/usr/include/qca-ssdk/sal \
	-I$(NSS_DP_DIR)/exports \
	-Wno-ignored-qualifiers -Wno-missing-prototypes -Wno-missing-declarations

NSS_DP_EXTRA_CFLAGS:= \
	-I$(STAGING_DIR)/usr/include/qca-ssdk \
	-I$(PKG_BUILD_DIR)/exports \
	-I$(PKG_BUILD_DIR)/drv/exports \
	-I$(PKG_BUILD_DIR)/drv/ppe_ds/exports \
	-Wno-missing-prototypes -Wno-missing-declarations

# Fetch the second tree and apply its patches by hand: quilt only knows about
# this package's patches/ directory.
define Build/Prepare
	$(call Build/Prepare/Default)
	rm -rf $(NSS_DP_DIR)
	mkdir -p $(NSS_DP_DIR)
	if [ -s $(DL_DIR)/$(NSS_DP_SOURCE) ] && tar -tf $(DL_DIR)/$(NSS_DP_SOURCE) >/dev/null 2>&1; then \
		echo "nss-dp: using cached $(NSS_DP_SOURCE)"; \
		tar -xf $(DL_DIR)/$(NSS_DP_SOURCE) -C $(NSS_DP_DIR); \
	else \
		echo "nss-dp: cloning $(NSS_DP_SOURCE_VERSION)"; \
		rm -rf $(NSS_DP_DIR).clone; \
		git clone --quiet $(NSS_DP_SOURCE_URL) $(NSS_DP_DIR).clone; \
		cd $(NSS_DP_DIR).clone && git checkout --quiet $(NSS_DP_SOURCE_VERSION); \
		rm -rf $(NSS_DP_DIR).clone/.git; \
		cp -a $(NSS_DP_DIR).clone/. $(NSS_DP_DIR)/; \
		rm -rf $(NSS_DP_DIR).clone; \
		rm -f $(DL_DIR)/$(NSS_DP_SOURCE); \
		tar -czf $(DL_DIR)/$(NSS_DP_SOURCE) -C $(NSS_DP_DIR) .; \
	fi
	$(foreach p,$(sort $(wildcard $(CURDIR)/patches-dp/*.patch)),patch -d $(NSS_DP_DIR) -p1 -s < $(p);)
endef

define Build/Configure
	$(CP) $(NSS_DP_DIR)/hal/soc_ops/$(CONFIG_TARGET_SUBTARGET)/nss_$(CONFIG_TARGET_SUBTARGET).h \
		$(NSS_DP_DIR)/exports/nss_dp_arch.h
endef

# Pass one tolerates the symbols that live in the other tree, so that both
# Module.symvers files get written; pass two links against both files and must
# be clean.
define Build/Compile
	+$(KERNEL_MAKE) $(PKG_JOBS) \
		-C "$(LINUX_DIR)" \
		M="$(PKG_BUILD_DIR)" \
		EXTRA_CFLAGS="$(PPE_EXTRA_CFLAGS)" KCFLAGS="$(PPE_EXTRA_CFLAGS)" \
		KBUILD_EXTRA_SYMBOLS="$(QCA_SSDK_SYMVERS)" KBUILD_MODPOST_WARN=1 \
		SoC="$(CONFIG_TARGET_SUBTARGET)" \
		$(PPE_BUILD_FLAGS) \
		modules
	+$(KERNEL_MAKE) $(PKG_JOBS) \
		-C "$(LINUX_DIR)" \
		M="$(NSS_DP_DIR)" \
		EXTRA_CFLAGS="$(NSS_DP_EXTRA_CFLAGS)" KCFLAGS="$(NSS_DP_EXTRA_CFLAGS)" \
		KBUILD_EXTRA_SYMBOLS="$(QCA_SSDK_SYMVERS) $(PKG_BUILD_DIR)/Module.symvers" \
		KBUILD_MODPOST_WARN=1 \
		SoC="$(CONFIG_TARGET_SUBTARGET)" \
		$(NSS_DP_BUILD_FLAGS) \
		modules
	+$(KERNEL_MAKE) $(PKG_JOBS) \
		-C "$(LINUX_DIR)" \
		M="$(PKG_BUILD_DIR)" \
		EXTRA_CFLAGS="$(PPE_EXTRA_CFLAGS)" KCFLAGS="$(PPE_EXTRA_CFLAGS)" \
		KBUILD_EXTRA_SYMBOLS="$(QCA_SSDK_SYMVERS) $(NSS_DP_SYMVERS)" \
		SoC="$(CONFIG_TARGET_SUBTARGET)" \
		$(PPE_BUILD_FLAGS) \
		modules
	+$(KERNEL_MAKE) $(PKG_JOBS) \
		-C "$(LINUX_DIR)" \
		M="$(NSS_DP_DIR)" \
		EXTRA_CFLAGS="$(NSS_DP_EXTRA_CFLAGS)" KCFLAGS="$(NSS_DP_EXTRA_CFLAGS)" \
		KBUILD_EXTRA_SYMBOLS="$(QCA_SSDK_SYMVERS) $(PKG_BUILD_DIR)/Module.symvers" \
		SoC="$(CONFIG_TARGET_SUBTARGET)" \
		$(NSS_DP_BUILD_FLAGS) \
		modules
endef

define Build/InstallDev
	$(INSTALL_DIR) $(1)/usr/include/qca-nss-ppe
	$(CP) $(PKG_BUILD_DIR)/drv/exports/*.h $(1)/usr/include/qca-nss-ppe/
	$(CP) $(PKG_BUILD_DIR)/drv/ppe_ds/exports/*.h $(1)/usr/include/qca-nss-ppe/
	$(CP) $(PKG_BUILD_DIR)/exports/*.h $(1)/usr/include/qca-nss-ppe/
	$(INSTALL_DIR) $(1)/usr/include/qca-nss-dp
	$(CP) $(NSS_DP_DIR)/exports/* $(1)/usr/include/qca-nss-dp/
	$(INSTALL_DIR) $(1)/usr/share/qca-nss-ppe
	$(CP) $(PKG_BUILD_DIR)/../symvers/qca-nss-ppe.symvers $(1)/usr/share/qca-nss-ppe/qca-nss-ppe.symvers
	$(INSTALL_DIR) $(1)/usr/share/qca-nss-dp
	# OpenWrt moves Module.symvers to symvers/<pkg>.symvers after the module
	# build, so the ppe side is read from there; nss-dp keeps its own file
	# because it is built as a second tree inside this package.
	cat $(PKG_BUILD_DIR)/../symvers/qca-nss-ppe.symvers $(NSS_DP_SYMVERS) \
		> $(1)/usr/share/qca-nss-dp/qca-nss-dp.symvers
endef

$(eval $(call KernelPackage,qca-nss-ppe))
$(eval $(call KernelPackage,qca-nss-ppe-rule))
$(eval $(call KernelPackage,qca-nss-ppe-qdisc))
