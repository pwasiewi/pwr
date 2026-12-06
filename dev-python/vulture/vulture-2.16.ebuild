# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..15} )

inherit distutils-r1 pypi

DESCRIPTION="Find dead Python code"
HOMEPAGE="
	https://github.com/jendrikseipp/vulture/
	https://pypi.org/project/vulture/
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"
