#!/usr/bin/env bash
# Pins the digests of the chart's own images, just pushed for this release,
# into templates/_helpers.tpl, so the packaged chart pulls exactly what was
# built and tested. Run by helm-release.yml on the release checkout only;
# the chart in git has no digests for these images.
#
#   ci/pin-images.sh <twg-wireguard digest> <twg-transmission digest>
set -euo pipefail
cd "$(dirname "$0")/.."

wg=$1 tx=$2
for d in "$wg" "$tx"; do
  [[ $d =~ ^sha256:[0-9a-f]{64}$ ]] || { echo "not a digest: $d" >&2; exit 1; }
done

tpl=templates/_helpers.tpl
sed -i \
  -e "s|default \"\" \.Values\.images\.wireguard\.digest|default \"${wg}\" .Values.images.wireguard.digest|" \
  -e "s|\"repo\" \"ghcr\.io/czprz/twg-transmission\" \"tag\" \.Chart\.Version \"digest\" \"\"|\"repo\" \"ghcr.io/czprz/twg-transmission\" \"tag\" .Chart.Version \"digest\" \"${tx}\"|" \
  "$tpl"

# The rendered chart must name both images by these digests.
version=$(sed -n 's/^version: //p' Chart.yaml)
out=$(helm template pin . -f ci/default-values.yaml --set images.transmission.flavor=minimal)
for want in "ghcr.io/czprz/twg-wireguard:${version}@${wg}" "ghcr.io/czprz/twg-transmission:${version}@${tx}"; do
  grep -qF "image: \"${want}\"" <<<"$out" || { echo "the chart does not render ${want}" >&2; exit 1; }
done
echo "Pinned twg-wireguard@${wg} and twg-transmission@${tx}"
