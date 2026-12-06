afa@rafa-Inspiron-5502:~/Documents/Projetos/Snes/OlhosCapolei/OlhosCapolei/OlhosCapolei/assets/sons$ for f in sfx_water_shot sfx_toing sfx_stone_hit sfx_wood_hit sfx_iron_hit sfx_lightsaber_swoosh; do     ffmpeg -y -i "wav/${f}.wav" -ac 1 -ar 16000 -sample_fmt s16 "assets/sfx_clean/${f}.wav"; done

