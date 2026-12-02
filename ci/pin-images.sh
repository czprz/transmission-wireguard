#!/usr/bin/env bash
# Pins the digest of the chart's sidecar image, just pushed for this release,
# into templates/_helpers.tpl, so the packaged chart pulls exactly what was
# built and tested. Run by release.yml on the release checkout only; the
# chart in git has no digest for this image.
#
#   ci/pin-images.sh <twg-wireguard digest>
set -euo pipefail
cd "$(dirname "$0")/.."

wg=${1:-}
[[ $wg =~ ^sha256:[0-9a-f]{64}$ ]] || { echo "not a digest: $wg" >&2; exit 1; }

sed -i "s|default \"\" \.Values\.images\.wireguard\.digest|default \"${wg}\" .Values.images.wireguard.digest|" templates/_helpers.tpl

# The rendered chart must name the image by this digest.
version=$(sed -n 's/^version: //p' Chart.yaml)
want="ghcr.io/czprz/twg-wireguard:${version}@${wg}"
helm template pin . -f ci/default-values.yaml | grep -qF "image: \"${want}\"" ||
  { echo "the chart does not render ${want}" >&2; exit 1; }
echo "Pinned twg-wireguard@${wg}"
