# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# The release asset is the fork's committed plugin/ directory (built scripts), named by commit.
FORK_COMMIT="056c6f59c"
MY_P="claude-mem-fork-${FORK_COMMIT}"
# Sources of the tree-sitter grammars the smart_* tools compile on first use (MIT each).
GRAMMARS_P="claude-mem-grammars-$(ver_cut 1-3)"

DESCRIPTION="Claude Code memory plugin, privacy fork with environment-only egress gates"
HOMEPAGE="https://github.com/pwasiewi/claude-mem"
SRC_URI="
	https://github.com/pwasiewi/claude-mem/releases/download/v${PV/_p/-p}/${MY_P}.tar.gz
	tree-sitter? (
		https://github.com/pwasiewi/claude-mem/releases/download/v${PV/_p/-p}/${GRAMMARS_P}.tar.xz
	)
"

S="${WORKDIR}/${MY_P}"

# Apache-2.0: claude-mem; the bundled scripts carry their JavaScript dependencies.
LICENSE="Apache-2.0 BSD ISC MIT"
SLOT="0"
KEYWORDS="-* ~amd64 ~arm64"
IUSE="+tree-sitter"
RESTRICT="mirror"

# node starts the hooks and the MCP server; the worker runs on bun (bun:sqlite).
RDEPEND="
	dev-lang/bun-bin
	net-libs/nodejs
	tree-sitter? ( >=dev-util/tree-sitter-cli-0.26 )
"

src_install() {
	# cp -a keeps the executable bits of plugin/scripts
	dodir /opt/claude-mem
	cp -a plugin FORK.md SOURCE-COMMIT "${ED}/opt/claude-mem/" || die
	dodoc FORK.md NOTICE

	if use tree-sitter; then
		# the parser resolves the grammars as plugin/node_modules/<package>
		cp -a "${WORKDIR}/${GRAMMARS_P}/node_modules" "${ED}/opt/claude-mem/plugin/" || die
	fi
}

pkg_postinst() {
	elog "The runtime is in /opt/claude-mem/plugin. Nothing is switched for any user:"
	elog "hooks in ~/.claude/settings.json and the MCP entry must name that directory"
	elog "(or a link to /opt/claude-mem), and a running worker keeps the old code"
	elog "until it is restarted. Data stays in ~/.claude-mem."
	elog "Nothing leaves the machine unless the process environment says so:"
	elog "CLAUDE_MEM_LOCAL_ALLOW and CLAUDE_MEM_LOCAL_EGRESS_HOSTS, see FORK.md."
	if use tree-sitter; then
		elog "smart_search, smart_outline and smart_unfold compile a grammar with the"
		elog "tree-sitter CLI and the C compiler on first use of a language; the"
		elog "libraries go to ~/.claude-mem/tree-sitter-libs."
	else
		elog "USE=-tree-sitter: smart_search, smart_outline and smart_unfold are unavailable."
	fi
}
