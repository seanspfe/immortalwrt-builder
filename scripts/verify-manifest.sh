#!/usr/bin/env bash
#
# Check the built image: the firmware's package manifest has to contain the
# honk stack and must not contain the packages this build excludes. Also checks
# that the kernel really was built with the BTF options, because a successful
# build says nothing about them.
#
# usage: verify-manifest.sh <x86_64|gl-mt3000> <immortalwrt-dir>
#
set -euo pipefail

target=${1:?usage: verify-manifest.sh <x86_64|gl-mt3000> <immortalwrt-dir>}
openwrt_dir=${2:?usage: verify-manifest.sh <x86_64|gl-mt3000> <immortalwrt-dir>}

case "$target" in
x86_64) target_dir=$openwrt_dir/bin/targets/x86/64 ;;
gl-mt3000) target_dir=$openwrt_dir/bin/targets/mediatek/filogic ;;
*) echo "error: unknown target '$target'" >&2; exit 1 ;;
esac

[ -d "$target_dir" ] || { echo "error: $target_dir does not exist" >&2; exit 1; }

failures=0
checks=0
pass() { checks=$((checks + 1)); printf '  ok   %s\n' "$1"; }
fail() { checks=$((checks + 1)); failures=$((failures + 1)); printf '  FAIL %s\n' "$1"; }

# The firmware images are the ones with a manifest next to them.
mapfile -t manifests < <(find "$target_dir" -maxdepth 1 -name '*.manifest' | sort)
[ "${#manifests[@]}" -gt 0 ] ||
	{ echo "error: no *.manifest in $target_dir" >&2; exit 1; }
printf 'manifest: %s\n' "${manifests[@]}"

# With per-device rootfs an image has one manifest per device; the union of all
# lines is what matters here.
packages=$(cat "${manifests[@]}" | cut -d' ' -f1 | sort -u)

required="honk luci-app-honk luci-lib-daeuniverse luci-theme-vantage
luci-i18n-vantage-theme-zh-cn vmlinux-btf-builtin libstdcpp kmod-veth
kmod-sched-core kmod-sched-bpf kmod-nft-core kmod-nft-queue kmod-nfnetlink-queue
kmod-nf-conntrack v2ray-geoip v2ray-geosite nftables-json firewall4
zsh git git-http oh-my-zsh curl ca-bundle tailscale uci-defaults
luci-app-tailscale-community"

echo "== required packages in the image"
for package in $required; do
	pattern="^$package\$"
	if [ "$package" = "libstdcpp" ]; then
		pattern='^libstdcpp[0-9]*$'
	fi
	if printf '%s\n' "$packages" | grep -Eq "$pattern"; then
		pass "$package"
	else
		fail "$package is missing from the image"
	fi
done

if [ "$target" = "x86_64" ]; then
	echo "== x86/64 tool set in the image"
	for package in htop btop tcpdump socat lsof iperf3 bind-dig bind-host \
		vim tmux jq less bash openssl-util nexttrace-bin speedtest
	do
		if printf '%s\n' "$packages" | grep -qx "$package"; then
			pass "$package"
		else
			fail "$package is missing from the image"
		fi
	done

	echo "== x86/64 NIC drivers in the image"
	for package in kmod-e100 kmod-e1000 kmod-e1000e kmod-igb kmod-igbvf \
		kmod-igc kmod-r8169 kmod-vmxnet3 kmod-tg3 kmod-forcedeth \
		kmod-bnx2 kmod-ixgbe kmod-i40e
	do
		if printf '%s\n' "$packages" | grep -qx "$package"; then
			pass "$package"
		else
			fail "$package is missing from the image"
		fi
	done
fi

