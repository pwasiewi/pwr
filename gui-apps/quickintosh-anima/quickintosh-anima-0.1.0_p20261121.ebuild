# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	ab_glyph@0.2.32
	ab_glyph_rasterizer@0.1.10
	adler2@2.0.1
	aho-corasick@1.1.5
	anstream@1.0.0
	anstyle-parse@1.0.0
	anstyle-query@1.1.5
	anstyle-wincon@3.0.11
	anstyle@1.0.14
	anyhow@1.0.104
	autocfg@1.5.1
	base64@0.13.1
	bitflags@1.3.2
	bitflags@2.13.2
	bumpalo@3.20.3
	bytemuck@1.25.2
	bytemuck_derive@1.12.1
	byteorder-lite@0.1.0
	byteorder@1.5.0
	cairo-rs@0.21.5
	cairo-sys-rs@0.21.5
	calloop-wayland-source@0.3.0
	calloop-wayland-source@0.4.1
	calloop@0.13.0
	calloop@0.14.5
	cc@1.11.0
	cfg-expr@0.20.7
	cfg-if@1.0.5
	cfg_aliases@0.2.2
	cgl@0.3.2
	clap@4.6.7
	clap_builder@4.6.7
	clap_derive@4.6.7
	clap_lex@1.1.1
	color_quant@1.1.0
	colorchoice@1.0.5
	concurrent-queue@2.5.0
	crc32fast@1.5.4
	crossbeam-utils@0.8.21
	cursor-icon@1.2.0
	defmt-macros@1.2.0
	defmt-parser@1.1.0
	defmt@1.2.0
	dirs-sys@0.5.0
	dirs@6.0.0
	dispatch2@0.3.1
	dlib@0.5.3
	downcast-rs@1.2.1
	env_filter@2.0.0
	env_logger@0.11.11
	equivalent@1.0.3
	errno@0.3.14
	fdeflate@0.3.7
	field-offset@0.3.6
	find-msvc-tools@0.1.15
	flate2@1.1.10
	futures-channel@0.3.32
	futures-core@0.3.32
	futures-executor@0.3.32
	futures-io@0.3.32
	futures-macro@0.3.32
	futures-task@0.3.32
	futures-util@0.3.32
	gdk-pixbuf-sys@0.21.5
	gdk-pixbuf@0.21.5
	gdk4-sys@0.10.3
	gdk4@0.10.3
	gif@0.14.2
	gio-sys@0.21.5
	gio@0.21.5
	gl_generator@0.14.0
	glam@0.34.2
	glib-macros@0.21.5
	glib-sys@0.21.5
	glib@0.21.5
	glow@0.18.0
	gltf-derive@1.4.1
	gltf-json@1.4.1
	gltf@1.4.1
	glutin@0.32.3
	glutin_egl_sys@0.7.1
	glutin_glx_sys@0.6.1
	glutin_wgl_sys@0.6.1
	gobject-sys@0.21.5
	graphene-rs@0.21.5
	graphene-sys@0.21.5
	gsk4-sys@0.10.3
	gsk4@0.10.3
	gtk4-macros@0.10.3
	gtk4-sys@0.10.3
	gtk4@0.10.3
	hashbrown@0.17.1
	heck@0.5.0
	hermit-abi@0.5.3
	image-webp@0.2.4
	image@0.25.10
	indexmap@2.14.2
	inflections@1.1.1
	is_terminal_polyfill@1.70.2
	itoa@1.0.18
	jiff-core@0.1.2
	jiff-static@0.2.39
	jiff@0.2.39
	js-sys@0.3.107
	khronos_api@3.1.0
	lazy_static@1.5.1
	lewton@0.10.2
	libadwaita-sys@0.8.1
	libadwaita@0.8.1
	libc@0.2.191
	libloading@0.8.9
	libredox@0.1.25
	linux-raw-sys@0.12.1
	linux-raw-sys@0.4.15
	log@0.4.35
	memchr@2.8.3
	memmap2@0.8.0
	memmap2@0.9.12
	memoffset@0.9.1
	miniz_oxide@0.8.9
	miniz_oxide@0.9.1
	moxcms@0.8.1
	num-traits@0.2.19
	objc2-app-kit@0.3.2
	objc2-core-foundation@0.3.2
	objc2-encode@4.1.0
	objc2-foundation@0.3.2
	objc2@0.6.5
	ogg@0.8.0
	once_cell@1.21.4
	once_cell_polyfill@1.70.2
	option-ext@0.2.0
	owned_ttf_parser@0.25.1
	pango-sys@0.21.5
	pango@0.21.5
	pin-project-lite@0.2.17
	pkg-config@0.3.34
	png@0.18.1
	polling@3.11.0
	portable-atomic-util@0.2.8
	portable-atomic@1.15.0
	proc-macro-crate@3.5.0
	proc-macro2@1.0.107
	pxfm@0.1.30
	quick-error@2.0.1
	quick-xml@0.41.0
	quote@1.0.47
	raw-window-handle@0.6.2
	redox_users@0.5.3
	regex-automata@0.4.18
	regex-syntax@0.8.11
	regex@1.13.1
	rquickjs-core@0.9.0
	rquickjs-sys@0.9.0
	rquickjs@0.9.0
	rustc_version@0.4.1
	rustix@0.38.44
	rustix@1.1.6
	rustversion@1.0.23
	scoped-tls@1.0.1
	semver@1.0.28
	serde@1.0.229
	serde_core@1.0.229
	serde_derive@1.0.229
	serde_json@1.0.154
	serde_spanned@1.1.2
	shlex@2.0.1
	simd-adler32@0.3.10
	slab@0.4.12
	slotmap@1.1.1
	smallvec@1.16.4
	smithay-client-toolkit@0.19.2
	strsim@0.11.1
	syn@2.0.119
	syn@3.0.9
	system-deps@7.0.8
	target-lexicon@0.13.3
	thiserror-impl@1.0.69
	thiserror-impl@2.0.21
	thiserror@1.0.69
	thiserror@2.0.21
	tinyvec@1.13.3
	toml@0.9.12+spec-1.1.0
	toml@1.1.2+spec-1.1.0
	toml_datetime@0.7.5+spec-1.1.0
	toml_datetime@1.1.1+spec-1.1.0
	toml_edit@0.25.11+spec-1.1.0
	toml_parser@1.1.5+spec-1.1.0
	toml_writer@1.1.3+spec-1.1.0
	tracing-core@0.1.36
	tracing@0.1.44
	ttf-parser@0.25.1
	unicode-ident@1.0.27
	urlencoding@2.1.3
	utf8parse@0.2.2
	version-compare@0.2.1
	version_check@0.9.5
	wasm-bindgen-macro-support@0.2.130
	wasm-bindgen-macro@0.2.130
	wasm-bindgen-shared@0.2.130
	wasm-bindgen@0.2.130
	wayland-backend@0.3.17
	wayland-client@0.31.15
	wayland-csd-frame@0.3.0
	wayland-cursor@0.31.14
	wayland-protocols-wlr@0.3.12
	wayland-protocols@0.32.13
	wayland-scanner@0.31.11
	wayland-sys@0.31.11
	web-sys@0.3.107
	weezl@0.1.12
	windows-link@0.2.1
	windows-sys@0.52.0
	windows-sys@0.59.0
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
	winnow@0.7.15
	winnow@1.0.4
	x11-dl@2.21.0
	xcursor@0.3.11
	xkbcommon@0.7.0
	xkeysym@0.2.1
	xml-rs@0.8.29
	zlib-rs@0.6.8
	zmij@1.0.23
	zune-core@0.5.3
	zune-jpeg@0.5.15
