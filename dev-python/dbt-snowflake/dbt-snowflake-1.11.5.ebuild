# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1 pypi

DESCRIPTION="The Snowflake adapter plugin for dbt"
HOMEPAGE="
	https://github.com/dbt-labs/dbt-adapters/tree/main/dbt-snowflake
	https://pypi.org/project/dbt-snowflake/
"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="~amd64"
# functional tests need a Snowflake account, unit tests need dbt-tests-adapter
RESTRICT="test"

# keyring = the connector's secure-local-storage extra (client_store_temporary_credential)
RDEPEND="
	dev-python/agate[${PYTHON_USEDEP}]
	dev-python/certifi[${PYTHON_USEDEP}]
	>=dev-python/dbt-adapters-1.22.6[${PYTHON_USEDEP}]
	<dev-python/dbt-adapters-2[${PYTHON_USEDEP}]
	>=dev-python/dbt-common-1.10[${PYTHON_USEDEP}]
	<dev-python/dbt-common-2[${PYTHON_USEDEP}]
	dev-python/keyring[${PYTHON_USEDEP}]
	>=dev-python/snowflake-connector-python-4.2.0[${PYTHON_USEDEP}]
	<dev-python/snowflake-connector-python-5[${PYTHON_USEDEP}]
	>=dev-util/dbt-core-1.11.6[${PYTHON_USEDEP}]
	<dev-util/dbt-core-2[${PYTHON_USEDEP}]
"

python_prepare_all() {
	# upstream pins certifi<2025.4.26; Gentoo's certifi uses the system CA store
	sed -i -e 's/"certifi<2025.4.26"/"certifi"/' pyproject.toml || die
	distutils-r1_python_prepare_all
}

python_install() {
	distutils-r1_python_install

	# dbt/__init__.py (pkgutil namespace) belongs to dev-util/dbt-core
	local sitedir="${D}$(python_get_sitedir)"
	rm "${sitedir}"/dbt/__init__.py || die
	rm -r "${sitedir}"/dbt/__pycache__ || die
}
