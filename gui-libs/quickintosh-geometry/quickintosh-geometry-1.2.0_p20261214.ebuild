# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

LUA_COMPAT=( lua5-4 lua5-5 )

inherit lua-single quickintosh toolchain-funcs

DESCRIPTION="Hyprland plugins of the Quickintosh desktop: geometry, capture guard, contour"
HOMEPAGE="https://github.com/Quickintosh/quickintosh"
SRC_URI="${QUICKINTOSH_URI}"
S="${QUICKINTOSH_S}/modules/quickintosh/rendering/geometry"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="~amd64"
IUSE="test"
RESTRICT="!test? ( test )"
REQUIRED_USE="${LUA_REQUIRED_USE}"

COMMON_DEPEND="
	${LUA_DEPS}
	dev-libs/hyprgraphics:=
	dev-libs/hyprlang:=
	dev-libs/wayland
	gui-libs/aquamarine:=
	gui-libs/hyprcursor:=
	gui-libs/hyprutils:=
	>=gui-wm/hyprland-0.57:=[quickintosh,${LUA_SINGLE_USEDEP}]
	x11-libs/libdrm
	x11-libs/pixman
"
RDEPEND="${COMMON_DEPEND}"
DEPEND="${COMMON_DEPEND}"
BDEPEND="virtual/pkgconfig"

# plugin source -> extra link flags (as in rendering/geometry/default.nix)
QI_PLUGINS=(
	"geometry:quickintosh-geometry:"
	"protocol-guard:quickintosh-capture-guard:-ldl"
	"maximize-contour:quickintosh-maximize-contour:"
	"quicklook-order:quickintosh-quicklook-order:"
)

src_unpack() {
	quickintosh_unpack modules/quickintosh/rendering/geometry
}

src_compile() {
	local pc entry src out libs
	pc=$($(tc-getPKG_CONFIG) --cflags hyprland pixman-1 libdrm) || die "pkg-config hyprland failed"
	for entry in "${QI_PLUGINS[@]}"; do
		IFS=: read -r src out libs <<<"${entry}"
		ebegin "Building ${out}.so"
		$(tc-getCXX) -std=c++26 -shared -fPIC ${CXXFLAGS} ${pc} $(lua_get_CFLAGS) \
			${LDFLAGS} "${src}.cpp" ${libs} -o "${out}.so"
		eend $? || die "${out}.so failed"
	done
}

src_test() {
	local t
	for t in focus-restore-policy-test drag-shake-test; do
		$(tc-getCXX) -std=c++23 ${CXXFLAGS} ${LDFLAGS} "${t}.cpp" -o "${t}" || die
		"./${t}" || die "${t} failed"
	done
}

src_install() {
	exeinto "$(quickintosh_plugindir)"
	doexe quickintosh-*.so
}
