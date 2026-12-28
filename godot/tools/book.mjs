// Copies the old game's rules, level list and words (4 languages) into godot/data. Run: node godot/tools/book.mjs
import { writeFileSync, copyFileSync } from 'node:fs';
const src = new URL('../../game/src/', import.meta.url);
const get = (f) => import(new URL(f, src));
const { CONFIG } = await get('config.js');
const { LEVELS, STAGE_THEMES, WEAPONS } = await get('data/levels.js');
const { UNITS, UNIT_ORDER } = await get('data/upgrades.js');
const { COIN_PACKS } = await get('data/shop.js');
const { AB_LIST } = await get('systems/abilities.js');
const { MISSIONS } = await get('systems/rewards.js');

const words = {};
for (const f of ['common', 'menus', 'pages', 'game', 'data', 'bosses', 'stagefx', 'tutorial', 'armory2', 'stars', 'challenge'])
  for (const table of Object.values(await get(`lang/${f}.js`))) Object.assign(words, table);
// One big 3D enemy stands for three small flat ones, so a chain of 25 kills is a chain of 8.
words['m.howto.fever'] = Object.fromEntries(Object.entries(words['m.howto.fever']).map(([k, v]) => [k, v.replace('25', '8')]));
words['g.chain20'] = Object.fromEntries(Object.entries(words['g.chain20']).map(([k, v]) => [k, v.replace('20', '7')]));
const w = (key, en, de, ar, fa) => { words[key] = { en, de, ar, fa }; };
w('n.hero0', 'RANGER', 'WALDLÄUFER', 'الرامي', 'کماندار');
w('n.hero0.d', 'Fast bow, fires from far', 'Schneller Bogen, trifft von weitem', 'قوس سريع يصيب من بعيد', 'کمان سریع، از دور می‌زند');
w('n.hero0.s', 'Arrow fan', 'Pfeil-Fächer', 'مروحة سهام', 'بارش تیر');
w('n.hero1', 'WARLORD', 'KRIEGSHERR', 'أمير الحرب', 'سردار');
w('n.hero1.d', 'Throws heavy axes through many enemies', 'Wirft schwere Äxte durch viele Gegner', 'يرمي فؤوسًا ثقيلة تخترق الأعداء', 'تبرهای سنگین پرت می‌کند که از چند دشمن رد می‌شوند');
w('n.hero1.s', 'Axe storm', 'Axtsturm', 'عاصفة الفؤوس', 'توفان تبر');
w('n.hero2', 'FROST MAGE', 'FROSTMAGIER', 'ساحر الصقيع', 'جادوگر یخ');
w('n.hero2.d', 'Ice magic, slows enemies', 'Eismagie, bremst Gegner', 'سحر جليدي يبطئ الأعداء', 'جادوی یخ، دشمن را کند می‌کند');
w('n.hero2.s', 'Freeze all', 'Alles einfrieren', 'تجميد الكل', 'انجماد همه');
w('n.hero3', 'NIGHTFALL', 'NACHTFALL', 'حلول الليل', 'شب‌هنگام');
w('n.hero3.d', 'Throws knives very fast', 'Wirft sehr schnell Messer', 'يرمي السكاكين بسرعة كبيرة', 'خیلی سریع چاقو پرت می‌کند');
w('n.hero3.s', 'Shadow dash', 'Schatten-Sprung', 'اندفاع الظل', 'جهش سایه');
w('n.choose', 'CHOOSE YOUR HERO', 'WÄHLE DEINEN HELDEN', 'اختر بطلك', 'قهرمانت را انتخاب کن');
w('n.locked', 'Finish stage {n} first', 'Schaffe zuerst Gebiet {n}', 'أكمل المرحلة {n} أولاً', 'اول مرحله {n} را تمام کن');
w('n.march', 'RUN AND OPEN THE GATE', 'LAUF UND ÖFFNE DAS TOR', 'اركض وافتح البوابة', 'بدو و دروازه را باز کن');
w('n.open', 'The gate is open!', 'Das Tor ist offen!', 'البوابة مفتوحة!', 'دروازه باز شد!');
w('n.defend', 'HOLD THE GATE', 'HALTE DAS TOR', 'احمِ البوابة', 'از دروازه نگهبانی کن');
w('n.need2march', '★★ Keep half of your blood', '★★ Behalte die Hälfte deines Blutes', '★★ احتفظ بنصف دمك', '★★ نیمی از خونت را نگه دار');
w('n.continue', 'CONTINUE', 'WEITER', 'متابعة', 'ادامه');
w('n.resume', 'RESUME', 'WEITER', 'استئناف', 'ادامه بازی');
w('n.moveHint', 'Your hero follows your thumb', 'Dein Held folgt deinem Daumen', 'بطلك يتبع إبهامك', 'قهرمانت دنبال انگشتت می‌آید');
w('n.shootHint', 'Get close to the enemies', 'Geh nah an die Gegner heran', 'اقترب من الأعداء', 'به دشمن‌ها نزدیک شو');

const slug = (s) => s.toLowerCase().replace(/'/g, '').replace(/[^a-z]+/g, '_');
const levels = LEVELS.map((l) => ({ name: 'd.lvl.' + slug(l.name), attackers: l.attackers, spawns: l.spawns, speed: l.speed, boss: !!l.boss, moving: !!l.movingObstacles }));
const stages = STAGE_THEMES.map((s) => ({ name: 'd.stage.' + slug(s.name), cast: s.cast, tint: s.monsterTint, sky: s.sky }));
for (const x of [...levels, ...stages]) if (!words[x.name]) throw new Error('no words for ' + x.name);
for (const s of stages) if (!words['d.boss.' + s.cast.ogreBoss]) throw new Error('no boss name ' + s.cast.ogreBoss);

const key = {}; // which word a unit or stat shows: found by its English text
for (const k in words) (key[words[k].en] ??= []).push(k);
const find = (text, start) => { const k = (key[text] || []).find((x) => x.startsWith(start)); if (!k) throw new Error(`no word ${start} ${text}`); return k; };
const units = UNIT_ORDER.map((id) => {
  const u = UNITS[id];
  return { id, name: find(u.name, 'd.unit.'), role: find(u.role, 'd.role.'), color: u.color, abilities: AB_LIST[id],
    stats: Object.entries(u.stats).map(([s, v]) => ({ id: s, label: find(v.label, 'd.stat.'), desc: find(v.desc, 'd.desc.'), per: v.per, add: v.fmt === 'add', unit: v.unitKey || '', base: v.base })) };
});
const { economy, difficulty, waves, gate, helpers, ads, ship } = CONFIG;
const missions = Object.fromEntries(Object.entries(MISSIONS).map(([k, m]) => [k, { goals: k === 'kills' ? [50, 85, 130] : m.goals, coins: m.coins }]));
const book = { economy, difficulty, waves, gate, helpers, ads, ship, missions, units, levels, stages, packs: COIN_PACKS.map(({ id, coins, price, color }) => ({ id, coins, price, color })) };
writeFileSync(new URL('../data/book.json', import.meta.url), JSON.stringify(book));
writeFileSync(new URL('../data/words.json', import.meta.url), JSON.stringify(words));

copyFileSync(new URL('../../game/assets/fonts/noto-sans-arabic.woff2', import.meta.url), new URL('../assets/fonts/noto-sans-arabic.woff2', import.meta.url));
console.log(Object.keys(words).length, 'words', levels.length, 'levels', JSON.stringify(book).length, 'bytes');
