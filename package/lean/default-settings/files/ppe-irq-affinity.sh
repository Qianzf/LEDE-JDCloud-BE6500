#!/bin/sh
# Spread the PPE and EDMA receive interrupts across the four cores.
#
# Every one of these lands on CPU0 by default. A wireless to wired bulk
# transfer then saturates that single core on softirq and the throughput
# collapses even though the link is negotiated at 2161 Mbit/s and three
# cores sit idle. Pinning each interrupt to its own core measured 115 MB/s
# to 155-173 MB/s on the same transfer.
#
# Interrupt numbers are not stable across boots, so look them up by the
# action name the driver registers instead of hardcoding them.

set_affinity() {
	name=$1
	cpu=$2

	for dir in /proc/irq/*/; do
		[ -e "${dir}${name}" ] || continue
		echo "$cpu" > "${dir}smp_affinity_list" 2>/dev/null
	done
}

# EDMA receive descriptors, one per ring.
set_affinity rxdesc_12 1
set_affinity rxdesc_13 2
set_affinity rxdesc_14 3
set_affinity rxdesc_15 0

# PPE direct switch rings. There are three of them and the name repeats,
# so walk the list in order and rotate over the cores.
i=0
for dir in /proc/irq/*/; do
	[ -e "${dir}qcom-ppe-ds" ] || continue
	case $i in
	0) cpu=1 ;;
	1) cpu=2 ;;
	*) cpu=3 ;;
	esac
	echo "$cpu" > "${dir}smp_affinity_list" 2>/dev/null
	i=$((i + 1))
done

# Software receive path distribution for the bridge members. The wireless
# driver resets its own value, so this only really covers the wired ports,
# but set all of them and let the driver override what it owns.
for dev in lan1 lan2 lan3 wan wlan0-0 wlan0-1; do
	[ -e "/sys/class/net/$dev/queues/rx-0/rps_cpus" ] || continue
	echo f > "/sys/class/net/$dev/queues/rx-0/rps_cpus" 2>/dev/null
done

exit 0
