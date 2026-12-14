# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	autocfg@1.5.1
	bitflags@2.13.2
	block-buffer@0.10.4
	byteorder@1.5.0
	bytes@1.12.1
	cc@1.11.1
	cfg-if@1.0.5
	cpufeatures@0.2.17
	crypto-common@0.1.7
	data-encoding@2.11.1
	dbus@0.9.12
	digest@0.10.7
	earshot@1.2.2
	find-msvc-tools@0.1.15
	generic-array@0.14.7
	getrandom@0.2.17
	http@1.5.0
	httparse@1.10.1
	itoa@1.0.18
	libc@0.2.191
	libdbus-sys@0.2.7
	libpulse-binding@2.30.1
	libpulse-sys@1.23.0
	log@0.4.35
	memchr@2.8.3
	num-derive@0.4.2
	num-traits@0.2.19
	once_cell@1.21.4
	pkg-config@0.3.34
	ppv-lite86@0.2.21
	proc-macro2@1.0.107
	quote@1.0.47
	rand@0.8.8
	rand_chacha@0.3.1
	rand_core@0.6.4
	ring@0.17.14
	rmp@0.8.15
	rmpv@1.3.1
	rustls-pki-types@1.15.1
	rustls-webpki@0.103.16
	rustls@0.23.46
	serde@1.0.229
	serde_core@1.0.229
	serde_derive@1.0.229
	serde_json@1.0.154
	sha1@0.10.7
	shlex@2.0.1
	subtle@2.6.1
	syn@2.0.119
	syn@3.0.9
	thiserror-impl@1.0.69
	thiserror@1.0.69
	tungstenite@0.24.0
	typenum@1.20.1
	unicode-ident@1.0.27
	untrusted@0.9.0
	utf-8@0.7.6
	version_check@0.9.5
	wasi@0.11.1+wasi-snapshot-preview1
	webpki-roots@0.26.11
	webpki-roots@1.0.11
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
	winapi@0.3.9
	windows-link@0.2.1
	windows-sys@0.52.0
	windows-sys@0.61.2
	windows-targets@0.52.6
	windows_aarch64_gnullvm@0.52.6
	windows_aarch64_msvc@0.52.6
	windows_i686_gnu@0.52.6
	windows_i686_gnullvm@0.52.6
	windows_i686_msvc@0.52.6
	windows_x86_64_gnu@0.52.6
	windows_x86_64_gnullvm@0.52.6
	windows_x86_64_msvc@0.52.6
	zerocopy-derive@0.8.63
	zerocopy@0.8.63
	zeroize@1.9.1
	zmij@1.0.23
"

inherit cargo quickintosh

COMMIT="19445006164bd7b1aae3b775f52deade131b3f20"

DESCRIPTION="Dynamic Island daemon of the rosa shell, patched for the Quickintosh desktop"
HOMEPAGE="https://github.com/fedyaqq34356/rosa"
SRC_URI="
	https://github.com/fedyaqq34356/rosa/archive/${COMMIT}.tar.gz -> rosa-${PV}.gh.tar.gz
	${QUICKINTOSH_URI}
	${CARGO_CRATE_URIS}
"
S="${WORKDIR}/rosa-${COMMIT}/src/islandd"

LICENSE="GPL-3"
# Dependent crate licenses
LICENSE+=" Apache-2.0 BSD CDLA-Permissive-2.0 ISC MIT Unicode-3.0"
SLOT="0"
KEYWORDS="~amd64"

RDEPEND="
	media-libs/libpulse
	sys-apps/dbus
"
DEPEND="${RDEPEND}"
BDEPEND="virtual/pkgconfig"

QA_FLAGS_IGNORED="usr/bin/islandd"

src_unpack() {
	quickintosh_unpack modules/quickintosh/islandd-downloads.patch
	# cargo_src_unpack would also unpack the 330 MiB Quickintosh archive
	local archives=() f
	for f in ${A}; do
		[[ ${f} == "${QUICKINTOSH_DISTFILE}" ]] || archives+=( "${f}" )
	done
	A="${archives[*]}" cargo_src_unpack
}

src_prepare() {
	eapply "${QUICKINTOSH_S}/modules/quickintosh/islandd-downloads.patch"
	default
}

src_install() {
	cargo_src_install
	# window dispatch helper the island scripts call
	dobin "${WORKDIR}/rosa-${COMMIT}/bin/hyprdo"
}
