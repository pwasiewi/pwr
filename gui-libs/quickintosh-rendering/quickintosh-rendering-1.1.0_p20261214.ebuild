# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake quickintosh

DESCRIPTION="QML module Quickintosh.Render: frame pacer and video relay for Quickintosh"
HOMEPAGE="https://github.com/Quickintosh/quickintosh"
SRC_URI="${QUICKINTOSH_URI}"
S="${QUICKINTOSH_S}/modules/quickintosh/rendering/native"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="~amd64"
IUSE="test"
RESTRICT="!test? ( test )"

RDEPEND="
	dev-qt/qtbase:6=[gui,network]
	dev-qt/qtdeclarative:6=
	dev-qt/qtmultimedia:6=
"
DEPEND="${RDEPEND}"

src_unpack() {
	quickintosh_unpack modules/quickintosh/rendering/native
}

src_prepare() {
	# upstream installs into the Nix layout lib/qt-6/qml
	grep -q 'DESTINATION lib/qt-6/qml/Quickintosh/Render' CMakeLists.txt ||
		die "install destination moved"
	sed -i "s|DESTINATION lib/qt-6/qml/Quickintosh/Render|DESTINATION $(get_libdir)/qt6/qml/Quickintosh/Render|" \
		CMakeLists.txt || die
	cmake_src_prepare
}

src_configure() {
	local mycmakeargs=( -DBUILD_TESTING=$(usex test) )
	cmake_src_configure
}

src_test() {
	local -x QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
	local -x QT_FFMPEG_DECODING_HW_DEVICE_TYPES=""
	cmake_src_test
}
