// Builds play.html â€” a single self-contained file that runs by double-click (file://).
import { readFileSync, writeFileSync } from 'fs';

const ORDER = [
  'src/config.js', 'src/lang/common.js', 'src/lang/menus.js', 'src/lang/pages.js', 'src/lang/game.js', 'src/lang/data.js',
  'src/lang/bosses.js', 'src/lang/stagefx.js', 'src/lang/tutorial.js', 'src/lang/armory2.js', 'src/lang/stars.js', 'src/lang/challenge.js', 'src/i18n.js',
  'src/data/monsters.js', 'src/data/waves.js', 'src/data/levels.js', 'src/data/shop.js', 'src/data/upgrades.js', 'src/data/save.js', 'src/data/anim_spec.js',
  'src/input.js', 'src/entities/player.js', 'src/entities/spell.js',
  'src/entities/monster.js', 'src/entities/obstacle.js', 'src/entities/gate.js', 'src/entities/angel.js',
  'src/entities/enemyBullet.js', 'src/entities/ship.js',
  'src/entities/wall.js', 'src/entities/turret.js',
  'src/systems/flocks.js', 'src/systems/bosses.js', 'src/systems/spawner.js', 'src/systems/abilities.js', 'src/systems/collision.js', 'src/systems/particles.js',
  'src/render/creatures.js', 'src/render/species.js', 'src/render/species_A.js', 'src/render/species_B.js', 'src/render/species_C.js', 'src/render/species_D.js', 'src/render/scenery.js', 'src/render/stageset.js', 'src/render/gate.js', 'src/render/hero.js', 'src/render/gun.js', 'src/render/units.js', 'src/render/atmosphere.js', 'src/systems/runUpgrades.js', 'src/systems/stagefx.js',
  'src/systems/audio.js', 'src/systems/ads.js', 'src/systems/iap.js', 'src/systems/backend.js', 'src/systems/rewards.js', 'src/systems/challenge.js',
  'src/ui/coinFx.js', 'src/ui/hud.js', 'src/ui/levelStars.js', 'src/ui/screens.js', 'src/ui/challengeUi.js', 'src/ui/announce.js', 'src/systems/tutorial.js', 'src/main.js',
];

const seen = new Set();
let code = '';
for (const f of ORDER) {
  let src = readFileSync(f, 'utf8')
    .split('\n')
    .filter(l => !l.trim().startsWith('import '))
    .map(l => l.replace(/^export /, ''))
    // dedupe identical top-level helper lines (e.g. const rand = ...)
    .filter(l => {
      const t = l.trim();
      if (/^const (rand|pick) = /.test(t)) {
        if (seen.has(t)) return false;
        seen.add(t);
      }
      return true;
    })
    .join('\n');
  code += `\n// ===== ${f} =====\n${src}\n`;
}

// Images, sprites and animation frames are NOT inlined: the game loads them by
// path from assets/ next to this file (the source already does this). Only the
// three small fonts and the favicon stay inline, because browsers block font
// files opened from file://.
const FONT_FILES = ['assets/fonts/luckiest-guy.woff2', 'assets/fonts/fredoka.woff2', 'assets/fonts/noto-sans-arabic.woff2'];
const fontData = Object.fromEntries(FONT_FILES.map(f => [f, `data:font/woff2;base64,${readFileSync(f).toString('base64')}`]));
const faviconDataUri = `data:image/png;base64,${readFileSync('favicon.png').toString('base64')}`;

const html = readFileSync('index-dev.html', 'utf8')
  .replace("url('assets/fonts/luckiest-guy.woff2')", `url('${fontData['assets/fonts/luckiest-guy.woff2']}')`)
  .replace("url('assets/fonts/fredoka.woff2')", `url('${fontData['assets/fonts/fredoka.woff2']}')`)
  .replace("url('assets/fonts/noto-sans-arabic.woff2')", `url('${fontData['assets/fonts/noto-sans-arabic.woff2']}')`)
  .replace('href="favicon.png"', `href="${faviconDataUri}"`)
  .replace('<script type="module" src="src/main.js"></script>',
           `<script>
"use strict";
${code}
</script>`);
writeFileSync('play.html', html); writeFileSync('index.html', html);
console.log('Built play.html,', html.length, 'bytes');
