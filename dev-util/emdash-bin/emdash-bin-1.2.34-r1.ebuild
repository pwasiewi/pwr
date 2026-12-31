# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop unpacker xdg

DESCRIPTION="Emdash Classic - run coding agents in parallel, each in its own git worktree"
HOMEPAGE="https://emdash.com https://github.com/generalaction/emdash"
SRC_URI="
	amd64? (
		https://github.com/generalaction/emdash/releases/download/v${PV}/emdash-amd64.deb
			-> ${P}-amd64.deb
	)
	arm64? (
		https://github.com/generalaction/emdash/releases/download/v${PV}/emdash-arm64.deb
			-> ${P}-arm64.deb
	)
"
S="${WORKDIR}"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="-* ~amd64 ~arm64"
# The namespace sandbox is used when the kernel allows unprivileged user
# namespaces; USE=suid is only for kernels that do not.
IUSE="suid"
RESTRICT="mirror strip"

RDEPEND="
	app-accessibility/at-spi2-core:2
	dev-libs/expat
	dev-libs/glib:2
	dev-libs/nspr
	dev-libs/nss
	dev-vcs/git
	media-libs/alsa-lib
	media-libs/mesa[gbm(+)]
	net-misc/openssh
	net-print/cups
	sys-apps/dbus
	virtual/libudev:=
	x11-libs/cairo
	x11-libs/gtk+:3
	x11-libs/libX11
	x11-libs/libXcomposite
	x11-libs/libXdamage
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libXrandr
	x11-libs/libxcb
	x11-libs/libxkbcommon
	x11-libs/pango
	x11-misc/xdg-utils
"

QA_PREBUILT="opt/Emdash/*"

src_prepare() {
	default
	local modules=opt/Emdash/resources/app.asar.unpacked/node_modules
	rm "${modules}"/better-sqlite3/prebuilds/linuxmusl-*.node || die
	if use amd64; then
		rm -r "${modules}"/better-sqlite3/prebuilds/linux-arm64.node \
			"${modules}"/node-pty/prebuilds/linux-arm64 || die
	else
		rm -r "${modules}"/better-sqlite3/prebuilds/linux-x64.node \
			"${modules}"/node-pty/prebuilds/linux-x64 || die
	fi

	# Portage updates this package; the AppArmor profile is for Debian.
	rm opt/Emdash/resources/{app-update.yml,package-type,apparmor-profile} || die
	use suid || rm opt/Emdash/chrome-sandbox || die
	sed -i 's|^Exec=.*|Exec=emdash %U|' usr/share/applications/Emdash.desktop || die
}

src_install() {
	dodir /opt
	cp -a opt/Emdash "${ED}"/opt/ || die
	fowners -R root:root /opt/Emdash
	use suid && fperms 4711 /opt/Emdash/chrome-sandbox

	cat > "${T}"/emdash <<-EOF || die
		#!/bin/sh
		# usage data: TELEMETRY_ENABLED=true turns it on
		export TELEMETRY_ENABLED="\${TELEMETRY_ENABLED:-false}"
		# No usage hosts and no spelling dictionaries from Google;
		# EMDASH_ALLOW_DOWNLOADS=1 lifts this.
		if [ "\${EMDASH_ALLOW_DOWNLOADS:-0}" != 1 ]; then
			set -- "--host-resolver-rules=MAP *.gvt1.com ~NOTFOUND, MAP *.posthog.com ~NOTFOUND" "\$@"
		fi
		exec "${EPREFIX}/opt/Emdash/Emdash" "\$@"
	EOF
	dobin "${T}"/emdash

	domenu usr/share/applications/Emdash.desktop
	insinto /usr/share/icons
	doins -r usr/share/icons/hicolor
}

pkg_postinst() {
	xdg_pkg_postinst
	ewarn "Emdash adds its own hooks to ~/.claude/settings.json and ~/.codex/config.toml"
	ewarn "when you start agent tasks. To keep your configuration untouched, start it with"
	ewarn "CLAUDE_CONFIG_DIR and CODEX_HOME set to copies."
}
