#!/bin/bash
# Builds CursorIdleHider.app using the recovered original icon.
set -e

APP_NAME="CursorIdleHider"
BUILD_DIR=".build/release"
APP_BUNDLE="${APP_NAME}.app"

echo "==> Compiling..."
swift build -c release

echo "==> Assembling .app bundle..."
rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS"
mkdir -p "${APP_BUNDLE}/Contents/Resources"

cp "${BUILD_DIR}/${APP_NAME}" "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
cp "Info.plist" "${APP_BUNDLE}/Contents/Info.plist"
cp "AppIcon.icns" "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"

echo "==> Done: ${APP_BUNDLE}"
echo "Move it wherever you like, e.g.:"
echo "  mv \"${APP_BUNDLE}\" /Applications/"
