#!/bin/sh
# Installs or updates LuceVPN on an OpenWrt router.
#
#   wget -O /tmp/install.sh https://raw.githubusercontent.com/lucecompass/luce-route/main/openwrt/install.sh
#   sh /tmp/install.sh          (sh /tmp/install.sh en   for English)
#
# What it does:
#   1. Puts LuceVPN's public key into the system, whatever the release. Only
#      OpenWrt 25.12 and later (apk) asks for it, but a router that is upgraded
#      from 23.05 or 24.10 finds it there: the key is on the list of files an
#      upgrade keeps.
#   2. Picks the package for this system (.apk or .ipk) and CPU, downloads it and
#      checks it against the version list, which has to be signed with that key.
#   3. Installs it, with the LuCI page where there is LuCI. Login and settings of
#      an earlier version stay.
#
# OpenWrt's own wget cannot download from GitHub releases: it waits for ever on a
# header line of theirs that is over 4096 characters. So this script is fetched from
# the repository, and gets curl, which LuceVPN needs anyway, for the rest.
#
# LUCEVPN_URL=<address> takes the files from a copy elsewhere. The signature is
# checked all the same, so a copy cannot pass off anything else.

BASE="${LUCEVPN_URL:-https://github.com/lucecompass/luce-route/releases/latest/download}"
KEY=/etc/apk/keys/lucevpn-apk-signing.pem
WORK=/tmp/lucevpn-install

write_key() {
	mkdir -p /etc/apk/keys && cat > "$KEY.new" <<'PEM' && chmod 644 "$KEY.new" && mv "$KEY.new" "$KEY"
-----BEGIN PUBLIC KEY-----
MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAECifkLka4QuAyEetLid5IY+zdI/4w
M//wOLxd/gtzK7joJlIfE03VruU/w0Z5HR/1xT4uLAzEvsE6EeFWuwziGg==
-----END PUBLIC KEY-----
PEM
}

