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

BIBATA_CURSOR_PKG="${HOME}/Downloads/Bibata-Modern-Ice.tar.xz"
ASSET_URL=$(curl -s https://api.github.com/repos/ful1e5/Bibata_Cursor/releases/latest |
  jq -r '.assets[] | select(.name | contains("Bibata-Modern-Ice.tar.xz")) | .browser_download_url')

curl -fSL -# "$ASSET_URL" -o "$BIBATA_CURSOR_PKG"

warn "setting cursor theme"
tar -tf "$BIBATA_CURSOR_PKG" -C "${HOME}/tools"
mv "${HOME}/tools/Bibata-*" ~/.local/share/icons/
gsettings set org.gnome.desktop.interface cursor-theme 'Bibata-Modern-Ice'
info "cursor theme set to Bibata-Modern-Ice success"
