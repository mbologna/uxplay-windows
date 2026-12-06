# AGENTS.md

Notes for coding agents working in this repository. [README.md](README.md) covers what the zip
contains and how the build works.

## Versioning

SemVer with the upstream UxPlay version as build metadata: `vX.Y.Z+up<UxPlay version>`
(`v1.0.0+up1.73.7`), per the
[versioning standard](https://github.com/mbologna/.github/blob/main/VERSIONING.md).

- Never create, move or delete tags, and never edit a version to cut a release: auto-release
  tags from the commit types (`feat` minor; `fix`, `perf`, `revert` patch; `!` or a
  `BREAKING CHANGE:` footer major) and adds the metadata from `UXPLAY_VERSION` in `ci.yml`.
- Keep `UXPLAY_VERSION: "X.Y.Z"` on one line in that form: Renovate and the release read it.
- The asset names `uxplay-windows.zip` and `uxplay-windows.zip.sha256` are an interface
  (consumers download them by name): renaming them is a breaking change.

## Changing the bundle

- Keep `-DNO_MARCH_NATIVE=ON` in `scripts/build.sh`: the runner's CPU is newer than the machines
  the zip runs on, and a `-march=native` build crashes there with an illegal instruction, which
  CI can't catch.

- A new GStreamer element UxPlay needs: add its plugin to the list in `scripts/build.sh` and the
  element to `scripts/elements.txt`, so CI proves it's there.
- The smoke test must keep running outside MSYS2 (plain PATH): that's what proves the zip is
  self-contained.
