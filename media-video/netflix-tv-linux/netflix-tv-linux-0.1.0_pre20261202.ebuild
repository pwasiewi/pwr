# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{13..15} )

inherit python-single-r1 toolchain-funcs

MY_COMMIT="78948ef343088f30c5bdd6f1f067db2dbf6ea5b0"

DESCRIPTION="Unofficial Netflix TV interface runtime with a native renderer"
HOMEPAGE="https://github.com/SteamDeckConsoleAPPS/Netflix-TV-Linux"
SRC_URI="https://github.com/SteamDeckConsoleAPPS/Netflix-TV-Linux/archive/${MY_COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Netflix-TV-Linux-${MY_COMMIT}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="-* ~amd64"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"

# The Netflix scripts and the Widevine library are not part of this package:
# 'netflix-tv setup' fetches them into the user's home, after asking.
RDEPEND="
	${PYTHON_DEPS}
	$(python_gen_cond_dep 'dev-python/pillow[truetype,${PYTHON_USEDEP}]')
	app-misc/ca-certificates
	media-libs/fontconfig
	media-libs/libglvnd
	media-libs/libsdl2[gles2,video]
	media-video/ffmpeg
	>=net-libs/nodejs-22
	net-misc/curl
"
DEPEND="
	media-libs/libglvnd
	media-libs/libsdl2
"
BDEPEND="
	>=net-libs/nodejs-22
	virtual/pkgconfig
"

src_prepare() {
	default

	# The launcher refuses helpers and assets its user does not own; a package
	# installs them as root, so accept that owner as well.
	local f=src/core/compatibility-launch.cjs
	grep -qF '(process.getuid && stat.uid !== process.getuid())' "${f}" \
		|| die "owner check in ${f} changed"
	sed -i 's/(process.getuid && stat.uid !== process.getuid())/(process.getuid \&\& stat.uid !== process.getuid() \&\& stat.uid !== 0)/' \
		"${f}" || die

	# The text helper is started as 'python3'; use the interpreter pillow is built for.
	f=src/runtime/host.cjs
	[[ $(grep -o "'python3'" "${f}" | wc -l) -eq 3 ]] || die "python3 calls in ${f} changed"
	sed -i "s|'python3'|'${EPREFIX}/usr/bin/${EPYTHON}'|g" "${f}" || die
}

src_compile() {
	local PKG_CONFIG=$(tc-getPKG_CONFIG)
	mkdir -p build/native || die
	set -- $(tc-getCC) ${CFLAGS} ${CPPFLAGS} -pthread $(${PKG_CONFIG} --cflags sdl2 glesv2) \
		${LDFLAGS} -o build/native/scene_viewer src/native/scene_viewer.c \
		$(${PKG_CONFIG} --libs sdl2 glesv2) -lm
	echo "$@"; "$@" || die "scene_viewer build failed"
	set -- $(tc-getCXX) -std=c++17 ${CXXFLAGS} ${CPPFLAGS} -Wno-attributes -pthread \
		${LDFLAGS} -o build/native/cdmhost src/native/cdmhost.cpp -ldl
	echo "$@"; "$@" || die "cdmhost build failed"
}

src_test() {
	node scripts/check.mjs || die
	node --test test/*.test.cjs || die
}

src_install() {
	local dest=/usr/lib/${PN}

	insinto ${dest}
	doins -r src config package.json
	insinto ${dest}/assets
	doins -r assets/probe
	insinto ${dest}/packaging
	doins packaging/bootstrap-assets.cjs packaging/bootstrap-manifest.json
	doins -r packaging/trust
	insinto ${dest}/scripts
	doins scripts/playback-status.mjs

	exeinto ${dest}/native
	doexe build/native/scene_viewer build/native/cdmhost

	exeinto ${dest}
	newexe "${FILESDIR}"/netflix-tv.cjs netflix-tv.cjs
	dosym ../lib/${PN}/netflix-tv.cjs /usr/bin/netflix-tv

	dodoc README.md CHANGELOG.md docs/*.md
}

pkg_postinst() {
	elog "Run 'netflix-tv setup' once as your user: it downloads the TV interface"
	elog "scripts from Netflix and takes the Widevine library from an installed"
	elog "Chrome/Chromium/Brave (or downloads it from Google) into"
	elog "~/.local/share/netflix-tv. Then start it with 'netflix-tv'."
	elog "This is an unofficial development preview; it signs in to your Netflix"
	elog "account as a TV device and is not supported by Netflix."
}
