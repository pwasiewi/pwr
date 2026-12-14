# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

LUA_COMPAT=( lua5-4 lua5-5 )

inherit lua-single quickintosh toolchain-funcs

COMMIT="a5f9cdaccb864db094a6a978498bb77c7e90fc53"

DESCRIPTION="Infinite canvas (pan and zoom) plugin for Hyprland, patched for Quickintosh"
HOMEPAGE="https://github.com/aaronsb/hypr-canvas"
SRC_URI="
	https://github.com/aaronsb/hypr-canvas/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz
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
	quickintosh_unpack modules/hypr-canvas-mode-gated-reset.patch \
		modules/hypr-canvas-057.patch modules/hypr-canvas-monitor-render.patch
}

src_prepare() {
	# order taken from modules/hypr-canvas.nix
	eapply "${QUICKINTOSH_S}/modules/hypr-canvas-mode-gated-reset.patch"
	eapply "${QUICKINTOSH_S}/modules/hypr-canvas-057.patch"
	eapply "${QUICKINTOSH_S}/modules/hypr-canvas-monitor-render.patch"

	# Quickintosh drives the canvas itself: the two function hooks stay off
	local line
	for line in 'm_mouseButtonHook = hookByName("onMouseButton", (void\*)&hkOnMouseButton)' \
		'm_mouseMovedHook  = hookByName("onMouseMoved", (void\*)&hkOnMouseMoved)'; do
		grep -q "${line}" src/canvas.cpp || die "line moved: ${line}"
	done
	sed -i -E 's/(m_mouse(Button|Moved)Hook +)= hookByName\([^;]*\);/\1= nullptr;/' \
		src/canvas.cpp || die

	sed -i -e 's/-std=c++2b/-std=c++26/' -e 's/^CXX = g++$//' \
		-e 's/^CXXFLAGS = -shared -fPIC \(.*\) -O2$/CXXFLAGS += -shared -fPIC \1/' \
		-e 's/\$(INCLUDES) \$(SRC)/$(INCLUDES) $(LDFLAGS) $(SRC)/' Makefile || die

	default
}

src_compile() {
	tc-export CXX
	local -x CXXFLAGS="${CXXFLAGS} $(lua_get_CFLAGS)"
	emake INCLUDES="-I${EPREFIX}/usr/include/hyprland -I${EPREFIX}/usr/include/hyprland/protocols"
}

src_install() {
	exeinto "$(quickintosh_plugindir)"
	doexe hypr-canvas.so
	dodoc README.md
}
