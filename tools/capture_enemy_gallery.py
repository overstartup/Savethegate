"""Capture the live enemy cast at gameplay scale for visual review.

Starts each stage through the real game, dismisses level-up cards, freezes the
spawned bodies and lays them out on a grid, then saves:
  <stage>_cast.png   - whole cast at true in-game size
  <stage>_boss.png   - boss close-up
  <stage>_single.png - one mid-cast enemy, cropped and upscaled 3x

Usage: python tools/capture_enemy_gallery.py [outdir]
Requires a prior `node game/build-standalone.mjs` so play.html matches src/.
"""
import os
import sys
import time

from PIL import Image
from playwright.sync_api import sync_playwright

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLAY = "file:///" + os.path.join(ROOT, "game", "play.html").replace("\\", "/")
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "enemy_gallery")
os.makedirs(OUT, exist_ok=True)

STAGES = [
    (0, "sea", ["crab", "jelly", "urchin", "lanternfin", "pirate", "turtle", "kraken"]),
    (10, "ice", ["frostling", "snowblob", "snowblob", "icebat", "wraith", "yeti", "frostgiant"]),
    (30, "crystal", ["shardfox", "mushling", "mushling", "moth", "treant", "crystalgolem", "eldertreant"]),
    (40, "fire", ["kobold", "magma", "magma", "firebat", "emberknight", "drake", "dragon"]),
]
ROLES = ["goblin", "slime", "slimeSmall", "imp", "skeleton", "troll", "ogreBoss"]

SPAWN = """([skin, role, x, y, boss]) => {
    const st = __game.state;
    const m = new Monster(role, x, y, 0, null, 1);
    m.skin = skin;
    m.x = x; m.y = y;
    // freeze: pin the body, stop steering and signature moves
    m.speed = 0; m.pvx = 0; m.pvy = 0;
    m.hp = m.maxHp = 1e9;
    m._move = () => {};
    m.wander.a1 = 0; m.wander.a2 = 0;
    m.action = null; m.actionCd = 1e9; m.flock = null;
    m.spawnT = 1; m.age = 5;
    m.bzIntroT = 0;
    st.monsters.push(m);
    return { x: m.x, y: m.y, r: m.r, boss: !!m.boss };
}"""

CLEAR = """() => {
    const st = __game.state;
    st.tu = null;
    st.monsters.length = 0;
    st.corpses.length = 0;
    st.enemyBullets.length = 0;
    // freeze the whole battlefield: no player fire, no wave director, no
    // bodies drifting while the screenshot is taken
    st.placePaused = true;
}"""


def dismiss_levelups(page, tries=12):
    for _ in range(tries):
        if page.evaluate("__game.mode") != "LEVELUP":
            return
        page.evaluate("__game.pick(0)")
        time.sleep(0.15)


def crop_zoom(path, box, zoom=3):
    im = Image.open(path)
    x, y, w, h = box
    crop = im.crop((x, y, x + w, y + h))
    crop.resize((crop.width * zoom, crop.height * zoom), Image.LANCZOS).save(path)


with sync_playwright() as p:
    browser = p.chromium.launch()
    page = browser.new_page(viewport={"width": 480, "height": 854}, device_scale_factor=2)
    page.on("pageerror", lambda exc: print("[PAGE ERROR]", exc))
    page.on("console", lambda msg: msg.type == "error" and print("[CONSOLE]", msg.text))
    page.goto(PLAY)
    time.sleep(1.5)
    ov = page.query_selector("#nameOverlay")
    if ov and ov.is_visible():
        page.click("#nameSubmit")
        time.sleep(0.8)

    for stage_idx, slug, skins in STAGES:
        page.evaluate(f"__game.start({stage_idx})")
        time.sleep(3.0)
        dismiss_levelups(page)
        page.evaluate(CLEAR)
        time.sleep(0.3)

        boss_skin = skins[-1]
        mobs = skins[:-1]
        # 2 columns x 3 rows, clear of the HUD and the boss hp banner
        for i, skin in enumerate(mobs[:6]):
            x = 120 + (i % 2) * 240
            y = 300 + (i // 2) * 150
            page.evaluate(SPAWN, [skin, ROLES[i], x, y, False])
        page.evaluate(SPAWN, [boss_skin, "ogreBoss", 240, 380, True])
        time.sleep(0.7)
        page.screenshot(path=os.path.join(OUT, f"{stage_idx+1:02d}_{slug}_cast.png"))

        # boss alone, pinned mid-screen
        page.evaluate(CLEAR)
        info = page.evaluate(SPAWN, [boss_skin, "ogreBoss", 240, 430, True])
        time.sleep(0.6)
        page.screenshot(path=os.path.join(OUT, f"{stage_idx+1:02d}_{slug}_boss.png"))

        # one mid-cast enemy at true size, cropped + upscaled for inspection
        page.evaluate(CLEAR)
        mid = mobs[min(3, len(mobs) - 1)]
        info = page.evaluate(SPAWN, [mid, ROLES[4], 240, 360, False])
        time.sleep(0.5)
        single = os.path.join(OUT, f"{stage_idx+1:02d}_{slug}_single.png")
        page.screenshot(path=single)
        half = int(max(80, info["r"] * 3.2) * 2)
        crop_zoom(single, (480 - half, 720 - half, half * 2, half * 2), zoom=2)

    browser.close()
print("Gallery saved to", OUT)
