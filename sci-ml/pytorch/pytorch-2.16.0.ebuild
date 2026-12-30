# Copyright 2022-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# Upstream moved to scikit-build-core (PEP 517) — setup.py is a stub and the
# whole tools/setup_helpers machinery (env.py, cmake.py) is gone, taking the
# old develop+sdist packaging flow and the BUILD_DIR sed with it (2026-08-08).
#
# The DIVISION OF LABOUR is unchanged: caffe2-9999 builds and installs ALL
# compiled artifacts (libtorch, torch/_C.*.so, the .pyi stubs, torch/include)
# from its cmake tree in /var/lib/caffe2 — this package ships the pure-python
# half only (torch/, torchgen/, functorch/ + the torchrun/torchfrtrace entry
# points; on the previous flow it installed zero .so files). Hence
# wheel.cmake=false in src_prepare: scikit-build-core packs the three package
# trees upstream lists in [tool.scikit-build.wheel] without ever running
# cmake — nothing rebuilds, nothing writes outside the sandbox, and the old
# dontbuildagain.patch (which cut build_pytorch() out of the big setup.py for
# the same reason) is obsolete.
#
# Requires >=dev-python/scikit-build-core-1.0 (upstream's declared floor: the
# [tool.scikit-build.env] table and dynamic-metadata need it).
DISTUTILS_USE_PEP517=scikit-build-core
PYTHON_COMPAT=( python3_{11..14} )
DISTUTILS_SINGLE_IMPL=1
inherit distutils-r1

DESCRIPTION="Tensors and Dynamic neural networks in Python"
HOMEPAGE="https://pytorch.org/"
# Same archive as sci-ml/caffe2, so both halves are one commit by construction.
SRC_URI="https://github.com/pytorch/${PN}/releases/download/v${PV}/${PN}-v${PV}.tar.gz"
S="${WORKDIR}/${PN}-v${PV}"

LICENSE="BSD"
SLOT="0"
KEYWORDS="~amd64"
RESTRICT="test"

REQUIRED_USE=${PYTHON_REQUIRED_USE}

# ABI lock-step: the python bindings link against the libtorch that caffe2 built
# and cached in /var/lib/caffe2/CMakeCache.txt, hence the exact version.
RDEPEND="
	${PYTHON_DEPS}
	~sci-ml/caffe2-${PV}[${PYTHON_SINGLE_USEDEP}]
	$(python_gen_cond_dep '
		dev-python/sympy[${PYTHON_USEDEP}]
		dev-python/typing-extensions[${PYTHON_USEDEP}]
	')
"
DEPEND="${RDEPEND}
	$(python_gen_cond_dep '
		dev-python/pyyaml[${PYTHON_USEDEP}]
	')
"

# Version-prefixed patches track the latest stable base; if a HEAD bump breaks
# them, refresh the patch (and bump the prefix) — same policy as caffe2-9999.
PATCHES=(
	"${FILESDIR}"/${PN}-2.16.0-cpp-extension-multilib.patch
)

src_prepare() {
	# Packaging-only wheel: the compiled half is caffe2's job (see the
	# header). Written INTO the [tool.scikit-build.wheel] section — a
	# top-level 'wheel.cmake' dotted key would pre-declare the table and
	# TOML forbids the section header re-opening it ("Cannot declare twice").
	sed -e '/^\[tool\.scikit-build\.wheel\]$/a cmake = false' \
		-i pyproject.toml || die
	grep -q '^cmake = false$' pyproject.toml ||
		die "pyproject.toml drifted — could not disable the cmake half of the wheel"

	distutils-r1_src_prepare

	# Replace placeholders added by cpp-extension.patch. Must run AFTER
	# distutils-r1_src_prepare: that is where PATCHES are applied, and before
	# it the placeholder does not exist yet (the literal used to survive).
	sed -e "s|%LIB_DIR%|$(get_libdir)|g" \
		-i torch/utils/cpp_extension.py || die
	grep -q "%LIB_DIR%" torch/utils/cpp_extension.py &&
		die "%LIB_DIR% placeholder survived in cpp_extension.py"
}

python_compile() {
	# Read by the dynamic-metadata version provider (tools/metadata/version)
	local -x PYTORCH_BUILD_VERSION=${PV} PYTORCH_BUILD_NUMBER=0
	distutils-r1_python_compile
}
