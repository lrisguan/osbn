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

DL_DIR="${HOME}/Downloads"
mkdir -p "$DL_DIR"

QQ_PKG="${DL_DIR}/linuxqq_${ARCH}.${PKG_TYPE}"
WECHAT_PKG="${DL_DIR}/WeChatLinux_${ARCH}.${PKG_TYPE}"
WPS_PKG="${DL_DIR}/wps-linux-${ARCH}.${PKG_TYPE}"
FIREFOX_PKG="${DL_DIR}/firefox.tar.xz"
THUNDERBIRD_PKG="${DL_DIR}/thunderbird.tar.xz"
FEISHU_PKG="${DL_DIR}/Feishu-linux_${ARCH}.${PKG_TYPE}"

# Already downloaded and non-empty -> skip (idempotent; to re-download: delete file or rm .stamps/downloads)
need_dl() { [[ -s "$1" ]]; }

download_qq() {
  need_dl "$QQ_PKG" && {
    info "QQ pkg exists, skip"
    return 0
  }

  # get raw url
  local api="https://cdn-go.cn/qq-web/im.qq.com_new/latest/rainbow/pcConfig.json"
  local raw_url
  case "$ARCH_KEY" in
  x64)
    raw_url=$(curl -fsSL "$api" | jq -r '.Linux.x64DownloadUrl.'"${PKG_TYPE}")
    ;;
  aarch64)
    raw_url=$(curl -fsSL "$api" | jq -r '.Linux.armDownloadUrl.'"${PKG_TYPE}")
    ;;
  *)
    warn "unsupported arch for QQ: $ARCH_KEY"
    return 1
    ;;
  esac

  [[ -n "$raw_url" && "$raw_url" != "null" ]] || {
    warn "QQ raw url parse failed"
    return 1
  }
  info "Got raw QQ url: $raw_url"

  # get signature
  local sign_response
  sign_response=$(curl -s -X POST \
    "https://im.qq.com/http2rpc/gotrpc/noauth/trpc.qqntv2.urlsign.UrlSign/GetSign" \
    -H "Content-Type: application/json" \
    -H "x-oidb: {\"uint32_command\":\"0x9b8e\",\"uint32_service_type\":1}" \
    -H "Origin: https://im.qq.com" \
    -H "Referer: https://im.qq.com/index/" \
    -H "User-Agent: Mozilla/5.0 (X11; Linux x86_64; rv:161.0) Gecko/20100101 Firefox/161.0" \
    --data "$(jq -cn --arg url "$raw_url" '{url:$url}')")

  # splice signed url
  local signed_url
  signed_url=$(echo "$sign_response" | jq -r '.data.url')

  if [[ -z "$signed_url" || "$signed_url" == "null" ]]; then
    warn "QQ signature failed. Response: $sign_response"
    return 1
  fi
  info "Signature acquired: $signed_url"

  # download
  curl -fSL -# "$signed_url" -o "$QQ_PKG" || {
    warn "QQ download failed"
    rm -f "$QQ_PKG"
    return 1
  }

  info "QQ downloaded"
}

