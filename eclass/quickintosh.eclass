# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

# @ECLASS: quickintosh.eclass
# @MAINTAINER:
# pwr overlay
# @SUPPORTED_EAPIS: 8
# @BLURB: one shared pin of the Quickintosh source tree for every package built from it
# @DESCRIPTION:
# Quickintosh (https://github.com/Quickintosh/quickintosh) is an integrator: its
# repository carries the patches for the Hyprland plugins it loads, the sources of
# its own plugins and the scripts that assemble the shell.  Every package built
# from that tree must use the same commit, so the pin lives here.
#
# The archive is large (about 330 MiB), therefore ebuilds unpack only the
# directories they need with quickintosh_unpack.

case ${EAPI} in
	8) ;;
	*) die "${ECLASS}: EAPI ${EAPI:-0} not supported" ;;
esac

if [[ -z ${_QUICKINTOSH_ECLASS} ]]; then
_QUICKINTOSH_ECLASS=1

# @ECLASS_VARIABLE: QUICKINTOSH_COMMIT
# @DESCRIPTION:
# Commit of Quickintosh/quickintosh all packages are built from.
QUICKINTOSH_COMMIT="58ddef16c025f97bd7b766363227710e4e68c0a0"

# @ECLASS_VARIABLE: QUICKINTOSH_PV
# @DESCRIPTION:
# Snapshot version that names the shared distfile.
QUICKINTOSH_PV="0_p20261214"

# @ECLASS_VARIABLE: QUICKINTOSH_DISTFILE
# @DESCRIPTION:
# Name of the shared distfile.
QUICKINTOSH_DISTFILE="quickintosh-${QUICKINTOSH_PV}.gh.tar.gz"

# @ECLASS_VARIABLE: QUICKINTOSH_URI
# @DESCRIPTION:
# SRC_URI entry of the shared distfile; ebuilds append it to SRC_URI.
QUICKINTOSH_URI="https://github.com/Quickintosh/quickintosh/archive/${QUICKINTOSH_COMMIT}.tar.gz -> ${QUICKINTOSH_DISTFILE}"

# @ECLASS_VARIABLE: QUICKINTOSH_S
# @DESCRIPTION:
# Where quickintosh_unpack puts the tree.
QUICKINTOSH_S="${WORKDIR}/quickintosh-${QUICKINTOSH_COMMIT}"

# @FUNCTION: quickintosh_unpack
# @USAGE: <path in the tree>...
# @DESCRIPTION:
# Unpack the named files or directories of the Quickintosh tree into
# QUICKINTOSH_S.  Paths are relative to the repository root.
quickintosh_unpack() {
	debug-print-function ${FUNCNAME} "$@"

	[[ ${#} -gt 0 ]] || die "${FUNCNAME}: no path given"
	local members=() p
	for p in "$@"; do
		members+=( "quickintosh-${QUICKINTOSH_COMMIT}/${p}" )
	done
	einfo "Unpacking ${#members[@]} path(s) of ${QUICKINTOSH_DISTFILE}"
	tar -xzf "${DISTDIR}/${QUICKINTOSH_DISTFILE}" -C "${WORKDIR}" "${members[@]}" ||
		die "unpacking ${QUICKINTOSH_DISTFILE} failed"
}

# @FUNCTION: quickintosh_unpack_others
# @DESCRIPTION:
# Unpack every distfile of the ebuild except the shared Quickintosh archive.
quickintosh_unpack_others() {
	debug-print-function ${FUNCNAME} "$@"

	local f
	for f in ${A}; do
		[[ ${f} == "${QUICKINTOSH_DISTFILE}" ]] || unpack "${f}"
	done
}

# @FUNCTION: quickintosh_plugindir
# @DESCRIPTION:
# Directory, relative to the root, where the Hyprland plugins of the Quickintosh
# session are installed.  They carry Quickintosh patches, so they stay out of
# the directory stock plugin builds use.
quickintosh_plugindir() {
	echo "/usr/$(get_libdir)/quickintosh"
}

fi
