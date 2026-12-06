for f in *.wav; do ffmpeg -i "$f" -ac 1 -ar 16000 -sample_fmt s16 "converted_$f"; done
