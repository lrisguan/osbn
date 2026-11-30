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

install_pkg "fcitx5 fcitx5-chinese-addons fcitx5-rime"
mkdir -p "$HOME/.local/share/fcitx5/rime"
warn "removing $HOME/.local/share/fcitx5/rime/*"
rm -rf "$HOME/.local/share/fcitx5/rime/*"
curl -SfL -# https://mirror.nju.edu.cn/github-release/iDvel/rime-ice/LatestRelease/full.zip -o "$HOME/Downloads/rime-ice-dict.zip"
unzip "$HOME/Downloads/rime-ice-dict.zip" -d "$HOME/.local/share/fcitx5/rime/"

info "fcitx5 fcitx5-chinese-addons fcitx5-rime and rime-ice dictionary installed"
warn "you need to goto fcitx5 configuration add rime to input method"
