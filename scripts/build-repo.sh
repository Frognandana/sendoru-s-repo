#!/usr/bin/env bash
# debs/ の .deb から、Sileo/Zebra/Cydia 用の apt リポジトリ (_site/) を作る
set -euo pipefail
cd "$(dirname "$0")/.."

REPO_NAME="${REPO_NAME:-My Tweaks}"
REPO_DESC="${REPO_DESC:-Personal tweaks}"

shopt -s nullglob
debs=(debs/*.deb)
if [ ${#debs[@]} -eq 0 ]; then
  echo "debs/ に .deb がありません"; exit 1
fi

rm -rf _site
mkdir -p _site/debs
cp "${debs[@]}" _site/debs/
cd _site

# トップページ (無いと https://…/リポジトリ名/ が 404 になる)
cat > index.html <<HTML
<!doctype html>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${REPO_NAME}</title>
<h1>${REPO_NAME}</h1>
<p>${REPO_DESC}</p>
<p>Sileo / Zebra / Cydia のソースにこの URL を追加してください。</p>
HTML

# Packages (Filename は debs/xxx.deb の相対パス)。-m で複数バージョンも載せる
dpkg-scanpackages -m debs /dev/null > Packages
gzip  -9 -k -f Packages
bzip2 -9 -k -f Packages
xz    -9 -k -f Packages

# Release (rootless=iphoneos-arm64 / rootful=iphoneos-arm の両方を許可)
{
  echo "Origin: ${REPO_NAME}"
  echo "Label: ${REPO_NAME}"
  echo "Suite: stable"
  echo "Version: 1.0"
  echo "Codename: ios"
  echo "Architectures: iphoneos-arm iphoneos-arm64"
  echo "Components: main"
  echo "Description: ${REPO_DESC}"
  echo "MD5Sum:"
  for f in Packages Packages.gz Packages.bz2 Packages.xz; do
    echo " $(md5sum "$f" | cut -d' ' -f1) $(stat -c%s "$f") $f"
  done
  echo "SHA256:"
  for f in Packages Packages.gz Packages.bz2 Packages.xz; do
    echo " $(sha256sum "$f" | cut -d' ' -f1) $(stat -c%s "$f") $f"
  done
} > Release

echo "== Packages =="
grep -E '^(Package|Version|Architecture|Filename):' Packages
