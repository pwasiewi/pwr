# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop optfeature unpacker xdg

DESCRIPTION="Orca - workspace for running Claude Code, Codex and other agents in parallel"
HOMEPAGE="https://orca.dev https://github.com/stablyai/orca"
SRC_URI="
	amd64? ( https://github.com/stablyai/orca/releases/download/v${PV}/orca-ide_${PV}_amd64.deb )
	arm64? ( https://github.com/stablyai/orca/releases/download/v${PV}/orca-ide_${PV}_arm64.deb )
"
S="${WORKDIR}"

LICENSE="MIT"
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
	media-libs/vulkan-loader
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

# resources/orcad-template and resources/ripgrep hold builds for other
# platforms on purpose: Orca copies them to the SSH hosts it works on.
QA_PREBUILT="opt/Orca/*"

src_prepare() {
	default
	rm -r opt/Orca/resources/node_modules/@koromix/koffi-linux-*/musl_* || die

	# Portage updates this package; the AppArmor profile is for Debian.
	rm opt/Orca/resources/{app-update.yml,package-type,apparmor-profile} || die
	use suid || rm opt/Orca/chrome-sandbox || die
	sed -i 's|^Exec=.*|Exec=orca-ide-desktop %U|' \
		usr/share/applications/orca-ide.desktop || die
}

src_install() {
	dodir /opt
	cp -a opt/Orca "${ED}"/opt/ || die
	fowners -R root:root /opt/Orca
	fperms -R go-w /opt/Orca
	use suid && fperms 4711 /opt/Orca/chrome-sandbox

	# orca-ide is upstream's command-line tool, as in the .deb; not named
	# "orca", which is the GNOME screen reader. The app has its own launcher.
	local cmd target
	for cmd in orca-ide:resources/bin/orca-ide orca-ide-desktop:orca-ide; do
		target=${cmd#*:} cmd=${cmd%%:*}
		cat > "${T}/${cmd}" <<-EOF || die
			#!/bin/sh
			# usage data: ORCA_TELEMETRY_DISABLED= (empty) turns it on
			export ORCA_TELEMETRY_DISABLED="\${ORCA_TELEMETRY_DISABLED-1}"
			exec "${EPREFIX}/opt/Orca/${target}" "\$@"
		EOF
		dobin "${T}/${cmd}"
	done

	domenu usr/share/applications/orca-ide.desktop
	insinto /usr/share/icons
	doins -r usr/share/icons/hicolor
}

pkg_postinst() {
	xdg_pkg_postinst
	ewarn "By default Orca adds its own hooks to ~/.claude/settings.json and starts agents"
	ewarn "without permission prompts. Both can be changed in its settings; to keep your"
	ewarn "configuration untouched, start it with CLAUDE_CONFIG_DIR and CODEX_HOME set to copies."
	optfeature "letting agents drive desktop applications" \
		"dev-python/pygobject x11-misc/xdotool x11-misc/xclip"
}
