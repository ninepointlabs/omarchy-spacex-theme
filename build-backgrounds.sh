#!/bin/bash
# Cut the stills and play-once videos from SpaceX's official recap videos.
# Usage: ./build-backgrounds.sh <dir-with-downloaded-sources>
# Sources (yt-dlp -f 'bv*[height<=2160]' -o '%(id)s.%(ext)s' <url>):
#   Pn6e1O5bEyA  Starship's Seventh Flight Test
#   hI9HQfCAw64  Starship's Fifth Flight Test
#
# Layout Omarchy's wallpaper engine expects, per background:
#   backgrounds/N-name.jpg          still (the video's last frame)
#   backgrounds/intros/N-name.mp4   plays once on switch/login, then rests on the still
# There is deliberately no backgrounds/loops/: a loop there would play forever.
set -euo pipefail

src="${1:?source directory}"
out="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/backgrounds"
mkdir -p "$out/intros"

W=2560 H=1440
enc=(-an -c:v libx264 -preset slow -crf 21 -pix_fmt yuv420p -movflags +faststart)
fit="scale=$W:$H:force_original_aspect_ratio=increase:flags=lanczos,crop=$W:$H,setsar=1"

# make <name> <fps> <src> <shot1-start> <shot1-end> <shot1-slowdown> <shot2-start> <shot2-end> <shot2-slowdown>
# Shot 1 is the action, shot 2 the scene it settles into; they dissolve over $f seconds.
make() {
  local name=$1 fps=$2 id=$3 as=$4 ae=$5 aslow=$6 bs=$7 be=$8 bslow=$9
  local f=0.5 off frames knee ease
  off=$(awk "BEGIN{print ($ae-$as)*$aslow-$f}")

  # Ease out: over the last second of shot 2 the speed falls from 1x to 0.15x
  # (which stretches that second to ~2.2 s), so the motion glides to a stop
  # instead of freezing. framerate blends the stretched frames so it stays smooth.
  knee=$(awk "BEGIN{print ($be-$bs)*$bslow-1}")
  ease="setpts='if(lt(T\\,$knee)\\,T\\,$knee-log(1-0.85*min(T-$knee\\,1))/0.85)/TB',framerate=fps=$fps:interp_start=0:interp_end=255:scene=100,fps=$fps"

  ffmpeg -v error -y -ss "$as" -to "$ae" -i "$src/$id".* -ss "$bs" -to "$be" -i "$src/$id".* -filter_complex "
    [0:v]setpts=$aslow*(PTS-STARTPTS),fps=$fps,$fit[a];
    [1:v]setpts=$bslow*(PTS-STARTPTS),$ease,$fit[b];
    [a][b]xfade=transition=fade:duration=$f:offset=$off,format=yuv420p[v]" \
    -map '[v]' "${enc[@]}" "$out/intros/$name.mp4"

  # The still is exactly the last frame, so the video comes to rest on it.
  frames=$(ffprobe -v error -count_frames -select_streams v -show_entries stream=nb_read_frames -of csv=p=0 "$out/intros/$name.mp4")
  ffmpeg -v error -y -i "$out/intros/$name.mp4" -vf "select=eq(n\,$((frames-1)))" -frames:v 1 -q:v 2 "$out/$name.jpg"
}

F7=Pn6e1O5bEyA F5=hI9HQfCAw64
#    name               fps src  action: start end  slow  settle: start end  slow
make 1-chopsticks-catch 30  $F7  129.95 134.20 1          141.95 147.95 1
make 2-ascent           30  $F7  24.85  29.90  1          49.05  54.90  1
make 3-orbit            30  $F7  57.85  59.75  2          156.05 161.40 1
make 4-sunrise-catch    24  $F5  106.25 112.60 1          157.55 160.50 1
