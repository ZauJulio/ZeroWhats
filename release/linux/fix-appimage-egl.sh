#!/usr/bin/env bash
# Strips the bundled Mesa/EGL graphics stack from a ZeroWhats AppImage.
#
# tauri-bundler packages the build machine's (Ubuntu) libEGL/libGL/libgbm/
# libdrm and Mesa DRI drivers into the AppImage. On Wayland sessions with
# the proprietary NVIDIA driver, that bundled stack fails to create the
# EGL display and the app aborts with EGL_BAD_PARAMETER before showing a
# window (see issue #3), while distro packages using the system libraries
# work fine. Removing the bundled graphics libraries makes the AppImage
# use the system ones, like the AUR package does.
#
# Usage: fix-appimage-egl.sh <path-to.AppImage>
# The AppImage is rewritten in place, keeping its file name.
set -euo pipefail

APPIMAGE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"

"$APPIMAGE" --appimage-extract >/dev/null

# Graphics libraries that must come from the host system, not the bundle.
for lib in libEGL libGL libGLX libGLdispatch libGLESv2 libgbm libdrm; do
  rm -f squashfs-root/usr/lib/${lib}.so*
done
rm -rf squashfs-root/usr/lib/dri

# appimagetool is itself an AppImage; extract-and-run avoids needing FUSE
# on CI runners.
ARCH="$(uname -m)"
curl -fsSL -o appimagetool \
  "https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-${ARCH}.AppImage"
chmod +x appimagetool

ARCH="$ARCH" ./appimagetool --appimage-extract-and-run \
  squashfs-root "$APPIMAGE"
