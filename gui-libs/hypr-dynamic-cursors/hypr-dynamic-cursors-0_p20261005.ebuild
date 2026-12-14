# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

LUA_COMPAT=( lua5-4 lua5-5 )

inherit lua-single quickintosh toolchain-funcs

COMMIT="2a8d0b735328d874a78ca93b2f201649f712a74a"

DESCRIPTION="Dynamic cursor effects and shake-to-find for Hyprland, patched for Quickintosh"
HOMEPAGE="https://github.com/VirtCode/hypr-dynamic-cursors"
SRC_URI="
	https://github.com/VirtCode/hypr-dynamic-cursors/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz
	${QUICKINTOSH_URI}
"
S="${WORKDIR}/${PN}-${COMMIT}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"
REQUIRED_USE="${LUA_REQUIRED_USE}"

COMMON_DEPEND="
	${LUA_DEPS}
	dev-libs/hyprgraphics:=
	dev-libs/hyprlang:=
	gui-libs/aquamarine:=
	gui-libs/hyprcursor:=
	gui-libs/hyprutils:=
	gui-wm/hyprland:=[quickintosh,${LUA_SINGLE_USEDEP}]
	x11-libs/libdrm
	x11-libs/pixman
"
RDEPEND="${COMMON_DEPEND}"
DEPEND="${COMMON_DEPEND}"
BDEPEND="virtual/pkgconfig"

src_unpack() {
	quickintosh_unpack_others
	quickintosh_unpack modules/quickintosh/cursor/highres.patch
}

src_prepare() {
	eapply "${QUICKINTOSH_S}/modules/quickintosh/cursor/highres.patch"
	# no debug info forced by the Makefile
	sed -i 's/-Wall -fPIC -std=c++26 -g /-Wall -fPIC -std=c++26 /' Makefile || die
	default
}

src_compile() {
	tc-export CXX
	# CXXFLAGS is assigned with := in the Makefile; the supported hook is EXTRA_CXXFLAGS
	emake all EXTRA_CXXFLAGS="${CXXFLAGS} $(lua_get_CFLAGS)"
}

src_install() {
	exeinto "$(quickintosh_plugindir)"
	doexe out/dynamic-cursors.so
	dodoc README.md
}
