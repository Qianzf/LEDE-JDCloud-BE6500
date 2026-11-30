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

# Software receive path distribution for the bridge members.
#
# The wireless netdevs only expose rps_cpus once ath12k has finished setting
# up its queues, and writing before that is silently dropped. Poll each
# device until the write actually sticks, with a bounded number of tries so a
# device that never appears cannot stall this.
set_rps() {
	dev=$1
	path="/sys/class/net/$dev/queues/rx-0/rps_cpus"
	i=0
	while [ $i -lt 10 ]; do
		[ -e "$path" ] || { i=$((i + 1)); sleep 1; continue; }
		echo f > "$path" 2>/dev/null
		[ "$(cat "$path" 2>/dev/null)" = "f" ] && return 0
		i=$((i + 1))
		sleep 1
	done
	return 1
}

for dev in lan1 lan2 lan3 wan wlan0-0 wlan0-1; do
	set_rps "$dev"
done

exit 0
