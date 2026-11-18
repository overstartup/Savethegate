"""Measure how big each procedural species rig draws, in units of its own r.

The rigs in render/species.js are authored in r-units but each one fills a
different share of that space. This renders each species once at a known r on a
transparent canvas, finds the inked bounding box, and prints the width/height in
r so gameplay can scale a rig to a sensible footprint.

Usage: python tools/measure_species_ink.py [names...]
"""
import json
import os
import sys

from playwright.sync_api import sync_playwright

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PAGE = "http://127.0.0.1:8200/_species_preview.html"

NAMES = sys.argv[1:] or ["crab", "jelly", "urchin", "lanternfin", "pirate", "turtle", "kraken"]
R = 20

PROBE = """([names, r]) => {
  const cv = document.createElement('canvas');
  const pad = r * 3;
  cv.width = cv.height = Math.ceil(r * 6);
  const ctx = cv.getContext('2d');
  const SP = window.SPECIES, out = {};
  for (const name of names) {
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.clearRect(0, 0, cv.width, cv.height);
    ctx.translate(cv.width / 2, cv.height / 2);
    const m = { r, x: 0, y: 0, anim: 1.7, seed: 2, squish: 0, vx: 20, type: 'goblin', skin: name, action: null };
    const c = SP[name].colors || {};
    const pal = { primary: c.primary || '#5cc8e8', light: c.primary || '#5cc8e8', shade: c.dark || '#123', dark: c.dark || '#123', glow: c.glow || '#fff', rim: c.glow || '#fff' };
    SP[name].draw(ctx, m, pal, 1.7, { x: 0, y: 1 });
    const d = ctx.getImageData(0, 0, cv.width, cv.height).data;
    let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
    for (let y = 0; y < cv.height; y++) {
      for (let x = 0; x < cv.width; x++) {
        if (d[(y * cv.width + x) * 4 + 3] > 8) {
          if (x < x0) x0 = x; if (x > x1) x1 = x;
          if (y < y0) y0 = y; if (y > y1) y1 = y;
        }
      }
    }
    out[name] = {
      w: (x1 - x0 + 1) / r,
      h: (y1 - y0 + 1) / r,
      // offsets of the ink box from the rig origin, in r
      left: (x0 - cv.width / 2) / r,
      right: (x1 - cv.width / 2) / r,
      top: (y0 - cv.height / 2) / r,
      bottom: (y1 - cv.height / 2) / r,
    };
  }
  return out;
}"""

with sync_playwright() as p:
    browser = p.chromium.launch()
    page = browser.new_page()
    page.on("pageerror", lambda e: print("[PAGE ERROR]", e))
    page.goto(PAGE)
    page.wait_for_timeout(1200)
    res = page.evaluate(PROBE, [NAMES, R])
    browser.close()

print(json.dumps(res, indent=2))
