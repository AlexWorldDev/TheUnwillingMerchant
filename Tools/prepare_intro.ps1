$ErrorActionPreference='Stop'
$projectDirectory=Split-Path -Parent $PSScriptRoot
$converter=Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot 'FFmpeg') -Filter ffmpeg.exe -Recurse | Select-Object -First 1 -ExpandProperty FullName
if (-not $converter) { throw 'Portable FFmpeg is missing from Tools/FFmpeg.' }
$source=Join-Path $projectDirectory 'output/intro-preview/AWD-Codex-The-Unwilling-Merchant-v1.gif'
$destination=Join-Path $projectDirectory 'assets/intro/frames'
New-Item -ItemType Directory -Force -Path $destination | Out-Null
# The supplied film reaches its finished menu at 9.6 seconds. Its remaining
# static-menu hold is replaced by the interactive menu, with the same fade.
& $converter -hide_banner -loglevel warning -y -ignore_loop 1 -i $source -an -vf 'trim=end_frame=194,tile=2x2:nb_frames=4:padding=0:margin=0' -fps_mode passthrough -pix_fmt rgb24 -c:v png (Join-Path $destination 'page_%03d.png')
if ($LASTEXITCODE -ne 0) { throw 'Opening conversion failed.' }
