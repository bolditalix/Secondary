#!/bin/sh
# Builds build/Secondary.app for Apple silicon and Intel.
set -e
cd "$(dirname "$0")"

contents=build/Secondary.app/Contents
rm -rf build
mkdir -p $contents/MacOS $contents/Resources

for chip in arm64 x86_64; do
    swift build -c release --triple $chip-apple-macosx13.0 --scratch-path .build/$chip
done
for program in Secondary Launcher; do
    lipo -create -output $contents/MacOS/$program .build/arm64/release/$program .build/x86_64/release/$program
done
cp Resources/Info.plist $contents/
cp Resources/AppIcon.icns $contents/Resources/

# Signing the app only covers its main program, so the launcher goes first.
codesign --force --sign - $contents/MacOS/Launcher
codesign --force --sign - build/Secondary.app
ditto -c -k --keepParent build/Secondary.app build/Secondary.zip
echo "Built build/Secondary.app and build/Secondary.zip"