# nexttrace-bin is an x86_64-only prebuilt binary (the Makefile is guarded by
# @TARGET_x86_64 and fetches nexttrace_linux_amd64), so its absence on the
# MediaTek target is correct rather than a regression. Only assert it here.
if [ "$target" = "x86_64" ]; then
	echo "== nexttrace version in the image"
	# The feed ships 1.7.2; nexttrace-bin is the prebuilt 1.7.6. A 1.7.2 here
	# means package/feeds/* won over package/custom/* again.
	if printf '%s\n' "$packages" | grep -qx 'nexttrace-bin'; then
		pass "nexttrace-bin present"
	elif printf '%s\n' "$packages" | grep -qx 'nexttrace'; then
		fail "nexttrace is the feed's 1.7.2, not nexttrace-bin"
	else
		fail "nexttrace-bin is missing from the image"
	fi
fi

echo "== TUN and WireGuard modules in the image"
for package in kmod-tun kmod-wireguard; do
	if printf '%s\n' "$packages" | grep -qx "$package"; then
		pass "$package"
	else
		fail "$package is missing from the image"
	fi
done

# The manifest only proves a package called uci-defaults was selected, not
# that it is ours: a same-named package elsewhere in the tree would win and the
# first-boot scripts would silently never ship. Check the files themselves in
# the staged rootfs, which is what actually goes into the image.
echo "== first-boot files in the staged rootfs"
# A missing rootfs is a failure, not a skip: if the layout ever changes, this
# gate would otherwise turn green without checking anything, which is worse
# than not having it at all.
#
# Every root-* directory is checked, not just the first: with per-device rootfs
# there is one per device, and a package missing from one image is exactly the
# kind of thing this is meant to catch.
rootfs_list=$(find "$openwrt_dir/build_dir" -maxdepth 3 -type d -name 'root-*' 2>/dev/null | sort)
if [ -z "$rootfs_list" ]; then
	fail "no staged rootfs under $openwrt_dir/build_dir; first-boot files not checked"
