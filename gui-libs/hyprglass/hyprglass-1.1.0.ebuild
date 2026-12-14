# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

LUA_COMPAT=( lua5-4 lua5-5 )

inherit lua-single quickintosh toolchain-funcs

COMMIT="85b8a8ed8431d7b6f1ef8dad8ae0470d8ea7f291"

DESCRIPTION="Liquid-glass plugin for Hyprland, patched for the Quickintosh desktop"
HOMEPAGE="https://github.com/hyprnux/hyprglass"
SRC_URI="
	https://github.com/hyprnux/hyprglass/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz
	${QUICKINTOSH_URI}
"
S="${WORKDIR}/${PN}-${COMMIT}"

LICENSE="BSD"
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
DEPEND="
	${COMMON_DEPEND}
	dev-libs/wayland
"
BDEPEND="
	dev-util/wayland-scanner
	virtual/pkgconfig
"

QI_PATCHDIR="modules/quickintosh/compositor"

src_unpack() {
	quickintosh_unpack_others
	quickintosh_unpack "${QI_PATCHDIR}"
}

src_prepare() {
	# order taken from modules/quickintosh/compositor/hyprglass.nix
	local p
	for p in 057-workspace window-animation close-snapshot layer-map dock-live-frame \
		background-order dock-contour edge-padding workspace-warmup workspace-sampling \
		dock-plate-region private-layer-capture status-menu-shape; do
		eapply "${QUICKINTOSH_S}/${QI_PATCHDIR}/hyprglass-${p}.patch"
	done
	cp "${QUICKINTOSH_S}/${QI_PATCHDIR}/window-glass-animation.hpp" \
		src/WindowGlassAnimation.hpp || die

	# Hyprland 0.57 headers need C++26; the plugin starts disabled and the
	# session enables it through its own configuration.
	sed -i -e 's/-std=c++23/-std=c++26/' -e 's/^CXXFLAGS = -fPIC -g -O2/CXXFLAGS += -fPIC/' \
		-e 's/^LDFLAGS = /LDFLAGS += /' Makefile || die
	grep -q 'ConfigKeys::ENABLED, true' src/PluginConfig.cpp || die "ENABLED default moved"
	sed -i 's/ConfigKeys::ENABLED, true/ConfigKeys::ENABLED, false/' src/PluginConfig.cpp || die

	default
}

src_compile() {
	tc-export CC CXX
	# CXXFLAGS/LDFLAGS come from the environment: on the command line they
	# would silence every += of the Makefile
	local -x CXXFLAGS="${CXXFLAGS} $(lua_get_CFLAGS)"
	emake HYPRGLASS_VERSION="${PV}" WAYLAND_SCANNER="$(type -P wayland-scanner)"
}

src_install() {
	exeinto "$(quickintosh_plugindir)"
	doexe hyprglass.so
	dodoc README.md
}
