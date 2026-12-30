# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit edo optfeature

# package.json "packageManager"; upstream left npm for pnpm after 0.25.3
PNPM_PV="11.24.0"

DESCRIPTION="An open-source AI agent that lives in your terminal (built from source)"
HOMEPAGE="https://github.com/QwenLM/qwen-code"
SRC_URI="
	https://github.com/QwenLM/qwen-code/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
	https://registry.npmjs.org/pnpm/-/pnpm-${PNPM_PV}.tgz
"

# Apache-2.0: qwen-code; MIT/BSD: node_modules inlined by esbuild;
# Unlicense: vendored ripgrep (MIT || Unlicense)
LICENSE="Apache-2.0 MIT BSD Unlicense"
SLOT="0"
KEYWORDS="~amd64 ~arm64"

# network-sandbox: pnpm install fetches ~1900 packages at build time — vendoring
# them in SRC_URI is impractical for a private overlay.
# test: vitest suite needs network and a long runtime.
RESTRICT="network-sandbox test"

# engines.node >= 22 in package.json
RDEPEND="
	>=net-libs/nodejs-22
	!app-misc/qwen-code-bin
"
BDEPEND=">=net-libs/nodejs-22[npm]"

# vendored helpers are prebuilt upstream artifacts
QA_PREBUILT="opt/qwen-code/vendor/* opt/qwen-code/opentui-assets/*"

src_unpack() {
	unpack ${P}.tar.gz
	mkdir "${WORKDIR}"/pnpm || die
	tar -xzf "${DISTDIR}"/pnpm-${PNPM_PV}.tgz -C "${WORKDIR}"/pnpm \
		--strip-components=1 || die
}

src_prepare() {
	default

	# Keep only this platform's vendored helpers (ripgrep, landlock-run,
	# session-scan): copy_bundle_assets.js copies them into dist/vendor/.
	local keep d
	use amd64 && keep=x64-linux
	use arm64 && keep=arm64-linux
	for d in packages/core/vendor/*/*-{linux,darwin,win32}; do
		[[ -d ${d} && ${d##*/} != "${keep}" ]] || continue
		rm -r "${d}" || die
	done

	# The build scripts call "corepack pnpm"; Node.js no longer ships corepack.
	mkdir "${T}"/bin || die
	cat > "${T}"/bin/pnpm <<-EOF || die
		#!/bin/sh
		exec node "${WORKDIR}/pnpm/bin/pnpm.mjs" "\$@"
	EOF
	cat > "${T}"/bin/corepack <<-EOF || die
		#!/bin/sh
		[ "\$1" = pnpm ] || { echo "corepack shim: only pnpm" >&2; exit 1; }
		shift
		exec "${T}/bin/pnpm" "\$@"
	EOF
	chmod +x "${T}"/bin/{pnpm,corepack} || die
}

src_compile() {
	export HOME="${T}"
	export PATH="${T}/bin:${PATH}"
	export npm_config_cache="${T}/npm-cache"
	export npm_config_store_dir="${T}/pnpm-store"
	# do not let pnpm download another version of itself
	export npm_config_manage_package_manager_versions=false

	# Same steps as upstream's release workflow.
	edo pnpm install --frozen-lockfile --ignore-scripts --reporter=append-only
	edo npm run postinstall
	edo npm run generate
	edo npm run build
	edo npm run bundle
}

src_install() {
	local destdir="${ED}/opt/qwen-code"
	dodir /opt/qwen-code
	# cp -a preserves the executable bit on the vendored ripgrep binary
	cp -a dist/. "${destdir}/" || die

	# The upstream release wrapper runs node with --expose-gc; replicate it
	# with the system Node.js runtime.
	cat > "${T}"/qwen <<-EOF || die
		#!/bin/sh
		exec node --expose-gc "${EPREFIX}/opt/qwen-code/cli.js" "\$@"
	EOF
	dobin "${T}"/qwen

	# No usage statistics (Alibaba RUM), telemetry or self-update by default;
	# ~/.qwen/settings.json overrides these.
	insinto /etc/qwen-code
	doins "${FILESDIR}"/system-defaults.json

	dodoc README.md
}

pkg_postinst() {
	optfeature "voice input (batch mode fallback)" media-sound/sox
	elog "Built from source; runs on the system Node.js (no bundled runtime)."
	elog "Local llama-server backend: eval exports from 'aillama env', then:"
	elog "  OPENAI_MODEL=<profile> qwen"
}
