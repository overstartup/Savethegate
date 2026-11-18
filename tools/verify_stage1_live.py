"""Prove which art Stage 1 actually renders in the served build.

Loads the game over HTTP (so assets resolve like the user's run), starts stage 0,
waits for the baked frames to finish loading, then reports for every sea skin:
  - does the body own a loaded frame image (AI art) or fall back to procedural art?
  - how many frame URLs the page requested
  - the per-set fps the renderer is using
Also saves a cast screenshot plus per-enemy close-ups.

Usage: python tools/verify_stage1_live.py <base_url> [outdir]
"""
import json
import os
import re
import sys
import time

from PIL import Image
from playwright.sync_api import sync_playwright

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE = sys.argv[1] if len(sys.argv) > 1 else "http://localhost:8200/play.html"
OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "stage1_live")
os.makedirs(OUT, exist_ok=True)

SKINS = ["crab", "jelly", "urchin", "lanternfin", "pirate", "turtle", "kraken"]
ROLES = ["goblin", "slime", "slimeSmall", "imp", "skeleton", "troll", "ogreBoss"]

SPAWN = """([skin, role, x, y]) => {
    const st = __game.state;
    const m = new Monster(role, x, y, 0, null, 1);
    m.skin = skin;
    m.x = x; m.y = y;
    m.speed = 0; m.pvx = 0; m.pvy = 0;
    m.hp = m.maxHp = 1e9;
    m._move = () => {};
    m.wander.a1 = 0; m.wander.a2 = 0;
    m.action = null; m.actionCd = 1e9; m.flock = null;
    m.spawnT = 1; m.age = 5;
    m.bzIntroT = 0;
    st.monsters.push(m);
    return { ok: true };
}"""

PROBE = """() => {
    const st = __game.state;
    return st.monsters.map((m) => ({
        skin: m.skin,
        hasFrameImg: !!m.frameImg,
        frameSrc: m.frameImg ? (m.frameImg.currentSrc || m.frameImg.src || '').split('/').pop() : null,
        frameReady: !!(m.frameImg && m.frameImg.complete && m.frameImg.naturalWidth > 0),
        animFit: m.animFit || null,
        spriteH: m.spriteH || null,
        noSprite: !!m.noSprite,
        proceduralSpecies: !!(typeof SPECIES !== 'undefined' && SPECIES[m.skin]),
    }));
}"""

CLEAR = """() => {
    const st = __game.state;
    st.tu = null;
    st.monsters.length = 0;
    st.corpses.length = 0;
    st.enemyBullets.length = 0;
    st.placePaused = true;
}"""

errors = []
req_anim = {}
bad = []

with sync_playwright() as p:
    browser = p.chromium.launch()
    page = browser.new_page(viewport={"width": 480, "height": 854}, device_scale_factor=2)
    page.on("pageerror", lambda exc: errors.append(str(exc)))

    def on_resp(resp):
        url = resp.url
        m = re.search(r"sprites/anim/([a-z]+)_(\d+)\.webp", url)
        if m:
            req_anim.setdefault(m.group(1), set()).add(int(m.group(2)))
        if resp.status >= 400:
            bad.append((resp.status, url.rsplit("/", 1)[-1]))

    page.on("response", on_resp)

    t0 = time.time()
    page.goto(BASE, wait_until="load")
    print("loaded in %.1fs" % (time.time() - t0))
    time.sleep(1.5)
    ov = page.query_selector("#nameOverlay")
    if ov and ov.is_visible():
        page.click("#nameSubmit")
        time.sleep(0.8)

    page.evaluate("__game.start(0)")
    time.sleep(2.0)
    for _ in range(12):
        if page.evaluate("__game.mode") != "LEVELUP":
            break
        page.evaluate("__game.pick(0)")
        time.sleep(0.15)

    # let every baked frame decode (lazy: bodies only start loading on screen)
    for i, skin in enumerate(SKINS):
        page.evaluate(SPAWN, [skin, ROLES[i], 120 + (i % 2) * 240, 300 + (i // 2) * 150])
    time.sleep(9.0)
    for _ in range(60):
        probe = page.evaluate(PROBE)
        if all(r["hasFrameImg"] and r["frameReady"] for r in probe if r["skin"] != "urchin"):
            break
        time.sleep(0.25)

    page.screenshot(path=os.path.join(OUT, "cast.png"))

    # close-ups: one enemy per capture, centred and steady
    crops = []
    for i, skin in enumerate(SKINS):
        page.evaluate(CLEAR)
        page.evaluate(SPAWN, [skin, ROLES[i], 240, 380])
        time.sleep(0.6)
        path = os.path.join(OUT, f"close_{skin}.png")
        page.screenshot(path=path)
        im = Image.open(path)
        box = (im.width // 2 - 260, int(im.height * 0.44) - 260, im.width // 2 + 260, int(im.height * 0.44) + 260)
        crop = im.crop(box)
        crop.resize((crop.width * 2, crop.height * 2), Image.LANCZOS).save(path)
        crops.append(path)

    probe = page.evaluate(PROBE)
    browser.close()

print(json.dumps({
    "base": BASE,
    "frames_requested": {k: sorted(v) for k, v in sorted(req_anim.items())},
    "http_errors": bad,
    "page_errors": errors,
    "bodies": probe,
}, indent=2))
print("saved to", OUT)
