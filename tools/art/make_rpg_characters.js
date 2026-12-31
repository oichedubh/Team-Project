// Turns the hand-written SVG pictures for game 7, Lanternmoor (tools/art/rpg/*.svg)
// into PNGs: the hero's portrait, the monsters, the battle backdrop and the
// start menu box. A web browser does the drawing, because Godot's own SVG
// reader can't do everything these use.
//
// Needs Node.js with Playwright. Run from the repository root:
//     node tools/art/make_rpg_characters.js
// Run make_rpg_town_art.py first: the start menu box uses its church.
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const IN = path.join(__dirname, 'rpg');
const OUT = path.join(__dirname, '../../game/assets/images/rpg');
const PICTURES = { hero: 'portrait_hero', bogling: 'monster_bogling', gloomcap: 'monster_gloomcap', thornhide: 'monster_thornhide', moor_dusk: 'battle_moor' };

const uri = (file, type) => `data:${type};base64,${fs.readFileSync(file).toString('base64')}`;

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  const shot = async (html, w, h, file) => {
    await page.setViewportSize({ width: w, height: h });
    await page.setContent(`<style>body{margin:0}svg{display:block}img{position:absolute}</style>${html}`);
    await page.screenshot({ path: file, omitBackground: true });
    console.log(path.basename(file), w, h);
  };
  for (const [name, out] of Object.entries(PICTURES)) {
    const svg = fs.readFileSync(path.join(IN, `${name}.svg`), 'utf8');
    const [, w, h] = svg.match(/viewBox="0 0 (\d+) (\d+)"/);
    await shot(svg, +w, +h, path.join(OUT, `${out}.png`));
  }
  // Small ones to walk about on the map.
  for (const [name, width] of [['bogling', 68], ['gloomcap', 64], ['thornhide', 150]]) {
    const svg = fs.readFileSync(path.join(IN, `${name}.svg`), 'utf8');
    const [, w, h] = svg.match(/viewBox="0 0 (\d+) (\d+)"/);
    const height = Math.round(width * h / w);
    await shot(svg.replace(/width="\d+" height="\d+"/, `width="${width}" height="${height}"`), width, height, path.join(OUT, `map_${name}.png`));
  }
  // The start menu box: the hero in front of the church at dusk.
  const svg = (name) => uri(path.join(IN, `${name}.svg`), 'image/svg+xml');
  await shot(`<img src="${svg('moor_dusk')}" style="left:-20px;top:-60px;width:760px">
    <img src="${uri(path.join(OUT, 'prop_church.png'), 'image/png')}" style="left:10px;top:18px;width:340px">
    <img src="${svg('hero')}" style="left:290px;top:-6px;width:330px">`, 608, 360, path.join(OUT, '../ui/rpg_box.png'));
  await browser.close();
})();
