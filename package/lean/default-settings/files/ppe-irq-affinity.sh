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

# PPE direct switch rings. Three of them share the same action name, so
# collect the numbers first and assign in order: the ring order matches the
# interrupt order and each ring then feeds a different core.
set -- $(for dir in /proc/irq/*/; do
	[ -e "${dir}qcom-ppe-ds" ] || continue
	basename "$dir"
done | sort -n)

if [ -n "$1" ]; then
	echo 1 > "/proc/irq/$1/smp_affinity_list" 2>/dev/null
	shift
fi
if [ -n "$1" ]; then
	echo 2 > "/proc/irq/$1/smp_affinity_list" 2>/dev/null
	shift
fi
if [ -n "$1" ]; then
	echo 3 > "/proc/irq/$1/smp_affinity_list" 2>/dev/null
	shift
fi

# Software receive path distribution for the bridge members. The wireless
# driver resets its own value, so this only really covers the wired ports,
# but set all of them and let the driver override what it owns.
for dev in lan1 lan2 lan3 wan wlan0-0 wlan0-1; do
	[ -e "/sys/class/net/$dev/queues/rx-0/rps_cpus" ] || continue
	echo f > "/sys/class/net/$dev/queues/rx-0/rps_cpus" 2>/dev/null
done

exit 0
