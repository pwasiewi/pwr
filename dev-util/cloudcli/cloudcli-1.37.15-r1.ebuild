# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

inherit edo optfeature python-any-r1

DESCRIPTION="CloudCLI (Claude Code UI) - self-hosted web UI for Claude Code, Codex, OpenCode"
HOMEPAGE="https://github.com/siteboon/claudecodeui"
# The npm tarball carries the built web client and server but no lockfile, so
# that comes from the matching git tag.
SRC_URI="
	https://registry.npmjs.org/@cloudcli-ai/cloudcli/-/${P}.tgz
	https://raw.githubusercontent.com/siteboon/claudecodeui/v${PV}/package-lock.json
		-> ${P}-package-lock.json
"
S="${WORKDIR}/package"

LICENSE="AGPL-3 Apache-2.0 BSD BSD-2 ISC MIT"
SLOT="0"
KEYWORDS="-* ~amd64 ~arm64"
# network-sandbox: npm ci fetches the locked dependencies at build time.
RESTRICT="mirror network-sandbox strip test"

# The npm copies of the claude and codex binaries (700 MB) are not installed;
# CloudCLI runs the ones in PATH.
RDEPEND="
	dev-util/claude-code
	dev-util/codex-bin
	dev-vcs/git
	>=net-libs/nodejs-22:=
	sys-apps/ripgrep
"
# node-gyp needs Python
BDEPEND="
	${PYTHON_DEPS}
	>=net-libs/nodejs-22[npm]
"

QA_PREBUILT="opt/cloudcli/node_modules/*"

src_unpack() {
	unpack ${P}.tgz
	cp "${DISTDIR}"/${P}-package-lock.json "${S}"/package-lock.json || die
}

src_prepare() {
	default
	# Some entries point at a mirror; same files, the lockfile has the hashes.
	sed -i 's|https://registry.npmmirror.com/|https://registry.npmjs.org/|' \
		package-lock.json || die
}

src_compile() {
	export HOME="${T}"
	export npm_config_cache="${T}/npm-cache"
	# headers of the system Node.js instead of a download
	export npm_config_nodedir="${EPREFIX}/usr"

	edo npm ci --omit=dev --ignore-scripts --no-audit --no-fund
	# the only two addons without a usable prebuilt binary in the package
	edo npm rebuild --build-from-source better-sqlite3 node-pty
}

src_install() {
	local m=node_modules
	rm -r ${m}/@openai/codex-linux-* ${m}/@anthropic-ai/claude-agent-sdk-linux-* || die
	find ${m} -maxdepth 2 -type d -name "*-linux-*-musl" -exec rm -r {} + || die
	rm -rf ${m}/bcrypt/prebuilds/{darwin,win32}-* \
		${m}/node-pty/prebuilds ${m}/{better-sqlite3,node-pty}/build/Release/obj* || die
	mkdir -p ${m}/@vscode/ripgrep/bin || die
	ln -s "${EPREFIX}"/usr/bin/rg ${m}/@vscode/ripgrep/bin/rg || die

	# Every start asks the npm registry for a newer version; updates come from
	# Portage. The caller treats an error as "could not check".
	local cli=dist-server/server/modules/cli/cli.module.js
	sed -i "s|return execSync('npm show @cloudcli-ai/cloudcli version'.*|throw new Error('updates come from Portage');|" \
		${cli} || die
	grep -q "updates come from Portage" ${cli} || die "npm version check not found"

	dodir /opt/cloudcli
	cp -a dist dist-server node_modules package.json public server shared scripts \
		"${ED}"/opt/cloudcli/ || die
	fowners -R root:root /opt/cloudcli

	cat > "${T}"/cloudcli <<-EOF || die
		#!/bin/sh
		# Upstream listens on every interface; HOST=0.0.0.0 brings that back.
		export HOST="\${HOST:-127.0.0.1}"
		exec node "${EPREFIX}/opt/cloudcli/dist-server/server/modules/cli/cli.js" "\$@"
	EOF
	dobin "${T}"/cloudcli
	dodoc README.md
}

pkg_postinst() {
	elog "Run 'cloudcli' as your user and open http://localhost:3001"
	elog "It listens on localhost only; HOST=0.0.0.0 opens it to the network."
	elog "Update it with Portage, not with 'cloudcli update'."
	optfeature "OpenCode sessions" dev-util/opencode-bin
}
