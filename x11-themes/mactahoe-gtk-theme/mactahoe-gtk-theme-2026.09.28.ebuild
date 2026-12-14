# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="1e45e19f510edb8cde18fa84d6cd5319f60b086b"

DESCRIPTION="MacTahoe GTK themes (macOS Tahoe look) for GTK 3/4 and GNOME Shell"
HOMEPAGE="https://github.com/vinceliuice/MacTahoe-gtk-theme"
SRC_URI="https://github.com/vinceliuice/MacTahoe-gtk-theme/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/MacTahoe-gtk-theme-${COMMIT}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"

BDEPEND="
	dev-lang/sassc
	dev-libs/glib:2
	dev-libs/libxml2
	sys-apps/which
"

src_prepare() {
	# install.sh is written for a user's home: no passwd lookup, no sudo,
	# no questions, errors on the terminal (as modules/quickintosh/tahoe-theme.nix)
	local f=libs/lib-core.sh pat
	for pat in 'MY_HOME=$(getent passwd "${MY_USERNAME}" | cut -d: -f6)' \
		'SUDO_BIN="$(command -v sudo)"' 'silent_mode="false"' \
		'exec 2> "${MACTAHOE_TMP_DIR}/error_log.txt"'; do
		grep -qF "${pat}" "${f}" || die "${f}: line moved: ${pat}"
	done
	sed -i \
		-e 's|MY_HOME=$(getent passwd "${MY_USERNAME}" \| cut -d: -f6)|MY_HOME="$HOME"|' \
		-e 's|SUDO_BIN="$(command -v sudo)"|SUDO_BIN=""|' \
		-e 's|silent_mode="false"|silent_mode="true"|' \
		-e 's|exec 2> "${MACTAHOE_TMP_DIR}/error_log.txt"|:|' "${f}" || die
	default
}

src_compile() { :; }

src_install() {
	local -x HOME="${T}/home"
	mkdir -p "${HOME}" "${ED}/usr/share/themes" || die
	# -o normal: opaque windows, -b: with the blur variant (Quickintosh settings)
	bash install.sh -d "${ED}/usr/share/themes" -o normal -b || die "install.sh failed"
	[[ -d ${ED}/usr/share/themes/MacTahoe-Dark ]] || die "MacTahoe-Dark was not installed"
	dodoc README.md
}