download_wechat() {
  need_dl "$WECHAT_PKG" && {
    info "WeChat pkg exists, skip"
    return 0
  }
  local pat url
  if [[ "$ARCH_KEY" == "x64" ]]; then
    pat='https://[^"]+WeChatLinux_x86_64.'"${PKG_TYPE}"
  else
    pat='https://[^"]+WeChatLinux_aarch64.'"${PKG_TYPE}"
  fi
  url=$(curl -s --fail https://linux.weixin.qq.com/en | grep -oE "$pat" | head -1)
  [[ -n "$url" ]] || {
    warn "WeChat url parse failed"
    return 1
  }
  curl -fSL -# "$url" -o "$WECHAT_PKG"
  info "WeChat downloaded"
}

download_wps() {
  [[ "$ARCH_KEY" == "x64" ]] || {
    info "no personal WPS for $ARCH, skip"
    return 0
  }
  need_dl "$WPS_PKG" && {
    info "WPS pkg exists, skip"
    return 0
  }

  info "Fetching WPS base URL..."
  local base_url
  base_url=$(curl -s -A "Mozilla/5.0 (X11; Linux x86_64; rv:161.0) Gecko/20100101 Firefox/161.0" \
    https://linux.wps.cn/ | grep -oP 'https://wps-linux.*?\.'"${PKG_TYPE}" | head -1)

  if [[ -z "$base_url" ]]; then
    warn "WPS url parse failed"
    return 1
  fi

  local wps_secret="7f8faaaa468174dc1c9cd62e5f218a5b"
  local timestamp
  timestamp=$(date +%s)
  local uri
  uri=$(echo "$base_url" | sed -E 's#https://[^/]+##')
  local md5hash
  md5hash=$(printf '%s' "${wps_secret}${uri}${timestamp}" | md5sum | cut -d' ' -f1)

  local signed_url="${base_url}?t=${timestamp}&k=${md5hash}"

  info "Downloading WPS with signed URL..."
  curl -fSL -# \
    -A "Mozilla/5.0 (X11; Linux x86_64; rv:161.0) Gecko/20100101 Firefox/161.0" \
    -e "https://www.wps.cn/" \
    "$signed_url" -o "$WPS_PKG" || {
    warn "WPS download failed"
    rm -f "$WPS_PKG"
    return 1
  }

  info "WPS downloaded"
}

download_firefox() {
  need_dl "$FIREFOX_PKG" && {
    info "firefox exists, skip"
    return 0
  }
  local os=linux64
  [[ "$ARCH_KEY" == "aarch64" ]] && os=linux-aarch64
  curl -fSL -# "https://download.mozilla.org/?product=firefox-latest&os=${os}&lang=en-US" -o "$FIREFOX_PKG"
  info "firefox downloaded"
}

download_thunderbird() {
  need_dl "$THUNDERBIRD_PKG" && {
    info "thunderbird exists, skip"
    return 0
  }
  local os=linux64
  [[ "$ARCH_KEY" == "aarch64" ]] && os=linux-aarch64
  curl -fSL -# "https://download.mozilla.org/?product=thunderbird-latest&os=${os}&lang=en-US" -o "$THUNDERBIRD_PKG"
  info "thunderbird downloaded"
}

download_feishu() {
  [[ "${INSTALL_FEISHU:-no}" == "yes" ]] || {
    info "feishu disabled, skip"
    return 0
  }
  need_dl "$FEISHU_PKG" && {
    info "feishu exists, skip"
    return 0
  }
  local platform_id
  case "${ARCH}:${PKG_TYPE}" in
  "x86_64:deb") platform_id="10" ;;
  "x86_64:rpm") platform_id="11" ;;
  "aarch64:deb") platform_id="12" ;;
  "aarch64:rpm") platform_id="13" ;;
  *)
    warn "unsupported arch:pkg_type for feishu: ${ARCH}:${PKG_TYPE}"
    return 0
    ;;
  esac
  local url
  url=$(curl -fsSL "https://www.feishu.cn/api/package_info?platform=${platform_id}" |
    jq -r '.data.download_link')
  [[ -n "$url" && "$url" != "null" ]] || {
    warn "Feishu url parse failed"
    return 1
  }
  curl -fSL -# "$url" -o "$FEISHU_PKG"
  info "feishu downloaded"
}

# ---------- parallel download ----------
info "parallel downloading packages..."
pids=()
fail=0
for fn in download_qq download_wechat download_wps \
  download_firefox download_thunderbird download_feishu; do
  $fn &
  pids+=($!)
done
for pid in "${pids[@]}"; do
  wait "$pid" || fail=1
done

if ((fail)); then
  warn "some downloads failed; install step will skip missing files"
fi
info "download phase done"
