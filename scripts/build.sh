#!/usr/bin/env bash
# Build UxPlay and bundle it with the GStreamer it needs, in an MSYS2 UCRT64
# shell: scripts/build.sh <uxplay version> <mDNSResponder tag> <output dir>.
#
# The bundle keeps MSYS2's prefix layout (bin/, lib/gstreamer-1.0/,
# libexec/gstreamer-1.0/, lib/gio/modules/), which GStreamer and GLib find
# relative to their own DLLs, so it runs from any folder with no MSYS2 and no
# environment variables.
set -euo pipefail

version=$1 mdns_tag=$2 out=$3
work=$(mktemp -d)

# TEST ONLY: a 40-hex version is an upstream commit, not a release tag.
if [[ $version =~ ^[0-9a-f]{40}$ ]]; then url="https://github.com/FDH2/UxPlay/archive/$version.tar.gz"
else url="https://github.com/FDH2/UxPlay/archive/refs/tags/v$version.tar.gz"; fi
curl -sSfL -o "$work/src.tar.gz" "$url"
tar -xzf "$work/src.tar.gz" -C "$work"
src="$work/UxPlay-$version"

# UxPlay's CMake wants Apple's Bonjour SDK (a developer login), but on Windows
# it only includes dns_sd.h and loads dnssd.dll at run time (LoadLibrary in
# lib/dnssd.c): the Bonjour service the media centres run provides it. So the
# open-source header from mDNSResponder (Apache-2.0) and an empty library in
# the SDK's place are enough.
sdk="$work/bonjour"
mkdir -p "$sdk/Include" "$sdk/Lib/x64"
curl -sSfL -o "$sdk/Include/dns_sd.h" \
  "https://raw.githubusercontent.com/apple-oss-distributions/mDNSResponder/$mdns_tag/mDNSShared/dns_sd.h"
echo 'static int uxplay_windows_unused;' | gcc -c -x c - -o "$work/empty.o"
ar rcs "$sdk/Lib/x64/dnssd.lib" "$work/empty.o"

# NO_MARCH_NATIVE: UxPlay otherwise compiles with -march=native, for the CI
# runner's CPU, and the binary dies with an illegal instruction on older ones
# (an Ivy Bridge, 2026-12-06). Generic x86-64 runs everywhere.
BONJOUR_SDK_HOME=$(cygpath -m "$sdk") cmake -S "$src" -B "$work/build" -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DNO_MARCH_NATIVE=ON
ninja -C "$work/build"

rm -rf "$out"
mkdir -p "$out/bin" "$out/lib/gstreamer-1.0" "$out/libexec/gstreamer-1.0" "$out/lib/gio/modules"
cp "$work/build/uxplay.exe" /ucrt64/bin/gst-inspect-1.0.exe /ucrt64/bin/gst-device-monitor-1.0.exe "$out/bin/"
cp /ucrt64/libexec/gstreamer-1.0/gst-plugin-scanner.exe "$out/libexec/gstreamer-1.0/"
# TLS for the YouTube (HLS) mode's HTTPS fetches.
cp /ucrt64/lib/gio/modules/libgioopenssl.dll "$out/lib/gio/modules/"

# Only the plugins UxPlay's pipelines use (scripts/elements.txt lists the
# elements CI checks for): mirroring (h264/h265 parse, D3D11/D3D12 decode
# and display, libav fallback), audio (AAC-ELD, ALAC, the level meter,
# WASAPI/DirectSound), the cover art shown during audio-only streaming (JPEG,
# imagefreeze, text overlay) and the HLS mode (playbin, HTTP, HLS and TS/MP4
# demux). UxPlay builds all of these pipelines at startup.
for p in coreelements \
  app audioconvert audioresample playback pbtypes typefindfunctions videoconvertscale volume pango \
  autodetect directsound soup adaptivedemux2 isomp4 audioparsers videofilter level jpeg imagefreeze \
  videoparsersbad d3d11 d3d12 wasapi wasapi2 mpegtsdemux \
  libav; do
  cp "/ucrt64/lib/gstreamer-1.0/libgst$p.dll" "$out/lib/gstreamer-1.0/"
done

# Every DLL these need from MSYS2 (ldd lists the whole closure).
find "$out" -name '*.exe' -o -name '*.dll' | while read -r f; do
  ldd "$f" | awk '$3 ~ /^\/ucrt64\/bin\// { print $3 }'
done | sort -u | while read -r dll; do
  cp -n "$dll" "$out/bin/"
done

cp "$src/LICENSE" "$out/LICENSE-UxPlay.txt"
cp "$src/README.md" "$out/README-UxPlay.md"
pacman -Q mingw-w64-ucrt-x86_64-gstreamer mingw-w64-ucrt-x86_64-gst-plugins-base \
  mingw-w64-ucrt-x86_64-gst-plugins-good mingw-w64-ucrt-x86_64-gst-plugins-bad \
  mingw-w64-ucrt-x86_64-gst-libav mingw-w64-ucrt-x86_64-libplist mingw-w64-ucrt-x86_64-openssl \
  > "$out/VERSIONS.txt"
echo "UxPlay $version, dns_sd.h from $mdns_tag" >> "$out/VERSIONS.txt"
