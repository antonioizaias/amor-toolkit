import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

LARGURA, ALTURA, LADO = 720, 540, 192
PASTA = Path(__file__).resolve().parents[2] / 'amor-app' / 'assets' / 'exercises' / 'v2'


def quadro(video):
    dados = subprocess.run(
        ['ffmpeg', '-v', 'error', '-ss', '1.5', '-i', str(video), '-frames:v', '1',
         '-vf', f'scale={LARGURA}:{ALTURA}', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'],
        capture_output=True, check=True).stdout
    return np.frombuffer(dados, np.uint8).reshape(ALTURA, LARGURA, 3)


def recorte(imagem):
    figura = imagem.max(2) > 70
    colunas = np.where(figura.sum(0) > 4)[0]
    linhas = np.where(figura.sum(1) > 4)[0]
    x0, x1, y0, y1 = colunas[0], colunas[-1] + 1, linhas[0], linhas[-1] + 1
    lado = max(int(max(x1 - x0, y1 - y0) * 1.08), 300)
    esquerda = round((x0 + x1 - lado) / 2)
    topo = round((y0 + y1 - lado) / 2)
    if lado <= LARGURA:
        esquerda = min(max(esquerda, 0), LARGURA - lado)
    if lado <= ALTURA:
        topo = min(max(topo, 0), ALTURA - lado)
    acima, abaixo = (tuple(int(v) for v in np.median(faixa.reshape(-1, 3), 0))
                     for faixa in (imagem[:6], imagem[-6:]))
    saida = Image.new('RGB', (lado, lado), acima)
    saida.paste(abaixo, (0, lado // 2, lado, lado))
    saida.paste(Image.fromarray(imagem), (-esquerda, -topo))
    return saida.resize((LADO, LADO), Image.LANCZOS)


def gerar(video):
    capa = video.with_suffix('.jpg')
    if capa.exists() and capa.stat().st_mtime >= video.stat().st_mtime:
        return 0
    recorte(quadro(video)).save(capa, quality=82)
    return 1


videos = sorted(PASTA.glob('*.mp4'))
with ThreadPoolExecutor(4) as fila:
    print(f'{sum(fila.map(gerar, videos))} capas geradas para {len(videos)} vídeos')
