"""Contact sheet of a single enemy over time - shows whether the rig actually
animates, and whether the motion reads cleanly.

Spawns one skin, lets it walk, grabs N timed frames, crops around it and tiles
them into <outdir>/<skin>_strip.png (left to right = time).

Usage: python tools/capture_motion_strip.py [skin ...]
"""
import os
import sys

from PIL import Image
from playwright.sync_api import sync_playwright

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE = "http://127.0.0.1:8200/play.html"
OUT = os.path.join(ROOT, "stage1_motion")
os.makedirs(OUT, exist_ok=True)

SKINS = sys.argv[1:] or ["crab", "jelly", "kraken"]
ROLE = {"crab": "goblin", "jelly": "slime", "urchin": "slimeSmall", "lanternfin": "imp",
        "pirate": "skeleton", "turtle": "troll", "kraken": "ogreBoss"}
FRAMES = 6
GAP_MS = 90

SETUP = """([skin, role, x, y]) => {
    const st = __game.state;
    st.tu = null; st.monsters.length = 0; st.corpses.length = 0; st.enemyBullets.length = 0;
    st.placePaused = true;
    const m = new Monster(role, x, y, 0, null, 1);
    m.skin = skin; m.x = x; m.y = y;
    m.speed = 8; m.vx = 24; m.pvx = 0; m.pvy = 0;
    m.hp = m.maxHp = 1e9;
    m._move = () => {};
    m.action = null; m.actionCd = 1e9; m.flock = null;
    m.spawnT = 1; m.age = 5; m.bzIntroT = 0;
    st.monsters.push(m);
    return { r: m.r };
}"""

with sync_playwright() as p:
    browser = p.chromium.launch()
    page = browser.new_page(viewport={"width": 480, "height": 854}, device_scale_factor=2)
    page.on("pageerror", lambda e: print("[PAGE ERROR]", e))
    page.goto(BASE, wait_until="load")
    page.wait_for_timeout(1500)
    ov = page.query_selector("#nameOverlay")
    if ov and ov.is_visible():
        page.click("#nameSubmit")
        page.wait_for_timeout(600)
    page.evaluate("__game.start(0)")
    page.wait_for_timeout(1500)
    for _ in range(12):
        if page.evaluate("__game.mode") != "LEVELUP":
            break
        page.evaluate("__game.pick(0)")
        page.wait_for_timeout(120)

    for skin in SKINS:
        info = page.evaluate(SETUP, [skin, ROLE[skin], 240, 380])
        page.wait_for_timeout(500)
        shots = []
        for _ in range(FRAMES):
            path = os.path.join(OUT, f"_{skin}_{len(shots)}.png")
            page.screenshot(path=path)
            shots.append(path)
            page.wait_for_timeout(GAP_MS)
        # crop a fixed window around the spawn point, then tile
        box = 150
        ims = []
        for s in shots:
            im = Image.open(s)
            cx, cy = im.width // 2, int(im.height * 0.45)
            ims.append(im.crop((cx - box, cy - box, cx + box, cy + box)))
            os.remove(s)
        strip = Image.new("RGB", (box * 2 * len(ims), box * 2), (10, 24, 32))
        for i, im in enumerate(ims):
            strip.paste(im, (i * box * 2, 0))
        strip.save(os.path.join(OUT, f"{skin}_strip.png"))
        print("wrote", os.path.join(OUT, f"{skin}_strip.png"))
    browser.close()
