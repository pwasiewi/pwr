# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

inherit desktop flag-o-matic meson python-single-r1 quickintosh toolchain-funcs xdg

NAUTILUS_P="nautilus-${PV}"

DESCRIPTION="Finder of the Quickintosh desktop: a patched Nautilus in a private prefix"
HOMEPAGE="https://github.com/Quickintosh/quickintosh https://apps.gnome.org/Nautilus/"
SRC_URI="
	mirror://gnome/sources/nautilus/$(ver_cut 1)/${NAUTILUS_P}.tar.xz
	${QUICKINTOSH_URI}
"
S="${WORKDIR}/${NAUTILUS_P}"

LICENSE="GPL-3+ LGPL-2.1+"
SLOT="0"
KEYWORDS="~amd64"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"

# The dependencies of gnome-base/nautilus without cloud providers, SELinux,
# introspection and the previewer (the shell has its own Quick Look).
DEPEND="
	>=app-arch/gnome-autoar-0.4.4
	>=app-misc/tinysparql-3.8:3
	>=dev-libs/glib-2.84.0:2
	>=dev-libs/icu-56:=
	>=dev-libs/libportal-0.7:=[gtk]
	dev-libs/wayland
	>=gnome-base/gnome-desktop-43:4=
	>=gnome-base/gsettings-desktop-schemas-42
	>=gui-libs/gtk-4.20.0:4[X,wayland]
	>=gui-libs/libadwaita-1.8_alpha:1
	media-libs/gexiv2:0.16/4
	media-libs/glycin:2[gtk]
	media-libs/gst-plugins-base:1.0
	media-libs/gstreamer:1.0
	>=x11-libs/pango-1.28.3
"
RDEPEND="
	${DEPEND}
	${PYTHON_DEPS}
	$(python_gen_cond_dep 'dev-python/pygobject[${PYTHON_USEDEP}]')
	>=app-misc/localsearch-3.0:3=
	>=gnome-base/gvfs-1.14
	gui-wm/hyprland
"
BDEPEND="
	${PYTHON_DEPS}
	>=dev-util/blueprint-compiler-0.19.0
	>=dev-util/gdbus-codegen-2.80.5-r1
	dev-util/glib-utils
	dev-util/wayland-scanner
	>=sys-devel/gettext-0.19.8
	virtual/pkgconfig
"

# Everything of Nautilus goes below this prefix, so gnome-base/nautilus can be
# installed next to it and no D-Bus service, desktop file or schema of this
# build is seen by the rest of the system.
FINDER_PREFIX="/usr/lib/quickintosh-finder"
QI_MOD="modules/quickintosh"

src_unpack() {
	unpack "${NAUTILUS_P}.tar.xz"
	quickintosh_unpack \
		"${QI_MOD}/finder" \
		"${QI_MOD}/file-menu/finder.py" \
		"${QI_MOD}/file-menu/finder.inc" \
		"${QI_MOD}/file-menu/actions.py" \
		"${QI_MOD}/island-shelf/install_finder_services.py" \
		"${QI_MOD}/island-shelf/finder_service.py"
}

src_prepare() {
	local q="${QUICKINTOSH_S}/${QI_MOD}" p
	# modules/rice.nix, finderNautilus: patches in this order, then the sources
	for p in local-drag-move recent-trash locale-native favorites; do
		eapply "${q}/finder/${p}.patch"
	done
	cp "${q}"/finder/locale-native.{c,h} "${q}"/finder/locale-{window,slot,view,query}.inc src/ || die
	"${EPYTHON}" "${q}/file-menu/finder.py" || die "file-menu/finder.py failed"
	grep -q 'qi_file_action' src/nautilus-files-view.c || die "the file-menu actions were not added"

	default
	xdg_environment_reset

	sed -e '/-Werror=/d' -i meson.build || die
}

src_configure() {
	# the binary finds its own libnautilus-extension without LD_LIBRARY_PATH
	append-ldflags "-Wl,-rpath,${EPREFIX}${FINDER_PREFIX}/$(get_libdir)"

	local emesonargs=(
		--prefix="${EPREFIX}${FINDER_PREFIX}"
		-Ddocs=false
		-Dextensions=true
		-Dintrospection=false
		-Dselinux=disabled
		-Dcloudproviders=disabled
		-Dtests=none
	)
	meson_src_configure
}

src_compile() {
	meson_src_compile

	# modules/rice.nix, finderThemeLive
	local q="${QUICKINTOSH_S}/${QI_MOD}/finder"
	$(tc-getCC) ${CFLAGS} -shared -fPIC -Wall -Wextra \
		"${q}/theme-live.c" "${q}/focus-input.c" -o "${T}/theme-live.so" \
		$($(tc-getPKG_CONFIG) --cflags --libs gtk4) -ldl ${LDFLAGS} || die "theme-live.so failed"
}

