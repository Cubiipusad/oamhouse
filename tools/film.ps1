# Encode only frames already captured with review/tour.gd at 30 fps.
param(
    [Parameter(Mandatory=$true)][string]$Frames,
    [string]$FFmpeg="ffmpeg",
    [string]$Output=(Join-Path $PSScriptRoot "..\Windows\OAM House 2 walkthrough.mp4")
)
$ErrorActionPreference="Stop"
$source=(Resolve-Path -LiteralPath $Frames).Path
$meta=Join-Path $PSScriptRoot "tour.ffmetadata"
$chapters=Get-Content -LiteralPath $meta -Encoding UTF8
$total=[int](($chapters | Where-Object { $_ -match "^END=\d+$" } | Select-Object -Last 1) -replace "^END=","")
if(!$total) { throw "No chapter range found" }
$images=Get-ChildItem -LiteralPath $source -Filter "*.jpg" -File | Where-Object {$_.Name -match "^\d{6}\.jpg$"} | Sort-Object Name
if($images.Count -ne $total) { throw "Expected $total frames. Found $($images.Count)." }
for($i=0; $i -lt $total; $i++) {
    if($images[$i].Name -ne ("{0:D6}.jpg" -f $i) -or !$images[$i].Length) { throw "Frame $i missing or empty" }
}
if(Test-Path -LiteralPath $Output) { throw "Video already exists. Choose a new -Output path." }
# Fit very slightly cropped window captures to 16:9 without stretching the architecture.
$filter="scale=1920:1080:force_original_aspect_ratio=increase:force_divisible_by=2:flags=lanczos:in_range=pc:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,crop=1920:1080,setsar=1,format=yuv420p"
$arguments=@(
    "-nostdin","-hide_banner","-loglevel","error","-n","-filter_threads","3",
    "-threads","3","-framerate","30","-start_number","0","-i",(Join-Path $source "%06d.jpg"),
    "-f","ffmetadata","-i",$meta,
    "-map","0:v:0","-map_metadata","1","-map_chapters","1","-an",
    "-vf",$filter,"-c:v","libx264","-crf","16","-preset","fast","-threads","5",
    "-g","60","-force_key_frames","chapters","-pix_fmt","yuv420p","-colorspace","bt709",
    "-color_primaries","bt709","-color_trc","bt709","-movflags","+faststart",$Output
)
& $FFmpeg @arguments
if ($LASTEXITCODE -ne 0) { throw "FFmpeg could not encode the walkthrough" }
& $FFmpeg -nostdin -hide_banner -loglevel error -xerror -threads 4 -i $Output -map 0:v:0 -f null -
if ($LASTEXITCODE -ne 0) { throw "Video validation failed" }
Get-Item -LiteralPath $Output | Select-Object FullName,Length
