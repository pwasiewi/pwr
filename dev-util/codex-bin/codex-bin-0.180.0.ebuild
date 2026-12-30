# Copyright 2025-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# Based on gentoo-zh dev-util/codex-bin-0.175.0 (ea869e0dc4), bumped to 0.180.0.
# Differences: installed under /opt with cp -a, because doins drops the
# executable bits and the original restored them for some binaries only
# (codex-exec-server stayed 0644); no ncurses and bubblewrap dependencies, the
# main binaries are static and the package carries its own bwrap and rg.
# Upstream's directory layout is kept as is: codex finds its helpers relative
# to the real path of bin/codex.
# The .tar.gz is used, not the smaller .tar.zst: only the former is listed in
# upstream's codex-package_SHA256SUMS.

MY_PN="${PN%-bin}"
URI_PREFIX="https://github.com/openai/${MY_PN}/releases/download/rust-v${PV}"

DESCRIPTION="Codex CLI - OpenAI's coding agent for the terminal (prebuilt)"
HOMEPAGE="https://github.com/openai/codex"
SRC_URI="
	amd64? (
		${URI_PREFIX}/codex-package-x86_64-unknown-linux-musl.tar.gz
			-> ${P}-amd64.tar.gz
	)
	arm64? (
		${URI_PREFIX}/codex-package-aarch64-unknown-linux-musl.tar.gz
			-> ${P}-arm64.tar.gz
	)
"
S="${WORKDIR}"

LICENSE="
	Apache-2.0 Apache-2.0-with-LLVM-exceptions BSD-2 BSD Boost-1.0
	CC0-1.0 CDLA-Permissive-2.0 ISC LGPL-2+ LGPL-2.1+ MIT MPL-2.0 Unicode-3.0
	ZLIB
"
SLOT="0"
KEYWORDS="-* ~amd64 ~arm64"
RESTRICT="mirror strip"

# dev-util/codex (::stuff and others) builds the same /usr/bin/codex from source.
# Everything but the voice helper is static; that one needs glibc.
RDEPEND="!dev-util/codex"

QA_PREBUILT="opt/codex/*"

src_install() {
	dodir /opt/${MY_PN}
	cp -a bin codex-path codex-resources codex-package.json \
		"${ED}"/opt/${MY_PN}/ || die
	fowners -R root:root /opt/${MY_PN}

	dosym -r /opt/${MY_PN}/bin/${MY_PN} /usr/bin/${MY_PN}

	# System-wide default, a user's ~/.codex/config.toml overrides it.
	insinto /etc/${MY_PN}
	newins "${FILESDIR}"/codex-config.toml config.toml
}
