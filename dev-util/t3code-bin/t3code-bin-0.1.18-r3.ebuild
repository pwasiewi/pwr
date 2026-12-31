# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# Based on gentoo-zh dev-util/t3code-bin-0.1.15, bumped to 0.1.18.
# Differences: the setuid sandbox helper is optional (USE=suid), usage data and
# T3 Code's own downloads are off unless the user turns them on.

inherit desktop unpacker xdg

DESCRIPTION="T3 Code - desktop app for Claude Code, Codex and other coding agents"
HOMEPAGE="https://t3.codes https://github.com/pingdotgg/t3code"
SRC_URI="
	amd64? ( https://github.com/pingdotgg/t3code/releases/download/v${PV}/T3-Code-${PV}-amd64.deb )
	arm64? ( https://github.com/pingdotgg/t3code/releases/download/v${PV}/T3-Code-${PV}-arm64.deb )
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
	app-crypt/libsecret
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

QA_PREBUILT="opt/t3code/*"

src_prepare() {
	default
	mv "opt/T3 Code (Beta)" opt/t3code || die

	# musl and foreign builds are never loaded by the glibc Electron.
	local modules=opt/t3code/resources/app.asar.unpacked/node_modules
	rm -r "${modules}"/@koromix/koffi-linux-*/musl_* || die
	rm -rf "${modules}"/@yuuang/ffi-rs-linux-*-musl || die
	use amd64 && { rm -r "${modules}"/node-pty/prebuilds/linux-arm64 || die ; }
	use arm64 && { rm -r "${modules}"/node-pty/prebuilds/linux-x64 || die ; }

	# Portage updates this package; the AppArmor profile names the .deb path.
	rm opt/t3code/resources/{app-update.yml,package-type,apparmor-profile} || die
	use suid || rm opt/t3code/chrome-sandbox || die
	sed -i 's|^Exec=.*|Exec=t3code %U|' usr/share/applications/t3code.desktop || die

	# "Provider update checks" (Settings) starts switched off, and the launcher
	# decides where the managed Codex lookup and the model price table come from:
	# T3 Code's server is a Node process that Chromium's switches do not reach.
	# Every replacement has the same length, so the offsets in the archive stay valid.
	local asar=opt/t3code/resources/app.asar size off env
	local id='[A-Za-z0-9_$]*'
	size=$(stat -c %s ${asar}) || die
	LC_ALL=C sed -i \
		-e "s|\(enableProviderUpdateChecks: ${id}\.pipe(${id}(${id}(\)true)|\1!1  )|g" \
		-e "s|\(enableProviderUpdateChecks:${id}\.pipe(${id}(${id}(\)!0)|\1!1)|g" \
		-e 's|`https://registry\.npmjs\.org\(/@openai/codex/latest`\)|`${process.env.T3_NPM_BASE}\1|g' \
		-e 's|`https://raw\.githubusercontent\.com\(/BerriAI/litellm/\)|`${process.env.T3_PRICE_TABLE_URL}\1|g' \
		-e 's|`https://api\.github\.com\(/repos/BerriAI/litellm/\)|`${process.env.T3_GHUB}\1|g' \
		${asar} || die
	off=$(LC_ALL=C grep -aoE 'enableProviderUpdateChecks: ?[^ ,:]*\(!1 *\)\)\)' ${asar} | wc -l)
	env=$(LC_ALL=C grep -aoE 'process\.env\.T3_(NPM_BASE|PRICE_TABLE_URL|GHUB)\}/' ${asar} | wc -l)
	[[ ${off} -eq 4 && ${env} -eq 3 && $(stat -c %s ${asar}) -eq ${size} ]] ||
		die "T3 Code changed (${off} of 4 defaults, ${env} of 3 URLs): review the no-download patch"
}

src_install() {
	dodir /opt
	cp -a opt/t3code "${ED}"/opt/ || die
	fowners -R root:root /opt/t3code
	# upstream packs resources/server-compile-cache as 0600
	fperms -R a+rX,go-w /opt/t3code
	use suid && fperms 4711 /opt/t3code/chrome-sandbox

	cat > "${T}"/t3code <<-EOF || die
		#!/bin/sh
		export T3CODE_DISABLE_AUTO_UPDATE=true
		# usage data: T3CODE_TELEMETRY_ENABLED=true turns it on
		export T3CODE_TELEMETRY_ENABLED="\${T3CODE_TELEMETRY_ENABLED:-false}"
		# OpenTelemetry traces: T3CODE_OTEL_SDK_DISABLED=false turns them on
		export T3CODE_OTEL_SDK_DISABLED="\${T3CODE_OTEL_SDK_DISABLED:-true}"
		# the same for the Claude Code sessions T3 Code starts
		export DISABLE_TELEMETRY="\${DISABLE_TELEMETRY-1}"
		export DISABLE_ERROR_REPORTING="\${DISABLE_ERROR_REPORTING-1}"
		export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC="\${CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC-1}"
		# No Codex release lookup, model price table or spelling dictionaries behind
		# the user's back; T3CODE_ALLOW_DOWNLOADS=1 lifts this.
		if [ "\${T3CODE_ALLOW_DOWNLOADS:-0}" = 1 ]; then
			export T3_NPM_BASE=https://registry.npmjs.org
			export T3_PRICE_TABLE_URL=https://raw.githubusercontent.com
			export T3_GHUB=https://api.github.com
		else
			export T3_NPM_BASE=https://127.0.0.1:9
			export T3_PRICE_TABLE_URL=https://127.0.0.1:9
			export T3_GHUB=https://127.0.0.1:9
			rules="MAP *.gvt1.com ~NOTFOUND, MAP ingest.t3.codes ~NOTFOUND, MAP *.axiom.co ~NOTFOUND"
			set -- "--host-resolver-rules=\${rules}" "\$@"
		fi
		exec "${EPREFIX}/opt/t3code/t3code" "\$@"
	EOF
	dobin "${T}"/t3code

	# StartupWMClass
	newmenu usr/share/applications/t3code.desktop com.t3tools.T3Code.desktop
	insinto /usr/share/icons
	doins -r usr/share/icons/hicolor
}

pkg_postinst() {
	xdg_pkg_postinst
	elog "T3 Code starts agents with full access by default. To be asked instead, put"
	elog "  {\"defaultRuntimeMode\":\"approval-required\"}"
	elog "into ~/.t3/userdata/settings.json before the first start, or change it in Settings."
	elog "Update checks for the agent programs are off (Settings can turn them on). The launcher"
	elog "also blocks the Codex release lookup, the model price table (the usage page then shows"
	elog "no costs) and spelling dictionaries; T3CODE_ALLOW_DOWNLOADS=1 allows them."
}
