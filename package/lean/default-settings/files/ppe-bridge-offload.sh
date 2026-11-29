#!/bin/sh
# Install a bridge family flowtable so the PPE can hardware forward
# intra-LAN connections.
#
# fw4 only builds table inet, whose handler nf_flow_rule_route_inet covers
# routed traffic alone. Bridged traffic needs nf_flow_rule_bridge, which is
# reachable only from a NFPROTO_BRIDGE flowtable, and that in turn needs
# nf_conntrack_bridge loaded or every flow add fails with EPROTO.
#
# This runs from a firewall include, i.e. after fw4 has rendered its own
# ruleset, so the table survives a reload. Table and chain names steer
# clear of the nft reserved words "offload" and "fwd".

# The bridge device itself carries the frames the forward hook sees, so it
# has to be a flowtable member. Leaving it out leaves the flowtable attached
# to interfaces that never see the traffic: the hook count stays near zero
# and almost no flow is created.
DEVICES="br-lan lan1 lan2 lan3 wan wlan0-0 wlan0-1"

# nf_conntrack_bridge has to be present before the family table exists.
[ -e /sys/module/nf_conntrack_bridge ] || modprobe nf_conntrack_bridge 2>/dev/null

# Bridged frames only reach the netfilter forward chain with br_netfilter on.
# sysctl.conf carries the value; apply it here too so a reload is enough.
sysctl -qw net.bridge.bridge-nf-call-iptables=1 2>/dev/null

# The sysctl only sets the default for bridges created afterwards. A bridge
# that already exists keeps its own copy of the flag, and br-lan is created
# long before this include runs, so set it on the device as well. Without it
# the bridge skips the netfilter forward chain entirely and no flow is ever
# installed, whatever the global default says.
ip link set br-lan type bridge nf_call_iptables 1 2>/dev/null

devlist=""
for d in $DEVICES; do
	[ -e "/sys/class/net/$d" ] || continue
	devlist="$devlist${devlist:+, }\"$d\""
done
[ -n "$devlist" ] || exit 0

nft delete table bridge ppebr 2>/dev/null

nft -f - << EOF
table bridge ppebr {
	flowtable ft {
		hook ingress priority filter
		devices = { $devlist }
		flags offload
	}
	chain fwdchain {
		type filter hook forward priority filter; policy accept;
		meta l4proto { tcp, udp } flow add @ft
	}
}
EOF

exit 0
