# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# The release asset is the fork's committed plugin/ directory (built scripts), named by commit.
FORK_COMMIT="056c6f59c"
MY_P="claude-mem-fork-${FORK_COMMIT}"

DESCRIPTION="Claude Code memory plugin, privacy fork with environment-only egress gates"
HOMEPAGE="https://github.com/pwasiewi/claude-mem"
SRC_URI="https://github.com/pwasiewi/claude-mem/releases/download/v${PV/_p/-p}/${MY_P}.tar.gz"

S="${WORKDIR}/${MY_P}"

# Apache-2.0: claude-mem; the bundled scripts carry their JavaScript dependencies.
LICENSE="Apache-2.0 BSD ISC MIT"
SLOT="0"
KEYWORDS="-* ~amd64 ~arm64"
RESTRICT="mirror"

# node starts the hooks and the MCP server; the worker runs on bun (bun:sqlite).
RDEPEND="
	dev-lang/bun-bin
	net-libs/nodejs
"

src_install() {
	# cp -a keeps the executable bits of plugin/scripts
	dodir /opt/claude-mem
	cp -a plugin FORK.md SOURCE-COMMIT "${ED}/opt/claude-mem/" || die
	dodoc FORK.md NOTICE
}

pkg_postinst() {
	elog "The runtime is in /opt/claude-mem/plugin. Nothing is switched for any user:"
	elog "hooks in ~/.claude/settings.json and the MCP entry must name that directory"
	elog "(or a link to /opt/claude-mem), and a running worker keeps the old code"
	elog "until it is restarted. Data stays in ~/.claude-mem."
	elog "Nothing leaves the machine unless the process environment says so:"
	elog "CLAUDE_MEM_LOCAL_ALLOW and CLAUDE_MEM_LOCAL_EGRESS_HOSTS, see FORK.md."
	elog "The tree-sitter tools (smart_search, smart_outline, smart_unfold) need"
	elog "plugin node_modules, which this package does not ship."
}
