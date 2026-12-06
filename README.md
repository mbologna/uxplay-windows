# uxplay-windows

[UxPlay](https://github.com/FDH2/UxPlay), the free AirPlay mirroring and audio receiver, built
for 64-bit Windows 10/11 with the GStreamer it needs, as one zip that runs from any folder.
Upstream ships no Windows binary, only MSYS2 build steps; this repository runs those steps in
GitHub Actions and publishes the result.

## What's in the zip

- `bin/uxplay.exe`, plus `gst-inspect-1.0.exe` and `gst-device-monitor-1.0.exe` for diagnosis,
  and the MSYS2 (UCRT64) DLLs they need.
- `lib/gstreamer-1.0/`: only the plugins UxPlay's pipelines use: mirroring (H.264/H.265 with
  D3D11/D3D12 hardware decoding and display, libav as fallback), audio (AAC-ELD, ALAC; WASAPI or
  DirectSound out) and the YouTube (`-hls`) mode. `scripts/elements.txt` lists the elements CI
  checks for.
- `VERSIONS.txt`: UxPlay's version and the MSYS2 package versions it was built with.

GStreamer and GLib find their plugins relative to their own DLLs, so nothing needs installing
and no environment variable is set. Each Release also carries the UxPlay source tarball it was
built from (UxPlay is GPLv3).

## Requirements

- **Bonjour** (Apple's mDNS service, e.g. `winget install Apple.BonjourPrintServices`):
  UxPlay 1.73 announces itself through `dnssd.dll`.
- An inbound Windows Firewall rule for `uxplay.exe`.

## Use

```powershell
bin\uxplay.exe -n "Living room" -nh -fs -vs d3d11videosink
```

`-fs` starts full screen; `-vs d3d12videosink` is faster on GPUs with Direct3D 12 (Intel
Skylake and newer). See `README-UxPlay.md` in the zip, or `uxplay.exe -h`, for every option.

## How the build works

`scripts/build.sh` runs in an MSYS2 UCRT64 shell. UxPlay's CMake looks for Apple's Bonjour SDK,
which needs a developer login, but on Windows UxPlay only includes `dns_sd.h` and loads
`dnssd.dll` at run time. The build takes the header from Apple's open-source
[mDNSResponder](https://github.com/apple-oss-distributions/mDNSResponder) (Apache-2.0) and puts
an empty library where the SDK's would be. `scripts/smoke.ps1` then runs the bundle with no MSYS2
on the PATH: a missing DLL or plugin fails the build.

## Versioning

SemVer with the upstream UxPlay version as build metadata: `vX.Y.Z+up<UxPlay version>`
(`v1.0.0+up1.73.7`), per the
[versioning standard](https://github.com/mbologna/.github/blob/main/VERSIONING.md).
auto-release tags from the commit types, Renovate bumps `UXPLAY_VERSION` in `ci.yml`, and a
new UxPlay version releases on its own. Each Release has `uxplay-windows.zip` and its
`.sha256`.

## Licence

GPL-3.0, like UxPlay. The bundled GStreamer, GLib and FFmpeg libraries are LGPL; libplist is
LGPL-2.1; OpenSSL is Apache-2.0.
