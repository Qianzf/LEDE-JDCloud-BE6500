include $(TOPDIR)/rules.mk

ARCH:=aarch64
BOARD:=qualcommbe
BOARDNAME:=Qualcomm Atheros 802.11be WiSoC-s
FEATURES:=squashfs ramdisk fpu nand rtc emmc source-only
KERNELNAME:=Image
CPU_TYPE:=cortex-a53
SUBTARGETS:=ipq53xx ipq95xx

KERNEL_PATCHVER:=6.18

include $(INCLUDE_DIR)/target.mk
DEFAULT_PACKAGES += \
	kmod-usb3 kmod-usb-dwc3 kmod-usb-dwc3-qcom \
	kmod-leds-gpio kmod-gpio-button-hotplug \
	kmod-qcom-ppe \
	wpad-mbedtls uboot-envtools \
	e2fsprogs kmod-fs-ext4 losetup

# USB mass storage and NTFS-3G/ntfs3 support, so external disks and UASP
# enclosures mount out of the box.  block-mount and the disk manager pull in
# the mount/fdisk/parted/lsblk userspace needed to manage them from LuCI.
DEFAULT_PACKAGES += \
	kmod-usb-storage kmod-usb-storage-extras kmod-usb-storage-uas \
	kmod-fs-ntfs3 block-mount luci-app-mini-diskmanager

# External mobile broadband modems.  QModem (from the qmodem feed) owns the AT
# command daemon and the LuCI management pages; it is the vendor-oriented stack
# used by QWRT and covers SIM/SMS/band/firmware in one place.  The plain USB
# net/serial drivers stay so tethering and AT ports work without any UI.
DEFAULT_PACKAGES += \
	kmod-usb-net-rndis kmod-usb-net-cdc-ether kmod-usb-net-cdc-ncm \
	kmod-usb-net-qmi-wwan kmod-usb-net-cdc-mbim \
	kmod-usb-serial-option kmod-usb-serial-wwan \
	luci-app-qmodem luci-app-qmodem-sms

# Outbound tunnels and remote access.
#	frpc  : frp client, punches out through a public frps hop
#	zerotier: layer-2 VPN for reaching the router and LAN remotely
#	msd_lite: multicast-to-unicast relay for IPTV streams, the maintained
#	          successor of udpxy
DEFAULT_PACKAGES += \
	frpc luci-app-frpc \
	zerotier luci-app-zerotier \
	msd_lite msd_lite-uci luci-app-msd_lite

$(eval $(call BuildTarget))
