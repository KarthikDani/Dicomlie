#!/bin/sh
# Tests, builds and packages dicomlie for Linux or Windows (from Git Bash).
# Usage: scripts/build_archive.sh linux-x86_64|linux-arm64|windows-x86_64
set -eu
cd "$(dirname "$0")/.."
platform=$1
# Target the oldest supported CPUs, not the build machine's.
case "$platform" in
  *x86_64) export BLOOD_CPU=x86-64 ;;
  *) export BLOOD_CPU=generic ;;
esac
exe=dicomlie
case "$platform" in windows-*) exe=dicomlie.exe ;; esac

blood check
blood test
blood build --release -o "$exe"
scripts/check_demo.sh "./$exe"

version=$("./$exe" --version | tr -d '\r' | awk '{print $2}')
name="dicomlie-$version-$platform"
rm -rf "dist/$name"
mkdir -p "dist/$name"
cp "$exe" manual/dicomlie-manual.pdf LICENSE "dist/$name/"
cp -R installer/demo installer/licences "dist/$name/"
cd dist
case "$platform" in
  windows-*) 7z a -tzip "$name.zip" "$name" > /dev/null ;;
  *) tar -czf "$name.tar.gz" "$name" ;;
esac
rm -rf "$name"
echo "Built dist/$name"
