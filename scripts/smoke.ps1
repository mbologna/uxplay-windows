# Runs the bundle the way a media centre does: plain Windows, no MSYS2 on the
# PATH. A missing DLL makes an executable fail to start, a missing plugin
# makes gst-inspect fail on its element.
param([Parameter(Mandatory)] [string] $Bundle)
$ErrorActionPreference = 'Stop'
$env:PATH = "$Bundle\bin;$env:SystemRoot\System32;$env:SystemRoot"
$env:GST_REGISTRY = Join-Path $env:RUNNER_TEMP 'gst-registry.bin'
$failed = @()
foreach ($e in Get-Content (Join-Path $PSScriptRoot 'elements.txt')) {
  & "$Bundle\bin\gst-inspect-1.0.exe" --exists $e
  if ($LASTEXITCODE -ne 0) { $failed += $e }
}
if ($failed) { throw "missing GStreamer elements: $($failed -join ', ')" }
$help = & "$Bundle\bin\uxplay.exe" -h 2>&1 | Out-String
if ($help -notmatch 'UxPlay') { throw "uxplay.exe -h printed no usage:`n$help" }
"every element present; uxplay.exe starts"
