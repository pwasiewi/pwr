# Copyright 2024-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{10..14} )
DISTUTILS_SINGLE_IMPL=1
DISTUTILS_USE_PEP517=setuptools
DISTUTILS_EXT=1
ROCM_SKIP_GLOBALS=1
inherit cuda distutils-r1 multiprocessing rocm

DESCRIPTION="Datasets, transforms and models to specific to computer vision"
HOMEPAGE="https://github.com/pytorch/vision"
# The commit torch 2.16.0 tests itself against (.github/ci_commit_pins/vision.txt).
MY_COMMIT="4174d08e42fb04453a373a1208bb086913347adf"
SRC_URI="https://github.com/pytorch/vision/archive/${MY_COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/vision-${MY_COMMIT}"

LICENSE="BSD"
SLOT="0"
KEYWORDS="~amd64"
IUSE="cuda +ffmpeg +jpeg +png rocm +webp"

REQUIRED_USE="
	?? ( cuda rocm )
"

# Own C++ extension linking the installed libtorch: ABI lock-step with exactly
# one pytorch version. Bump both together.
RDEPEND="
	$(python_gen_cond_dep '
		dev-python/numpy[${PYTHON_USEDEP}]
		dev-python/pillow[${PYTHON_USEDEP}]
	')
	jpeg? ( media-libs/libjpeg-turbo:= )
	png? ( media-libs/libpng:= )
	webp? ( media-libs/libwebp )
	ffmpeg? ( media-video/ffmpeg )
	sci-ml/caffe2[cuda?,rocm?,${PYTHON_SINGLE_USEDEP}]
	~sci-ml/pytorch-2.16.0[${PYTHON_SINGLE_USEDEP}]
"

# Tests pull network datasets; not wired up for the live ebuild.
RESTRICT="test"

src_prepare() {
	use cuda && cuda_src_prepare
	distutils-r1_src_prepare
}

src_configure() {
	rocm_add_sandbox -w
	distutils-r1_src_configure
}

python_compile() {
	addpredict /dev/kfd
	# bug #968112
	addpredict /dev/random

	# torch.cpp_extension feeds $CXXFLAGS verbatim to nvcc, which forwards them
	# to host gcc as COMPILE flags. Linker flags that leaked into CXXFLAGS
	# (-Wl,-O1 -Wl,--as-needed -Wl,-z,pack-relative-relocs) then abort the CUDA
	# kernel build with `gcc: unrecognized command-line option '-Wl'`.
	# flag-o-matic filter-flags does not reliably strip these comma-glob
	# tokens, so scrub every -Wl,* token per compile var explicitly.
	# (cmake-based caffe2 is immune; this ninja/nvcc path is not.)
	#
	# LDFLAGS too (2026-08-08, hardened image): setuptools' customize_compiler
	# folds env LDFLAGS into the compiler driver line, nvcc forwards it to the
	# host gcc split on commas, and the .cu preprocess dies on a bare '-Wl'.
	# cpp_extension never reads LDFLAGS itself, so the only cost is the python
	# extension linking without -O1/--as-needed/pack-relative-relocs — cosmetic
	# for a bundle that dlopens anyway.
	# NVCCFLAGS as well (2026-08-08): cuda_sanitize already baked the poisoned
	# CXXFLAGS into `--compiler-options "..."` back in src_prepare — on this
	# image portage-bashrc-mv's 10-flag.sh appends LDFLAGS to C/CXXFLAGS for
	# every package unless package.cflags says NOLDADD (harmless for gcc,
	# fatal inside nvcc's comma-split --compiler-options). Scrubbing the env
	# vars alone is too late; the baked string needs the same treatment.
	local _fvar
	for _fvar in CFLAGS CXXFLAGS CPPFLAGS LDFLAGS NVCCFLAGS; do
		export ${_fvar}="$(sed 's/-Wl,[^ "]*//g' <<<"${!_fvar}")"
	done

	export FORCE_CUDA=0
	if use cuda || use rocm ; then
	  export FORCE_CUDA=1
	fi

	export TORCHVISION_USE_PNG=$(usex png 1 0)
	export TORCHVISION_USE_JPEG=$(usex jpeg 1 0)
	export TORCHVISION_USE_WEBP=$(usex webp 1 0)
	export TORCHVISION_USE_FFMPEG=$(usex ffmpeg 1 0)

	export TORCHVISION_USE_NVJPEG=$(usex cuda 1 0)
	export TORCHVISION_USE_VIDEO_CODEC=$(usex cuda 1 0)

	NVCC_FLAGS="${NVCCFLAGS}" \
		MAX_JOBS="$(get_makeopts_jobs)" \
		distutils-r1_python_compile -j1
}
