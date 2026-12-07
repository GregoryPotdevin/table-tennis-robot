"""Captures d'écran de la page 3D (site/index.html) pour le README.
Usage : python3 captures.py   (depuis outils/, nécessite playwright + chromium)"""
import asyncio, os, mimetypes
from playwright.async_api import async_playwright
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
THREE = os.environ.get('THREE_DIR')  # dossier node_modules/three local, sinon le CDN
OUT = os.path.join(ROOT, 'docs', 'img')

async def main():
    os.makedirs(OUT, exist_ok=True)
    async with async_playwright() as p:
        b = await p.chromium.launch(args=["--use-gl=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"])
        pg = await b.new_page(viewport={"width": 1100, "height": 1000})
        errs = []; pg.on("pageerror", lambda e: errs.append(str(e)))
        async def h(route):
            url = route.request.url
            if THREE and 'cdn.jsdelivr.net/npm/three@0.160.0/' in url:
                f = os.path.join(THREE, url.split('three@0.160.0/')[1].split('?')[0])
            else:
                f = os.path.join(ROOT, 'site', url.split('http://loc/')[1].split('?')[0])
            if os.path.isfile(f): await route.fulfill(path=f, content_type=mimetypes.guess_type(f)[0] or 'application/octet-stream')
            else: await route.fulfill(status=404, body='')
        await pg.route("http://loc/**", h)
        if THREE: await pg.route("https://cdn.jsdelivr.net/**", h)
        await pg.goto("http://loc/index.html"); await pg.wait_for_timeout(9000)
        await pg.click("#v9"); await pg.wait_for_timeout(2500)
        await pg.screenshot(path=f"{OUT}/v09_pieces.png")
        await pg.click("#play"); await pg.wait_for_timeout(2500)
        await pg.screenshot(path=f"{OUT}/v09_fonctionnement.png")
        await pg.check("#wires"); await pg.wait_for_timeout(2000)
        await pg.screenshot(path=f"{OUT}/v09_cablage.png")
        await pg.click("#v8"); await pg.wait_for_timeout(2500)
        await pg.screenshot(path=f"{OUT}/v08.png")
        print('erreurs:', errs[:5])
        await b.close()
asyncio.run(main())
