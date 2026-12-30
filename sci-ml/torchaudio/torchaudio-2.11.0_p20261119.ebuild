# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )
DISTUTILS_SINGLE_IMPL=1
DISTUTILS_USE_PEP517=setuptools
DISTUTILS_EXT=1
inherit distutils-r1 multiprocessing

DESCRIPTION="Audio data, transforms and models for PyTorch"
HOMEPAGE="https://github.com/pytorch/audio"
# The commit torch 2.16.0 tests itself against (.github/ci_commit_pins/audio.txt).
MY_COMMIT="efaadd2ab0a31d871c9bb6b05262e302d07d4fe8"
SRC_URI="https://github.com/pytorch/audio/archive/${MY_COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/audio-${MY_COMMIT}"

LICENSE="BSD"
SLOT="0"
KEYWORDS="~amd64"

# Own C++ extension linking the installed libtorch: ABI lock-step with exactly
# one pytorch version. Bump both together.
RDEPEND="
	~sci-ml/pytorch-2.16.0[${PYTHON_SINGLE_USEDEP}]
	$(python_gen_cond_dep '
		dev-python/numpy[${PYTHON_USEDEP}]
	')
"

# Tests pull soundfile + a network corpus; not wired up.
RESTRICT="test"

python_compile() {
	# CPU-only, mirroring the stable ebuild: the CUDA/ROCm code paths need the
	# setup_helpers env dance torchvision does.  The CPU extension still links
	# cleanly against a CUDA-enabled libtorch.
	export USE_CUDA=0
	export USE_ROCM=0
	export BUILD_CUDA_CTC_DECODER=0

	# Strip linker flags that leaked into CXXFLAGS so the C++ extension build
	# doesn't choke on -Wl,* (see torchvision-9999 for the nvcc variant).
	# filter-flags doesn't reliably drop these comma-glob tokens; sed does.
	local _fvar
	for _fvar in CFLAGS CXXFLAGS CPPFLAGS; do
		export ${_fvar}="$(sed 's/-Wl,[^ ]*//g' <<<"${!_fvar}")"
	done

	MAX_JOBS="$(get_makeopts_jobs)" \
		distutils-r1_python_compile -j1
}
