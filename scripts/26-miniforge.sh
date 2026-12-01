#!/bin/bash

#
# osbn
# Copyright (C) 2026 lrisguan
#
# This program is released under the terms of the GPL v3.0 LICENSE.
# See https://opensource.org/licenses/GPL-3.0 for more information.
#
# Project homepage: https://github.com/lrisguan/osbn
# Description: Shell script to auto download necessary softwares to make your new linux brandnew.
#

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../lib/common.sh"

MINIFORGE_PKG="$HOME/Downloads/Miniforge3-Linux-$ARCH.sh"
if [[ "$ARCH_KEY" == "x64" ]]; then
  info "Downloading miniforge package"
  curl -fSL -# https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-Linux-x86_64.sh -o "$MINIFORGE_PKG"
elif [[ "$ARCH_KEY" == "aarch64" ]]; then
  info "Downloading miniforge package"
  curl -fSL -# https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-Linux-aarch64.sh -o "$MINIFORGE_PKG"
fi

info "miniforge download success"

(bash "$MINIFORGE_PKG")

info "miniforge install success"
