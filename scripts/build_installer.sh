#!/bin/sh
# Tests, builds and packages dicomlie for macOS (Apple silicon and Intel).
# Output: dist/dicomlie-VERSION-macos.pkg
set -eu
cd "$(dirname "$0")/.."
PATH="$HOME/.blood/bin:$PATH"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

blood check
blood test
blood build --release -o "$work/arm64"
BLOOD_CPU=x86-64 blood build --release --target macos-x64 -o "$work/x86_64"
lipo -create "$work/arm64" "$work/x86_64" -output dicomlie
codesign --force --sign - dicomlie
scripts/check_demo.sh ./dicomlie

version=$(./dicomlie --version | awk '{print $2}')
name="dicomlie-$version-macos.pkg"
share="$work/root/usr/local/share/dicomlie"
mkdir -p dist "$work/root/usr/local/bin" "$share"
install -m 755 dicomlie "$work/root/usr/local/bin/dicomlie"
cp -R installer/demo installer/licences "$share/"
cp manual/dicomlie-manual.pdf LICENSE "$share/"
find "$work/root" -name .DS_Store -delete
xattr -cr "$work/root"
chmod -R go+rX "$work/root"

pkgbuild --root "$work/root" --identifier local.dicomlie.cli --version "$version" \
  --install-location / --ownership recommended "$work/dicomlie-component.pkg"
productbuild --distribution installer/distribution.xml --package-path "$work" \
  --resources installer "dist/$name"
echo "Built dist/$name"