src_install() {
	meson_src_install

	local q="${QUICKINTOSH_S}/${QI_MOD}"
	local prefix="${ED}${FINDER_PREFIX}"
	local data="${FINDER_PREFIX}/share/quickintosh-finder"

	# the private schema directory the launcher points GSettings at
	glib-compile-schemas "${prefix}/share/glib-2.0/schemas" || die

	exeinto "${FINDER_PREFIX}/$(get_libdir)"
	doexe "${T}/theme-live.so"

	insinto "${data}"
	# Not under its own name: Python puts the script's directory first on sys.path, so a
	# locale.py there shadows the standard module for every script of this directory
	# (upstream runs it from a store path with a hash in the file name).
	newins "${q}/finder/locale.py" finder-locale.py
	doins "${q}/finder/window_control.py" \
		"${q}/file-menu/actions.py" \
		"${q}/island-shelf/install_finder_services.py" \
		"${q}/island-shelf/finder_service.py"

	# modules/rice.nix, finderUi: the three templates of the built binary, patched
	local ui
	for ui in window history-controls toolbar; do
		gresource extract "${prefix}/bin/nautilus" \
			"/org/gnome/nautilus/ui/nautilus-${ui}.ui" > "${T}/${ui}-original.ui" ||
			die "nautilus-${ui}.ui is not in the binary"
	done
	"${EPYTHON}" "${q}/finder/overlay.py" \
		"${T}/window-original.ui" "${T}/ui/nautilus-window.ui" \
		"${T}/history-controls-original.ui" "${T}/ui/nautilus-history-controls.ui" \
		"${T}/toolbar-original.ui" "${T}/ui/nautilus-toolbar.ui" || die "overlay.py failed"
	insinto "${data}/ui"
	doins "${T}"/ui/*.ui

	local python="${EPREFIX}/usr/bin/${EPYTHON}" libexec="${FINDER_PREFIX}/libexec/quickintosh-finder"
	# modules/rice.nix: fileActions, finderWindowControl
	cat > "${T}/file-actions" <<-EOT || die
		#!/bin/sh
		exec ${python} ${EPREFIX}${data}/actions.py "\$@"
	EOT
	cat > "${T}/quickintosh-finder-control" <<-EOT || die
		#!/bin/sh
		export QUICKINTOSH_HYPRCTL="${EPREFIX}/usr/bin/hyprctl"
		exec ${python} ${EPREFIX}${data}/window_control.py "\$@"
	EOT
	exeinto "${libexec}"
	doexe "${T}/file-actions" "${T}/quickintosh-finder-control"

	# modules/rice.nix, finder. Left out: the theme and icon store paths (both are
	# in /usr/share here) and GIO_EXTRA_MODULES (gvfs is in the default module dir).
	cat > "${T}/quickintosh-finder" <<-EOT || die
		#!/bin/bash
		${python} ${EPREFIX}${data}/install_finder_services.py ${python} ${EPREFIX}${data}/finder_service.py
		export PATH="${EPREFIX}${FINDER_PREFIX}/bin:\${PATH}"
		export GSETTINGS_SCHEMA_DIR="${EPREFIX}${FINDER_PREFIX}/share/glib-2.0/schemas\${GSETTINGS_SCHEMA_DIR:+:\${GSETTINGS_SCHEMA_DIR}}"
		export LD_PRELOAD="${EPREFIX}${FINDER_PREFIX}/$(get_libdir)/theme-live.so\${LD_PRELOAD:+:\${LD_PRELOAD}}"
		export QUICKINTOSH_FILE_ACTIONS="${EPREFIX}${libexec}/file-actions"
		export QUICKINTOSH_FINDER_CONTROL="${EPREFIX}${libexec}/quickintosh-finder-control"
		export QUICKINTOSH_FINDER_PYTHON="${python}"
		export QUICKINTOSH_FINDER_LOCALE_HELPER="${EPREFIX}${data}/finder-locale.py"
		export QUICKINTOSH_FINDER_RESTART_COMMAND="\$0"
		export QUICKINTOSH_FINDER_LOCALE_ARCHIVE="${EPREFIX}/usr/lib/locale/locale-archive"
		# GTK 4.22 can keep stale path-bar glyphs under the compositor's glass
		# renderer: repaint scheduled frames in full. theme-live restores the
		# inherited value, so programs opened from Finder do not get the flag.
		export QUICKINTOSH_FINDER_PARENT_GSK_DEBUG="\${GSK_DEBUG-}"
		export GSK_DEBUG="\${GSK_DEBUG:+\${GSK_DEBUG},}full-redraw"
		export G_RESOURCE_OVERLAYS="/org/gnome/nautilus/ui=${EPREFIX}${data}/ui\${G_RESOURCE_OVERLAYS:+:\${G_RESOURCE_OVERLAYS}}"
		if [[ \${1:-} == --gapplication-service ]]; then
			exec ${python} ${EPREFIX}${data}/finder-locale.py -- nautilus "\$@"
		fi
		exec ${python} ${EPREFIX}${data}/finder-locale.py -- nautilus --new-window "\$@"
	EOT
	dobin "${T}/quickintosh-finder"

	# No MimeType line (upstream claims inode/directory): the entry must not
	# compete with the file manager the user chose for other sessions.
	cat > "${T}/quickintosh-finder.desktop" <<-EOT || die
		[Desktop Entry]
		Type=Application
		Name=Finder
		GenericName=Quickintosh File Manager
		Exec=quickintosh-finder %U
		Icon=system-file-manager
		Categories=System;FileManager;
		NoDisplay=true
	EOT
	domenu "${T}/quickintosh-finder.desktop"
}
