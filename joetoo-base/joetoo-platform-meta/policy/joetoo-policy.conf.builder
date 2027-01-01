# Copyright 2025-2027 Joseph Brendler
# SPDX-License-Identifier: GPL-3.0-or-later
#
# /etc/portage/joetoo-policy.conf - emerge options for a builder
# (a machine that compiles large packages for itself; USE=-consumer)
#
# make.conf reads this file with "source", so portage's own parser must understand it --
#   use only variable assignments, not shell commands

# Keep build-time dependencies installed and up to date
EMERGE_DEFAULT_OPTS="${EMERGE_DEFAULT_OPTS} --with-bdeps=y"
# Accumulate list of packages to always compile, never install from binpkg
# gentoo-kernel: must be built from each machine's own configuration
# joetoo-kwin: native components must be rebuilt against the local KWin SDK
use_pkg_exclude_list="
    sys-kernel/gentoo-kernel
    dev-util/joetoo-kwin
"
# Accumulate list of packages for which to never build a binpkg
build_pkg_exclude_list="
    sys-kernel/gentoo-kernel
    dev-util/joetoo-kwin
"
# Assemble EMERGE_DEFAULT_OPTS from the above
EMERGE_DEFAULT_OPTS="
    ${EMERGE_DEFAULT_OPTS}
    --usepkg-exclude=\"${use_pkg_exclude_list}\"
    --buildpkg-exclude=\"${build_pkg_exclude_list}\"
"