else
	for rootfs in $rootfs_list; do
		label=${rootfs##*/build_dir/}
		for f in \
			etc/uci-defaults/97-tailscale-route \
			etc/uci-defaults/98-root-shell \
			etc/uci-defaults/99-tailscale-access \
			etc/hotplug.d/iface/30-tailscale-dns; do
			if [ -f "$rootfs/$f" ]; then
				pass "$label: $f"
			else
				fail "$label: $f is missing"
			fi
		done

		# One pass/fail pair here covers every file in the list, so the number of
		# lines in this script is not the number of checks a run reports: adding a
		# fifth file changes nothing above but adds one to the total. Count with
		# `bash verify-manifest.sh <target> <dir> | tail -1` when comparing runs.
		#
		# Both kinds only have to exist and be readable. hotplug-call runs its
		# scripts with `.` and guards on [ -f ], not on the mode; uci-defaults
		# does the same. The stock 20-firewall handler in this very image is
		# 644 and works, so an execute-bit assertion here would be checking a
		# rule neither mechanism has.
		for f in \
			etc/uci-defaults/97-tailscale-route \
			etc/uci-defaults/98-root-shell \
			etc/uci-defaults/99-tailscale-access \
			etc/hotplug.d/iface/30-tailscale-dns; do
			if [ -r "$rootfs/$f" ]; then
				pass "$label: $f is readable"
			else
				fail "$label: $f is not readable and would never run"
			fi
		done

		# These two guards are what make the scripts survive a cold boot and a
		# build host respectively; losing either is invisible in a successful
		# build.
		if grep -q "/var/run/tailscale/tailscaled.sock" "$rootfs/etc/hotplug.d/iface/30-tailscale-dns"; then
			pass "$label: 30-tailscale-dns waits for the tailscaled socket"
		else
			fail "$label: 30-tailscale-dns no longer waits for the tailscaled socket"
		fi
		if grep -q IPKG_INSTROOT "$rootfs/etc/uci-defaults/97-tailscale-route"; then
			pass "$label: 97-tailscale-route guards on IPKG_INSTROOT"
		else
			fail "$label: 97-tailscale-route would run uci/ifup on the build host"
		fi

		# The old S81tailscale-dns service never ran: a USE_PROCD init script
		# without a procd instance is skipped by rcS, so the DNS preference it
		# was meant to apply was silently never set. The hotplug handler above
		# replaces it, and its leftovers must not ship.
		for f in etc/init.d/tailscale-dns etc/rc.d/S81tailscale-dns; do
			if [ -e "$rootfs/$f" ]; then
				fail "$label: $f is the retired S81 service and must not ship"
			else
				pass "$label: $f retired"
			fi
		done

		# oh-my-zsh has to land in the two home trees, not in the package root.
		# A make variable inside its install loop silently expanded to nothing
		# once and put oh-my-zsh.sh in / and 21 .zsh files in /lib, which the
		# build did not notice; the manifest only listed the package name.
		for f in \
			root/.oh-my-zsh/oh-my-zsh.sh \
			etc/skel/.oh-my-zsh/oh-my-zsh.sh \
			root/.zshrc \
			etc/skel/.zshrc; do
			if [ -f "$rootfs/$f" ]; then
				pass "$label: $f"
			else
				fail "$label: $f is missing"
			fi
		done
		# The leak signature is the whole tree landing in the package root, not
		# one file: r20 put oh-my-zsh.sh at / and 21 .zsh files in /lib. A single
		# .zsh in /lib could belong to some other package, so this counts how
		# many of oh-my-zsh's own lib files are there and only complains when the
		# answer looks like the whole set rather than an accident.
		#
		# The >= 2 threshold assumes the install recipe has no shell loop: with no
		# loop variable there is nothing that can drop a destination for just one
		# iteration, so a real breakage moves the whole set. If a `for d in ...`
		# ever comes back, revisit this -- a single-iteration bug would then leak
		# one or two files and slip under the threshold.
		if [ -e "$rootfs/oh-my-zsh.sh" ]; then
			fail "$label: oh-my-zsh.sh leaked into the package root"
		else
			pass "$label: oh-my-zsh.sh not in the package root"
		fi
		leaked=0
		for f in async_prompt.zsh compfix.zsh spectrum.zsh vcs_info.zsh; do
			[ -e "$rootfs/lib/$f" ] && leaked=$((leaked + 1))
		done
		if [ "$leaked" -ge 2 ]; then
			fail "$label: oh-my-zsh lib files leaked into /lib ($leaked of 4 sampled)"
		else
			pass "$label: oh-my-zsh lib files not in /lib"
		fi
	done
fi

echo "== excluded packages"
for package in bridger ua3f golang; do
	if printf '%s\n' "$packages" | grep -qx "$package"; then
		fail "$package is in the image and must not be"
	else
		pass "$package is absent"
	fi
done

echo "== kernel was built with BTF"
kernel_config=$(find "$openwrt_dir/build_dir" -maxdepth 6 -path '*/target-*/linux-*/linux-6.12.*/.config' 2>/dev/null | head -n1)
if [ -z "$kernel_config" ]; then
	kernel_config=$(find "$openwrt_dir/build_dir" -maxdepth 6 -path '*/linux-6.12.*/.config' ! -path '*/toolchain-*' 2>/dev/null | head -n1)
fi
if [ -n "$kernel_config" ]; then
	for symbol in CONFIG_DEBUG_INFO_BTF=y CONFIG_DEBUG_INFO_BTF_MODULES=y; do
		if grep -qx "$symbol" "$kernel_config"; then
			pass "${symbol%%=*} in the kernel build config"
		else
			fail "${symbol%%=*} is missing from $kernel_config"
		fi
	done
else
	# Not fatal: the kernel config is pruned after the build in some versions.
	printf '  skip kernel build config not found under %s/build_dir\n' "$openwrt_dir"
fi

printf '\n%s checks, %s failed\n' "$checks" "$failures"
if [ "$failures" -ne 0 ]; then
	echo "error: the image does not match the specification" >&2
	exit 1
fi

echo "== stage images for artifact collection"
mkdir -p "$openwrt_dir/bin/targets" "out/$target"
find "$target_dir" -maxdepth 1 -type f \
	\( -name "*.img.gz" -o -name "*.bin" -o -name "*.manifest" \
	   -o -name "*.buildinfo" -o -name "sha256sums" -o -name "profiles.json" \) \
	-exec cp -f {} "$openwrt_dir/bin/targets/" \; \
	-exec cp -f {} "out/$target/" \;