# Chinese, or English when asked for or when LuCI is set to it.
say() { if [ "$TONGUE" = en ]; then echo "$2"; else echo "$1"; fi; }
die() {
	say "错误：$1" "Error: $2" >&2
	clean
	exit 1
}
clean() {
	rm -f "$WORK/latest.json" "$WORK/latest.json.sig" "$WORK/install.log" "$WORK"/*.apk "$WORK"/*.ipk
	rmdir "$WORK" 2>/dev/null
}

# get <name>: that file of the release into $WORK. GitHub is out of reach now and
# then, so up to three times.
get() {
	for pause in 3 5 0; do
		curl -fsSL --connect-timeout 15 --speed-limit 1000 --speed-time 30 -m 900 -o "$WORK/$1" "$BASE/$1" 2>/dev/null && return 0
		sleep $pause
	done
	return 1
}

installed_version() {
	[ -x /usr/sbin/lucevpn ] && /usr/sbin/lucevpn rpc status 2>/dev/null | sed -n 's/^.*"version": "\([^"]*\)".*$/\1/p'
}

# newer <a> <b>: is version a later than version b?
newer() {
	echo "$1 $2" | awk '{ n = split($1, a, "."); m = split($2, b, "."); if (m > n) n = m
		for (i = 1; i <= n; i++) if (a[i] + 0 != b[i] + 0) exit !(a[i] + 0 > b[i] + 0); exit 1 }'
}

main() {
	TONGUE="$1"
	[ -n "$TONGUE" ] || case "$(uci -q get luci.main.lang)" in en*) TONGUE=en ;; *) TONGUE=zh ;; esac

	[ "$(id -u 2>/dev/null || echo 0)" = 0 ] || die "请用 root 运行。" "run this as root."
	[ -r /etc/openwrt_release ] || die "这不是 OpenWrt 系统。" "this is not an OpenWrt system."
	. /etc/openwrt_release
	mkdir -p "$WORK" || exit 1

	# 1. The key, before anything that may go wrong.
	write_key || die "写不进公钥 $KEY，检查存储空间。" "could not write the public key to $KEY; check the free storage."
	grep -qxF "$KEY" /etc/sysupgrade.conf 2>/dev/null || echo "$KEY" >> /etc/sysupgrade.conf
	say "公钥已写入系统，升级固件后也会保留。" "The public key is in the system and stays there through firmware upgrades."

	# 2. This system and CPU.
	if command -v apk >/dev/null; then format=apk
	elif command -v opkg >/dev/null; then format=ipk
	else die "找不到 apk 或 opkg，装不了软件包。" "neither apk nor opkg is there to install packages."
	fi
	case "$DISTRIB_RELEASE" in
	1[0-9].* | 2[0-2].*) die "系统是 OpenWrt $DISTRIB_RELEASE，太旧了，需要 23.05 或更新。请先升级固件。" "this is OpenWrt $DISTRIB_RELEASE; 23.05 or later is needed. Upgrade the firmware first." ;;
	esac
	machine="$(uname -m)"
	case "$machine" in
	aarch64) family=arm64 ;;
	x86_64) family=x86_64 ;;
	i[3-6]86) family=x86 ;;
	*) die "不支持这台路由器的 CPU（$machine）。支持 64 位 ARM、x86_64 和 32 位 x86。" "this router's CPU ($machine) is not supported. Supported are 64-bit ARM, x86_64 and 32-bit x86." ;;
	esac
	say "系统：OpenWrt $DISTRIB_RELEASE（$format），CPU：$family" "System: OpenWrt $DISTRIB_RELEASE ($format), CPU: $family"

	# 3. What there is to install. curl downloads it, openssl checks the signature;
	# LuceVPN needs both anyway.
	tools=
	command -v curl >/dev/null || tools=curl
	command -v openssl >/dev/null || tools="$tools openssl-util"
	refreshed=
	if [ -n "$tools" ]; then
		say "正在安装需要的工具：$tools …" "Installing what is needed: $tools …"
		if [ $format = apk ]; then apk update >/dev/null 2>&1; apk add $tools >/dev/null 2>&1
		else opkg update >/dev/null 2>&1; opkg install $tools >/dev/null 2>&1
		fi
		refreshed=1
		command -v curl >/dev/null && command -v openssl >/dev/null ||
			die "装不上 $tools。检查路由器能否上网、软件源能否访问，再试一次。" "$tools could not be installed. Check that the router is online and reaches its package feeds, then try again."
	fi
	get latest.json && get latest.json.sig ||
		die "下载不了版本信息，路由器现在连不上 $BASE 。等一会儿再试，或按说明手动安装。" "could not download the version list; the router does not reach $BASE at the moment. Try again later, or install by hand as the instructions say."
	openssl dgst -sha256 -verify "$KEY" -signature "$WORK/latest.json.sig" "$WORK/latest.json" >/dev/null 2>&1 ||
		die "版本信息的签名不对，没有安装。稍等几分钟再试。" "the version list is not signed by LuceVPN, so nothing was installed. Try again in a few minutes."
	version="$(jsonfilter -i "$WORK/latest.json" -e '@.version')"
	before="$(installed_version)"
	if [ -n "$before" ] && ! newer "$version" "$before"; then
		say "已经装了 $before，没有更新的版本。" "$before is installed already; there is nothing newer."
		clean
		finish
		return 0
	fi

	# From that very version, not from whatever is the latest by now: for a minute or
	# two after a release GitHub still hands out the list of the one before.
	BASE="$(echo "$BASE" | sed "s#/releases/latest/download\$#/releases/download/v$version#")"

	parts="$family"
	[ -d /www/luci-static ] && parts="$parts luci"
	for part in $parts; do
		name="$(jsonfilter -i "$WORK/latest.json" -e "@.files.$format.$part.name")"
		sum="$(jsonfilter -i "$WORK/latest.json" -e "@.files.$format.$part.sha256")"
		[ -n "$name" ] && [ -n "$sum" ] || die "没有适合这台路由器的安装包。" "there is no package for this router."
		say "正在下载 $name …" "Downloading $name …"
		get "$name" || die "下载失败：$name" "the download failed: $name"
		echo "$sum  $WORK/$name" | sha256sum -c >/dev/null 2>&1 || die "下载的文件不完整：$name，请再试一次。" "the downloaded file is not complete: $name. Try again."
	done

	# 4. Install. A tunnel that is up is made again afterwards.
	node=
	[ -n "$before" ] && /usr/sbin/lucevpn rpc status 2>/dev/null | grep -q '"running": true' && node="$(uci -q get lucevpn.main.node)"
	say "正在安装 LuceVPN $version …" "Installing LuceVPN $version …"
	log="$WORK/install.log"
	if [ $format = apk ]; then
		[ -n "$refreshed" ] || apk update >/dev/null 2>&1
		apk add "$WORK"/*.apk > "$log" 2>&1
	else
		[ -n "$refreshed" ] || opkg update >/dev/null 2>&1
		if [ -n "$before" ]; then
			# The old version goes first: many routers have no room for two. Only
			# once it is known that the new one can be installed.
			opkg install --noaction --force-space "$WORK"/*.ipk > "$log" 2>&1 && {
				opkg remove luci-app-lucevpn >> "$log" 2>&1
				opkg remove lucevpn >> "$log" 2>&1
			}
		fi
		opkg install "$WORK"/*.ipk >> "$log" 2>&1
	fi
	if [ "$(installed_version)" != "$version" ]; then
		tail -n 15 "$log" >&2
		die "安装没有成功，原因见上面。" "the installation did not work; the reason is above."
	fi
	clean
	rm -f /tmp/luci-indexcache* 2>/dev/null
	say "LuceVPN $version 安装好了。" "LuceVPN $version is installed."
	if [ -n "$node" ]; then
		say "正在连回原来的节点…" "Connecting to the node used before…"
		/usr/sbin/lucevpn connect "$node" "$(uci -q get lucevpn.main.protocol)" >/dev/null 2>&1 ||
			say "没有连上，请在页面里再连一次。" "It did not connect; try again on the page."
	fi
	finish
}

# Where to go on.
finish() {
	page="$(ps w 2>/dev/null | grep '[u]httpd.*lucevpn/www' | sed -n 's/.* -p \([0-9.:]*\).*/\1/p' | head -n 1)"
	[ -d /www/luci-static ] && say "打开路由器网页，进入 服务 → LuceVPN（看不到就退出重新登录一次）。" "Open the router's web page and go to Services → LuceVPN (log out and in again if it is missing)."
	[ -n "$page" ] && say "也可以直接打开 http://$page" "Or open http://$page/?lang=en"
	return 0
}

# All of it is read before any of it runs, so a download cut short does nothing.
main "$@"