"

RUST_MIN_VER="1.85.0"

inherit cargo

COMMIT="9272f2eb0741017e336aadfc71f819722e874722"

DESCRIPTION="Pinned anima live-wallpaper engine used by the Quickintosh live backdrop"
HOMEPAGE="https://github.com/AkerimC/anima"
SRC_URI="
	https://github.com/AkerimC/anima/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"
S="${WORKDIR}/anima-${COMMIT}"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+="
	Apache-2.0 Apache-2.0-with-LLVM-exceptions BSD ISC MIT MPL-2.0
	Unicode-3.0 ZLIB
"
SLOT="0"
KEYWORDS="~amd64"

RDEPEND="
	dev-libs/wayland
	media-libs/libglvnd
	media-libs/libpulse
	media-video/mpv:=[libmpv]
	x11-libs/libxkbcommon
"
DEPEND="${RDEPEND}"
BDEPEND="virtual/pkgconfig"

QA_FLAGS_IGNORED="usr/bin/quickintosh-anima usr/bin/quickintosh-animad"

src_prepare() {
	# Quickintosh compares the normal-quality scaler, not upstream's fast one
	grep -q '("profile", "fast")' src/render/video.rs || die "mpv profile line moved"
	sed -i 's/("profile", "fast")/("profile", "default")/' src/render/video.rs || die
	default
}

src_compile() {
	cargo_src_compile --package anima --bin anima --bin animad
}

src_install() {
	newbin "$(cargo_target_dir)/anima" quickintosh-anima
	newbin "$(cargo_target_dir)/animad" quickintosh-animad
	dodoc README.md
}
