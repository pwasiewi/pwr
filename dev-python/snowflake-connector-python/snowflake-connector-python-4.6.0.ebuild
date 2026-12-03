# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1 pypi

DESCRIPTION="Snowflake Connector for Python"
HOMEPAGE="
	https://github.com/snowflakedb/snowflake-connector-python
	https://pypi.org/project/snowflake-connector-python/
"

# the connector and its vendored nanoarrow + flatcc sources are all Apache-2.0
LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="~amd64"
IUSE="+arrow"
# the sdist ships no tests; upstream's suite needs a live Snowflake account
RESTRICT="test"

RDEPEND="
	>=dev-python/asn1crypto-0.24.0[${PYTHON_USEDEP}]
	<dev-python/asn1crypto-2[${PYTHON_USEDEP}]
	>=dev-python/boto3-1.24[${PYTHON_USEDEP}]
	>=dev-python/botocore-1.24[${PYTHON_USEDEP}]
	dev-python/certifi[${PYTHON_USEDEP}]
	>=dev-python/charset-normalizer-2[${PYTHON_USEDEP}]
	>=dev-python/cryptography-46.0.5[${PYTHON_USEDEP}]
	>=dev-python/filelock-3.5[${PYTHON_USEDEP}]
	>=dev-python/idna-3.7[${PYTHON_USEDEP}]
	dev-python/packaging[${PYTHON_USEDEP}]
	>=dev-python/platformdirs-2.6.0[${PYTHON_USEDEP}]
	>=dev-python/pyjwt-2.10.1[${PYTHON_USEDEP}]
	<dev-python/pyjwt-3[${PYTHON_USEDEP}]
	>=dev-python/pyopenssl-24.0.0[${PYTHON_USEDEP}]
	dev-python/pytz[${PYTHON_USEDEP}]
	>=dev-python/requests-2.32.4[${PYTHON_USEDEP}]
	>=dev-python/sortedcontainers-2.4.0[${PYTHON_USEDEP}]
	dev-python/tomlkit[${PYTHON_USEDEP}]
	>=dev-python/typing-extensions-4.3[${PYTHON_USEDEP}]
"
BDEPEND="
	arrow? ( dev-python/cython[${PYTHON_USEDEP}] )
"

python_prepare_all() {
	# filelock 4.x keeps FileLock, BaseFileLock and Timeout, the only names the connector imports
	sed -i -e 's/filelock>=3.5,<4/filelock>=3.5/' setup.cfg || die
	# the vendored requests warns on every import ("chardet ... doesn't match a supported
	# version") once chardet 6 is installed; it only uses chardet.detect()
	sed -i -e 's/(major, minor, patch) < (6, 0, 0)/(major, minor, patch) < (8, 0, 0)/' \
		src/snowflake/connector/vendored/requests/__init__.py || die
	grep -q '< (8, 0, 0)' src/snowflake/connector/vendored/requests/__init__.py \
		|| die "the chardet bound of the vendored requests moved"
	distutils-r1_python_prepare_all
}

python_compile() {
	# without the nanoarrow iterator the connector falls back to JSON result sets
	# (and logs "Failed to import ArrowResult" on import)
	local -x SNOWFLAKE_DISABLE_COMPILE_ARROW_EXTENSIONS=$(usex arrow false true)
	distutils-r1_python_compile
}
