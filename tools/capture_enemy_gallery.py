"""Screenshot all 12 stages of the built game for visual review.

For each stage it saves, at phone size:
  NN_<stage>_cast.png - every enemy of that stage plus its boss, walking
  NN_<stage>_play.png - the real game after some seconds of play
and one contact sheet of each kind: all_cast.png, all_play.png.

Usage: python tools/capture_enemy_gallery.py [outdir]
Run `node build-standalone.mjs` in game/ first, so play.html matches src/.
"""
import os
import sys

from PIL import Image
from playwright.sync_api import sync_playwright

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLAY = "file:///" + os.path.join(ROOT, "game", "play.html").replace("\\", "/").replace(" ", "%20")
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "enemy_gallery")
os.makedirs(OUT, exist_ok=True)
W, H = 480, 854

# Lays the cast out on a grid; vx makes the left column walk right and back.
CAST = """() => {
  const st = __game.state, cast = st.levelDef.cast;
  st.tu = null; st.monsters.length = 0; st.corpses.length = 0; st.enemyBullets.length = 0;
  const add = (role, x, y, vx) => {
    const m = new Monster(role, x, y, 0, null, 1);
    m.skin = cast[role]; m.x = x; m.y = y; m.vx = vx; m.speed = 0;
    m.hp = m.maxHp = 1e9; m._move = () => {};
    m.update = function (dt) { this.anim += dt * 2; };
    m.action = null; m.spawnT = 5; m.age = 5; m.bzIntroT = 0;
    Object.defineProperty(m, 'hitFlash', { get: () => 0, set() {} });
    st.monsters.push(m);
  };
  add('ogreBoss', 240, 290, 0);
  ['goblin', 'slime', 'slimeSmall', 'imp', 'skeleton', 'troll'].forEach((r, i) =>
    add(r, 90 + (i % 3) * 150, 430 + Math.floor(i / 3) * 110, [50, 0, -50][i % 3]));
}"""


def sheet(kind, files):
    im = Image.new("RGB", (W * 6, H * 2))
    for i, f in enumerate(files):
        im.paste(Image.open(f).convert("RGB").resize((W, H)), (i % 6 * W, i // 6 * H))
    im.save(os.path.join(OUT, f"all_{kind}.png"))


errors = []
with sync_playwright() as p:
    page = p.chromium.launch(args=["--allow-file-access-from-files"]).new_page(
        viewport={"width": W, "height": H}, device_scale_factor=2)
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.goto(PLAY)
    page.wait_for_timeout(2500)
    ov = page.query_selector("#nameOverlay")
    if ov and ov.is_visible():
        page.click("#nameSubmit")
        page.wait_for_timeout(500)
    shots = {"cast": [], "play": []}
    names = page.evaluate("STAGE_THEMES.map(t => t.id || t.cast.goblin)")
    for s, name in enumerate(names):
        for kind in shots:
            # play on until enough enemies are on screen; start again if the gate falls
            for _ in range(20):
                page.evaluate(f"__game.start({s * 10}); __game.state.tu = null")
                page.evaluate("for (let i = 0; i < 40 && __game.mode !== 'GAMEOVER'; i++) {"
                              " __game.sim(0.5); if (i > 7 && __game.state.monsters.filter(m => m.y > 120).length > 3) break; }")
                page.evaluate("while (__game.mode === 'LEVELUP') __game.pick(0)")
                if page.evaluate("__game.mode") == "PLAYING":
                    break
            else:
                errors.append(f"stage {s + 1}: gate always fell")
            if kind == "cast":
                page.evaluate(CAST)
            page.wait_for_timeout(250)
            f = os.path.join(OUT, f"{s + 1:02d}_{name}_{kind}.png")
            page.screenshot(path=f)
            shots[kind].append(f)
    for kind, files in shots.items():
        sheet(kind, files)
print("saved to", OUT, "| page errors:", errors or "none")
sys.exit(1 if errors else 0)
