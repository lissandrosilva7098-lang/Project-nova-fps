"""Baixa o arquivo de um link público do SwissTransfer usando um Chromium headless.

Uso: python3 -I ci/baixar_swisstransfer.py <url_da_transferencia> <arquivo_destino> <pasta_temporaria>

Abre a página, aperta "Download" e pega o endereço real do download. Tenta primeiro
baixar esse endereço com o curl (com retomada); se não der, deixa o próprio navegador
baixar até o fim. Nunca imprime o endereço completo (pode ter token), só o host.
"""
import os
import shutil
import subprocess
import sys
import time
from urllib.parse import urlparse

from playwright.sync_api import sync_playwright

url, destino, tmp = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(tmp, exist_ok=True)


def notice(msg: str) -> None:
    print(f"::notice::{msg}", flush=True)


with sync_playwright() as p:
    browser = p.chromium.launch(downloads_path=tmp)
    ctx = browser.new_context(accept_downloads=True, locale="en-GB")
    page = ctx.new_page()
    page.goto(url, wait_until="networkidle", timeout=120_000)
    print("Título da página:", page.title(), flush=True)
    botao = page.get_by_role("button", name="Download", exact=True)
    if botao.count() == 0:
        botao = page.get_by_role("button", name="Download all")
    with page.expect_download(timeout=600_000) as info:
        botao.first.click()
    dl = info.value
    real = dl.url
    print("Nome sugerido:", dl.suggested_filename, "| host:", urlparse(real).hostname, flush=True)
    cookies = "; ".join(f"{c['name']}={c['value']}" for c in ctx.cookies(real))

    ok = False
    if real.startswith("http"):
        dl.cancel()
        cmd = ["curl", "--fail", "--location", "--retry", "8", "--retry-delay", "10",
               "--retry-all-errors", "-C", "-", "--silent", "--show-error", "-o", destino, real]
        if cookies:
            cmd[1:1] = ["-H", f"Cookie: {cookies}"]
        for tentativa in range(3):
            r = subprocess.run(cmd)
            if r.returncode == 0:
                ok = True
                break
            print(f"curl falhou (código {r.returncode}), tentativa {tentativa + 1}", flush=True)
            time.sleep(15)
    if not ok:
        print("Baixando pelo próprio navegador...", flush=True)
        if os.path.exists(destino):
            os.remove(destino)
        with page.expect_download(timeout=600_000) as info2:
            botao.first.click()
        dl2 = info2.value
        caminho = dl2.path()  # espera terminar
        if dl2.failure():
            raise SystemExit(f"Download falhou no navegador: {dl2.failure()}")
        shutil.move(caminho, destino)
    browser.close()

tam = os.path.getsize(destino)
notice(f"Zip dos assets baixado do SwissTransfer: {tam} bytes")
