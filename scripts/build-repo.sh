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
