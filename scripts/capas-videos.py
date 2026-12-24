import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

VIDEOS = Path(__file__).resolve().parents[2] / 'amor-app' / 'assets' / 'exercises'


def gerar(video):
    capa = video.with_suffix('.jpg')
    if capa.exists() and capa.stat().st_mtime >= video.stat().st_mtime:
        return 0
    subprocess.run(
        ['ffmpeg', '-v', 'error', '-y', '-i', str(video), '-frames:v', '1',
         '-vf', 'scale=480:360:flags=lanczos', '-q:v', '4', str(capa)],
        check=True)
    return 1


videos = sorted(VIDEOS.glob('*.mp4'))
with ThreadPoolExecutor(4) as fila:
    print(f'{sum(fila.map(gerar, videos))} capas geradas para {len(videos)} vídeos')
