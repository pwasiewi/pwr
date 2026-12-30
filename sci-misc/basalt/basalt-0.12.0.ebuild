# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

# Upstream measures and ships the Release build; the eclass default
# would compile the CUDA sources with -O2 -g.
CMAKE_BUILD_TYPE=Release

inherit cmake cuda flag-o-matic python-single-r1

DESCRIPTION="Local LLM inference engine for NVIDIA Blackwell cards, experts in system RAM"
HOMEPAGE="https://github.com/jesdga95/basalt"
SRC_URI="https://github.com/jesdga95/${PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="MIT Apache-2.0"
SLOT="0"
KEYWORDS="~amd64"

# One flag per model architecture upstream can compile (-DBASALT_MODELS).
# The defaults are the models with a pack that runs on a 16 GB card.
BASALT_MODEL_FLAGS=(
	deepseek41 ernie55 +gemma4 glm5next hy4flash +inkling2 +mistral5
	+museglimmer +qwen35 qwen35moe +qwen4exp
)
IUSE="debug ${BASALT_MODEL_FLAGS[*]}"
REQUIRED_USE="
	${PYTHON_REQUIRED_USE}
	|| ( ${BASALT_MODEL_FLAGS[*]#+} )
"

# The parity tests need the card and the server tests need model packs.
RESTRICT="test"

# cmake/requirements.cmake refuses an older toolkit.
DEPEND=">=dev-util/nvidia-cuda-toolkit-13:="
RDEPEND="
	${DEPEND}
	${PYTHON_DEPS}
	$(python_gen_cond_dep '
		dev-python/jinja2[${PYTHON_USEDEP}]
		dev-python/markupsafe[${PYTHON_USEDEP}]
		dev-python/numpy[${PYTHON_USEDEP}]
		dev-python/pillow[${PYTHON_USEDEP}]
		dev-python/psutil[${PYTHON_USEDEP}]
		dev-python/pypdf[${PYTHON_USEDEP}]
		dev-python/pyyaml[${PYTHON_USEDEP}]
		dev-python/regex[${PYTHON_USEDEP}]
		dev-python/tqdm[${PYTHON_USEDEP}]
	')
"
BDEPEND=">=dev-util/nvidia-cuda-toolkit-13"

src_prepare() {
	# cuda.eclass exports a src_prepare of its own; name both.
	cuda_src_prepare
	cmake_src_prepare
}

src_configure() {
	# cmake.eclass blanks the per-build-type flags, so -DNDEBUG is lost
	# and plain assert() stays live, which upstream never ships.
	if ! use debug; then
		append-cflags "-DNDEBUG"
		append-cxxflags "-DNDEBUG"
	fi

	# The experts kept in system RAM run on the CPU: keep upstream's -O3
	# for the host code, the speed the project documents.
	replace-flags -O2 -O3

	local m models=()
	for m in "${BASALT_MODEL_FLAGS[@]#+}"; do
		use "${m}" && models+=( "${m}" )
	done

	local mycmakeargs=(
		# Required by upstream, no default. The semicolon list is one
		# argument; the eclass passes array elements unsplit.
		-DBASALT_MODELS="$(IFS=';'; echo "${models[*]}")"
		-DBUILD_TESTING=OFF
		-DWERROR=OFF
		# The default runs "uv sync", which downloads a Python environment.
		-DBASALT_PYTHON_ENV=OFF
		# cuBLAS is opened at run time and found through ld.so.conf.
		-DBASALT_CUDA_RUNPATH=OFF
	)

	local -x CUDAHOSTCXX="$(cuda_gccdir)/g++"
	# nvcc recreates device symlinks during detection.
	cuda_add_sandbox
	addpredict "/dev/char/"

	cmake_src_configure
}

src_install() {
	# Upstream has no install rules: the programs are written to bin/ of
	# the source tree and find the server, the expert profiles and the
	# bench fixtures in the directory above their own. Keep that layout
	# in /opt, with the file list of tools/package_release.py.
	local root="/opt/${PN}"

	exeinto "${root}/bin"
	doexe bin/basalt bin/basalt-bench bin/basalt-device bin/basalt-vision

	insinto "${root}"
	# The server reads the lock file at start to check its packages.
	doins pyproject.toml uv.lock
	doins -r serve
	insinto "${root}/data"
	doins data/flags.toml
	doins -r data/profiles data/draft-vocab data/bench
	insinto "${root}/tools"
	doins tools/tokenizer.py tools/model_file.py
	insinto "${root}/tools/migrations"
	doins tools/migrations/config_v1_to_v2.py

	# Tests of the server and the files only the website uses.
	rm -rf "${ED}${root}/serve/tests" || die
	find "${ED}${root}" -name __pycache__ -prune -exec rm -rf {} + || die

	python_optimize "${ED}${root}/serve" "${ED}${root}/tools"

	# The programs resolve their own path through /proc/self/exe, so a
	# symlink is enough for all but the server start, which runs
	# "python3 -m serve.server" and has to get the interpreter this
	# package was built for.
	local b
	for b in basalt-bench basalt-device basalt-vision; do
		dosym -r "${root}/bin/${b}" "/usr/bin/${b}"
	done
	newbin - basalt <<-EOF
		#!/bin/sh
		if [ "\$1" = serve ]; then
			for a in "\$@"; do
				[ "\$a" = --python ] && exec "${EPREFIX}${root}/bin/basalt" "\$@"
			done
			exec "${EPREFIX}${root}/bin/basalt" "\$@" --python "${PYTHON}"
		fi
		exec "${EPREFIX}${root}/bin/basalt" "\$@"
	EOF

	dodoc README.md THIRD_PARTY_LICENSES
	docinto guide
	dodoc -r docs/.
	rm -rf "${ED}/usr/share/doc/${PF}/guide"/{img,assets,community,ci} || die
}

pkg_postinst() {
	elog "Basalt is in /opt/${PN}; basalt, basalt-bench, basalt-device and"
	elog "basalt-vision are in PATH. It needs a Blackwell card (sm_120)."
	elog "Model packs (.basalt files) are linked from"
	elog "  /usr/share/doc/${PF}/README.md"
	elog "and a pack of a model this build left out is refused at load:"
	elog "the USE flags choose the models. Start a server with"
	elog "  basalt serve PACK.basalt --max-context 65536"
	elog "It listens on 127.0.0.1:8080 and speaks the OpenAI and Anthropic APIs."
}
