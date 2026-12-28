// The painted enemies that play bitmap frames, and which frames to play. Every
// other species is drawn live by its rig (render/species*.js).
// side: 1 = the art looks to the right, so it is mirrored when walking left.
// rigged: true = the frames are one full cycle with moving limbs (12 frames, both
// feet down first), made by tools/walk_frames.py.
// stride: how far one cycle carries the body, in picture heights (printed by that
// script); the step speed comes from it, so a foot on the ground does not slide.
// Walkers without rigged frames get their steps
// from the renderer, which lifts the left and right leg in turn (crLegs).
// Sets marked * are made by tools/recolor_enemies.py.
const seq8 = [0, 1, 2, 3, 4, 5, 6, 7];
const seq12 = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];
const walk = [20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31];
const seq16 = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15];
export const ANIM_SPEC = {
  // sea
  crab: { fps: 10, frames: walk, rigged: true, stride: 0.42 },
  jelly: { fps: 10, frames: seq16 },
  lanternfin: { fps: 12, frames: walk, side: 1, rigged: true },
  pirate: { fps: 10, frames: walk, rigged: true, stride: 0.52 },
  turtle: { fps: 8, frames: walk, side: 1, rigged: true, stride: 0.41 },
  kraken: { fps: 9, frames: walk, rigged: true },
  // ice
  frostling: { fps: 10, frames: walk, rigged: true, stride: 0.59 },
  snowblob: { fps: 8, frames: seq16 },
  icebat: { fps: 16, frames: walk, rigged: true },
  wraith: { fps: 9, frames: walk, rigged: true },
  yeti: { fps: 10, frames: walk, rigged: true, stride: 0.37 },
  frostgiant: { fps: 9, frames: walk, rigged: true },
  // desert
  scarab: { fps: 10, frames: walk, rigged: true, stride: 0.51 },
  dustdevil: { fps: 8, frames: seq8 },
  vulture: { fps: 12, frames: walk, rigged: true },
  mummy: { fps: 10, frames: walk, rigged: true, stride: 0.47 },
  scorpion: { fps: 10, frames: walk, rigged: true, stride: 0.29 },
  sphinx: { fps: 9, frames: walk, rigged: true, stride: 0.31 },
  // crystal * (all but the fox)
  shardfox: { fps: 10, frames: walk, rigged: true, stride: 0.64 },
  mushling: { fps: 7, frames: seq8, side: 1 },
  moth: { fps: 16, frames: seq12, rigged: true },
  treant: { fps: 10, frames: seq12, rigged: true, stride: 0.54 },
  crystalgolem: { fps: 10, frames: seq12, rigged: true, stride: 0.34 },
  eldertreant: { fps: 9, frames: seq12, rigged: true },
  // fire *
  kobold: { fps: 10, frames: seq12, side: 1, rigged: true, stride: 0.85 },
  magma: { fps: 7, frames: seq8, side: 1 },
  firebat: { fps: 16, frames: seq12, rigged: true },
  emberknight: { fps: 10, frames: seq12, rigged: true, stride: 0.54 },
  drake: { fps: 10, frames: seq12, rigged: true, stride: 0.29 },
  dragon: { fps: 9, frames: seq12, rigged: true },
  // aviary *
  finch: { fps: 16, frames: seq12, rigged: true },
  egg: { fps: 7, frames: seq8, side: 1 },
  chick: { fps: 7, frames: seq8, side: 1 },
  toucan: { fps: 12, frames: seq12, rigged: true },
  owl: { fps: 9, frames: seq12, rigged: true },
  griffin: { fps: 9, frames: seq12, rigged: true, stride: 0.31 },
  phoenix: { fps: 12, frames: seq12, rigged: true },
  // gloom *
  gloomling: { fps: 10, frames: seq12, side: 1, rigged: true, stride: 0.85 },
  wisp: { fps: 7, frames: seq8, side: 1 },
  raven: { fps: 12, frames: seq12, rigged: true },
  witch: { fps: 9, frames: seq12, rigged: true },
  bramble: { fps: 10, frames: seq12, rigged: true, stride: 0.34 },
  shadowstag: { fps: 9, frames: seq12, rigged: true },
  // astral *
  starsprite: { fps: 10, frames: seq12, side: 1, rigged: true, stride: 0.85 },
  bloom: { fps: 5, frames: seq8 },
  comet: { fps: 16, frames: seq12, rigged: true },
  astral: { fps: 10, frames: seq12, rigged: true, stride: 0.54 },
  moongolem: { fps: 10, frames: seq12, rigged: true, stride: 0.34 },
  seraph: { fps: 9, frames: seq12, rigged: true, stride: 0.31 },
  // jungle * (its boss is a rig, and so is the whole clockwork stage)
  shroomkin: { fps: 10, frames: seq12, rigged: true, stride: 0.59 },
  sporeling: { fps: 8, frames: seq8 },
  glowmoth: { fps: 16, frames: seq12, rigged: true },
  tiki: { fps: 10, frames: seq12, rigged: true, stride: 0.47 },
  shroomgiant: { fps: 8, frames: seq12, side: 1, rigged: true, stride: 0.41 },
  // mountain *
  ram: { fps: 10, frames: seq12, rigged: true, stride: 0.59 },
  boulder: { fps: 8, frames: seq8 },
  pebble: { fps: 8, frames: seq8 },
  eagle: { fps: 12, frames: seq12, rigged: true },
  guard: { fps: 10, frames: seq12, rigged: true, stride: 0.54 },
  ogre: { fps: 10, frames: seq12, rigged: true, stride: 0.34 },
  mountainking: { fps: 9, frames: seq12, rigged: true },
  // deepwood * (its boss is a rig)
  boar: { fps: 10, frames: seq12, side: 1, rigged: true, stride: 0.85 },
  puff: { fps: 7, frames: seq8, side: 1 },
  spore: { fps: 7, frames: seq8, side: 1 },
  dragonfly: { fps: 16, frames: seq12, rigged: true },
  bonecrawler: { fps: 10, frames: seq12, rigged: true, stride: 0.54 },
  mossbear: { fps: 10, frames: seq12, rigged: true, stride: 0.37 },
};

// The same for the code-drawn walkers that take real steps (rigFoot), in body
// radii: twice the foot's reach / share of the cycle it stands.
export const RIG_STRIDE = { cogbot: 1.2, steamsoldier: 1.25, juggernaut: 0.85 };

// How each enemy gets around: walk, hop, fly, float or roll. Listed only where the
// species differs from the usual way of its type.
const MOVE_BY_TYPE = { slime: 'hop', slimeSmall: 'hop', imp: 'fly' };
const MOVE_BY_SKIN = {
  jelly: 'float', bloom: 'float', dustdevil: 'float', lanternfin: 'float',
  wraith: 'float', witch: 'float', owl: 'float', serpent: 'float',
  phoenix: 'fly', bonedragon: 'fly', gearball: 'roll', gear: 'roll',
};
export function moveStyle(m) {
  return MOVE_BY_SKIN[m.skin] || MOVE_BY_TYPE[m.type] || 'walk';
}
