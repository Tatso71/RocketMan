import { mkdirSync, readFileSync, writeFileSync, existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { resolve } from 'node:path';

const root = fileURLToPath(new URL('../../', import.meta.url));
const entries = {};
const add = (id, name, body) => { entries[id] = { name, body }; };
const p = (d, fill, extra = '') => `<path d="${d}" fill="${fill}" ${extra}/>`;
const rect = (x, y, w, h, fill) => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="2" fill="${fill}"/>`;
const circle = (x, y, r, fill) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}"/>`;
const line = d => p(d, 'none');
const bolt = p('M36 14 22 34h11l-5 17 16-23H33z', '#ffe289');
const housing = rect(9, 19, 46, 34, '#91acb4') + p('M9 19 20 10h25l10 9z', '#d7e5e6') + rect(15, 25, 34, 23, '#24484f');

add('bedrock', 'Roccia compatta', p('m8 27 15-15 24 5 10 23-17 16-27-7z', '#647582') + p('m23 12 8 23 16-18 10 23-26-5 9 21', '#a6b6bf') + line('M12 37h14m10 9h14m-26-22 15 4') + p('M24 33h17v16H24z', '#d6c58c') + p('M28 33v-5q5-9 9 0v5', 'none', 'stroke="#d6c58c" stroke-width="4"'));
add('water', 'Acqua', p('M32 7C27 20 13 29 13 40a19 19 0 0 0 38 0C51 29 37 20 32 7z', '#4aaecf') + p('M32 7c2 19 19 31 8 43-6 6-16 7-23-1 7 14 33 12 34-9C51 29 37 20 32 7z', '#27859f') + line('M22 34q-7 12 4 16'));
add('acid', 'Acido', p('M32 7C25 22 13 30 13 41a19 19 0 0 0 38 0C51 30 39 22 32 7z', '#a8ce58') + p('m25 31 6 7-6 7m14-14-6 7 6 7', 'none', 'stroke="#24484f" stroke-width="4"') + circle(49, 14, 4, '#d8e9a0'));
add('gas', 'Gas', p('M12 46C1 39 8 25 18 27 15 10 35 7 41 20c12-7 23 11 12 19 5 13-11 21-20 13-9 10-25 4-21-6z', '#c4d286') + p('M18 39q5-9 12-2t16-2M24 25q5-5 9 0', 'none', 'stroke="#6c8d63" stroke-width="3"'));
add('ladder', 'Scala', p('M18 7v50m28-50v50M18 14h28M18 26h28M18 38h28M18 50h28', 'none', 'stroke="#dbbf78" stroke-width="6"') + p('M18 9v46m28-46v46', 'none', 'stroke="#f5dfa6" stroke-width="2"'));
add('jetpack', 'Jetpack', rect(20, 15, 24, 32, '#98b6c5') + rect(9, 18, 13, 31, '#c3d3d8') + rect(42, 18, 13, 31, '#c3d3d8') + rect(25, 21, 14, 14, '#446a83') + p('m11 50 5 12 5-12m23 0 5 12 5-12', '#89e1df') + line('M24 10h16M13 14h6m26 0h6'));

const aliases = {};
add('arc_ray', 'Raggio Volta',
  circle(32,32,28,'#153e69') + circle(32,32,22,'#0969a1') +
  p('M38 3 12 35h15l-6 26 32-37H36z', '#67fffb', 'stroke="#52d9ff" stroke-width="4"') +
  p('M38 3 16 32h15l-10 29 28-34H33z', '#fff8c4', 'stroke="none"') +
  line('M12 17 20 20M50 46l6 4'));
add('arcade_magnet', 'Magnete', p('M9 10h15v28a8 8 0 0 0 16 0V10h15v28a23 23 0 0 1-46 0Z', '#ff4c61') +
  rect(9, 6, 15, 15, '#f4fcff') + rect(40, 6, 15, 15, '#65f3ff') +
  p('M15 29v9a17 17 0 0 0 12 16', 'none', 'stroke="#ffae71" stroke-width="4"'));
add('suit_filter', 'Filtro tuta', circle(32, 32, 26, '#ffb338') + circle(32, 32, 20, '#0f4962') +
  p('M18 25h28M16 33h32M22 41h20', 'none', 'stroke="#48ffdf" stroke-width="4"'));
add('ship_workshop', 'Officina della nave', housing + bolt);
add('radar', 'Radar', circle(32, 32, 28, '#ffc859') + circle(32, 32, 23, '#12425a') +
  p('M32 32V10a22 22 0 0 1 19 11Z', '#2ab9bc', 'stroke="none"') +
  p('M32 32 51 21M19 18a19 19 0 0 0 16 32', 'none', 'stroke="#79fff2" stroke-width="3"') +
  circle(32, 32, 5, '#fffad4') + circle(42, 17, 4, '#fffad4') + circle(21, 39, 5, '#ffd759'));

for (const [id, name, main, light, shade] of [
  ['blue_diamond', 'Diamante blu', '#09d4ff', '#9afaff', '#0950bc'],
  ['blob_red', 'Diamante rosso', '#ff3052', '#ff9693', '#b00847'],
  ['blob_violet', 'Diamante viola', '#c057ff', '#e7acff', '#751dd4'],
  ['blob_green', 'Diamante verde', '#9cef26', '#daff7d', '#2ca63e'],
  ['blob_gold', 'Diamante giallo', '#ffbc21', '#fff8ae', '#e67822'],
]) {
  const facet = (path, color) => p(path, color, 'stroke="none"');
  add(id, name,
    p('M32 4 54 22 50 42 32 60 14 42 10 22Z', main, 'stroke="#fff9ee" stroke-width="3"') +
    facet('M32 5 53 22 31 27 11 22Z', light) + facet('M32 5 31 27 11 22Z', '#fff') +
    facet('M53 22 49 42 32 59 31 27Z', shade) + facet('M14 42 31 27 32 59Z', light));
}

add('sporello', 'Sporello', p('M17 33 12 54 20 53 24 40 27 55 34 56 36 42 45 54 52 51 46 32Z', '#d999f9') + circle(32,34,16,'#ffe9b6') + p('M5 30Q7 7 32 6Q55 7 59 30Q47 27 36 24Q22 23 5 30Z','#af47ed') + circle(20,18,3,'#fff2e1') + circle(40,15,4,'#fff2e1') + circle(26,34,2,'#262444') + circle(38,34,2,'#262444') + p('M29 40Q32 47 35 40Z','#ff7788'));
add('belt_cloak', 'Mimetismo',
  p('M3 19Q32 26 61 19L57 38Q53 51 39 45L32 39 25 45Q11 51 7 38Z','#038e94','stroke="#98ffda" stroke-width="4"') +
  p('M8 25Q32 31 56 25L54 35Q52 45 41 41L32 35 23 41Q12 45 10 35Z','#0b3352','stroke="none"') +
  p('M15 30 27 33Q17 41 15 30M49 30 37 33Q47 41 49 30','#9bffcf','stroke="none"') +
  p('M44 3 47 10 54 13 47 15 44 22 41 15 34 13 41 10Z','#fff7cc','stroke="none"') +
  p('M13 53H30M23 58H41','none','stroke="#53effc" stroke-width="3"'));
add('belt_recall', 'Richiamo',
  '<ellipse cx="32" cy="50" rx="26" ry="8" fill="#6044b4" stroke="#88ceff" stroke-width="4"/>' +
  p('M24 26 13 36 11 46 32 39 53 46 51 36 40 26Z','#ff9623') +
  p('M22 39Q16 19 32 4Q48 19 42 39Z','#faf6ff','stroke="#b395ff" stroke-width="3"') +
  p('M23 16 32 4 41 16Z','#ff8045','stroke="none"') +
  circle(32,26,6,'#46defc') + p('M26 43H38L32 54Z','#fff88f','stroke="#ffac46" stroke-width="2"'));
add('helmet_cell', 'Luce sul fucile',
  rect(21,39,23,10,'#698ca9') + rect(14,47,38,6,'#bbeaff') +
  rect(4,17,42,23,'#df8a22') + rect(11,17,5,23,'#ffe296') +
  rect(32,12,19,32,'#ffc946') + rect(43,14,14,28,'#fff5b4') +
  rect(48,18,8,20,'#7df6ff') + line('M20 22h7M36 17h3'));
add('belt_heal', 'Ricarica totale',
  p('M32 57Q2 36 5 20C8 5 25 5 32 16C39 5 56 5 59 20Q62 36 32 57Z','#ff4568','stroke="#fff2c5" stroke-width="4"') +
  p('M27 21H37V29H45V38H37V46H27V38H19V29H27Z','#fff7d1','stroke="none"') +
  p('M12 23Q12 15 20 15','none','stroke="#ffccc8" stroke-width="4"'));
add('arcade_heart', 'Cuore bonus',
  p('M32 58C24 51 3 35 3 21C3 6 22 1 32 15C42 1 61 6 61 21C61 35 40 51 32 58Z', '#c92151', 'stroke="#5c173c" stroke-width="5"') +
  p('M32 56C25 49 4 34 4 21C4 7 22 2 32 17C42 2 60 7 60 21C60 34 39 49 32 56Z', '#ff4759', 'stroke="#fff2bf" stroke-width="3.5"') +
  p('M12 32Q28 43 50 31L57 23Q54 34 32 53Z', '#db2947', 'stroke="none"') +
  p('M12 22Q13 13 22 15', 'none', 'stroke="#fff5df" stroke-width="5.4"') +
  p('M41 14Q50 11 53 19', 'none', 'stroke="#ffac94" stroke-width="3"'));
add('overload_bomb', 'Bomba sovraccarico',
  rect(21,3,22,14,'#5478ad') + circle(32,35,26,'#61faff') + circle(32,35,22,'#20264e') +
  p('M14 30Q17 16 32 17', 'none', 'stroke="#e9ffff" stroke-width="4"') +
  p('M36 13 19 39h11l-4 18 20-28H35z', '#eaffff', 'stroke="#53deff" stroke-width="2"'));
// Ocra design previews. Loot and recipes are not enabled in the expedition yet.
add('sputaspine_spines', 'Spine di Sputaspine',
  [[-31,0,1],[29,3,.94],[0,-3,1.08]].map(([angle,dy,scale]) =>
    `<g transform="translate(32 ${45+dy}) rotate(${angle}) scale(${scale})">` +
    p('M-7 0 -5 -15 0 -37 6 -14 7 0 2 7 -4 6Z','#fff2c6') +
    p('M0 -33 5 -13 6 0 0 3Z','#d79955','stroke="none"') +
    p('M-5 -3 0 -31 -2 -5Z','#fff','stroke="none"') +
    p('M-7 -4 0 -1 7 -4 7 4 1 9 -6 6Z','#545398') +
    p('M-5 -2 0 0 5 -2 0 3Z','#adaeff','stroke="none"') + '</g>').join(''));
add('scorpiondino_tip', 'Gemma del pungiglione',
  p('M6 48 10 32 22 21 35 24 40 35Q53 28 51 5Q67 27 47 47L31 55 15 57Z','#176a70','stroke="#81ead6" stroke-width="2.5"') +
  p('M7 47 22 39 40 35 31 54 16 56Z','#0a414e','stroke="none"') +
  p('M11 32 22 22 22 39 7 47Z','#32b9aa','stroke="none"') +
  p('M22 22 35 25 22 39Z','#94f3db','stroke="none"') +
  p('M31 54 40 35Q52 29 52 14L51 34 46 46Z','#20938c','stroke="none"') +
  p('M36 49 47 36 52 22 49 38Z','#b6ffea','stroke="none"') +
  p('M15 31 20 26 18 34 12 38Z','#f1fff7','stroke="none"'));
const vein = (d, color, width) => p(d,'none',`stroke="${color}" stroke-width="${width}"`);
const leafWing =
  p('M2 32 Q27 30 23 43 Q22 48 18 49 L19 52 Q13 52 9 59 Q2 54 2 32Z','url(#hind)','stroke="#b2ffff" stroke-width=".85"') +
  p('M3 38 Q12 47 21 41 Q19 47 14 48 L15 50 Q11 51 9 55 Z','#035e6b') +
  p('M4 38 Q9 48 17 45 Q12 47 9 52Z','#37edcb') +
  vein('M4 38Q7 48 9 57M7 47L16 43','#d4ff99',.56) +
  p('M1 42 C-1 22 8 12 30 4 Q31 15 27 21 L30 19 Q29 26 25 29 L28 28 Q24 40 1 42Z','url(#blade)','stroke="#eeffab" stroke-width=".95"') +
  p('M2 39 Q9 19 29 6 Q23 19 19 23 Q23 23 27 21 Q20 29 14 28 Q23 30 26 27 Q20 36 2 39Z','#07896b') +
  p('M4 33 Q7 18 26 7 Q15 16 11 25Z','#d4ff54') +
  p('M4 39 Q18 28 26 30 Q21 39 4 39Z','#064454') +
  p('M6 38 Q16 31 22 32 Q18 37 6 38Z','#fec33e') +
  p('M11 36 Q16 32 21 32 Q18 35 11 36Z','#fffdb1') +
  vein('M2 39 Q10 23 29 6','#074739',1.45) +
  vein('M2 39 Q10 23 29 6 M8 29 Q8 21 13 16 M15 21 L19 12 M20 15 L26 13 M13 24 Q21 22 26 17 M8 30 Q17 30 24 24','#e9ff9d',.72) +
  vein('M2 38 Q10 22 29 6','#fffdd1',.32) +
  [[25,10,1.1],[26,15,.65],[21,19,.9],[18,26,.66],[14,27,.45],[23,28,.55],[19,42,1.12],[16,44,.68],[13,44,.47],[10,49,.8]].map(([x,y,r])=>circle(x,y,r,'#fff78c')).join('');
add('moth_wings', 'Ali di Soffialia',
  '<defs><linearGradient id="blade" x1=".7" x2=".28" y2="1"><stop stop-color="#fffdbc"/><stop offset=".24" stop-color="#bbf335"/><stop offset=".62" stop-color="#2abf48"/><stop offset="1" stop-color="#025c64"/></linearGradient><linearGradient id="hind" x2=".35" y2="1"><stop stop-color="#053158"/><stop offset=".68" stop-color="#00b99e"/><stop offset="1" stop-color="#a8ffd6"/></linearGradient></defs>' +
  [1,-1].map(side=>`<g transform="translate(32 0) scale(${side} 1)" stroke="none">${leafWing}</g>`).join(''));
add('bat_wing', 'Ali di pipistrello',
  '<defs><linearGradient id="membrane" x2=".28" y2="1"><stop stop-color="#93faff"/><stop offset=".23" stop-color="#3464e5"/><stop offset=".72" stop-color="#54289a"/><stop offset="1" stop-color="#17134a"/></linearGradient></defs>' +
  p('M6 48Q13 19 29 11Q46 6 60 17Q48 18 49 32Q37 27 33 44Q21 39 15 55Z','url(#membrane)','stroke="#83edff" stroke-width="2.6"') +
  p('M8 47Q21 24 30 13Q44 18 49 31M30 13Q35 28 33 43','none','stroke="#a6cdff"') +
  p('M47 36L40 48H46L42 59L56 43H50L55 36Z','#fff575','stroke="#fffbc6"'));
add('fairy_wing_piece', 'Pezzo d’ala fatato',
  '<defs><linearGradient id="shard" x2=".35" y2="1"><stop stop-color="#f7ffa5"/><stop offset=".38" stop-color="#a8f640"/><stop offset="1" stop-color="#009887"/></linearGradient></defs>' +
  p('M8 52Q10 19 52 6Q55 22 44 31L49 30Q44 41 34 44L28 40 25 51 18 48 13 57Z','url(#shard)','stroke="#eaffbc" stroke-width="2.5"') +
  p('M11 53Q22 32 51 8M20 39L22 24M30 28L44 24','none','stroke="#ffe887" stroke-width="2.4"') +
  p('M30 37Q37 29 44 31Q39 39 30 37Z','#fff585','stroke="none"') +
  p('M12 5L14 12 21 14 14 16 12 23 10 16 3 14 10 12Z M51 40L53 48 61 50 53 52 51 60 49 52 41 50 49 48Z','#fff9bd','stroke="none"'));
add('iron_ash', 'Cenere di ferro',
  p('M4 48L19 32 25 29 32 18 42 32 51 35 61 48 45 55 18 54Z','#504453','stroke="#eeae79" stroke-width="2"') +
  p('M9 46 32 18 26 39 40 33 30 47Z','#afa5a4') +
  circle(17,21,3,'#ff9345') + circle(43,13,4,'#ffd678') + circle(43,43,3,'#ff873c'));
add('earth_shard', 'Scheggia di madre terra',
  p('M5 43L17 23 48 3 57 17 51 42 27 61 10 55Z','#243443','stroke="#fff2b5" stroke-width="2.3"') +
  p('M10 43L20 25 48 5 41 22 23 46Z','#87efc9','stroke="none"') +
  p('M23 46L41 22 48 5 54 18 42 37 25 56Z','#259c96','stroke="none"') +
  p('M10 43L23 46 25 56 13 52ZM42 37L54 18 49 40 27 57Z','#526076','stroke="none"') +
  p('M13 51L25 39 21 29 29 35 45 12 35 32 47 29 31 39Z','#fffcd0','stroke="none"') +
  p('M32 20L34 30 43 33 34 35 31 45 29 35 20 33 29 31Z','#ffffff','stroke="none"'));
add('ember_core', 'Nucleo ardente',
  p('M31 3Q36 18 47 25L50 15C69 49 45 61 32 61C14 61 4 47 10 29L15 34Q18 19 31 3Z','#ea5616','stroke="#ffac46" stroke-width="2"') +
  p('M32 17C35 29 46 32 45 43Q43 56 31 57Q13 51 21 35L24 40Z','#ffba29','stroke="none"') +
  p('M33 30Q46 48 32 54Q19 50 33 30Z','#fff7a4','stroke="none"'));
add('lava_egg', 'Uovo di lava',
  '<defs><radialGradient id="magma" cx=".59" cy=".35" r=".69"><stop stop-color="#fff393"/><stop offset=".46" stop-color="#ffb414"/><stop offset=".82" stop-color="#ee7206"/><stop offset="1" stop-color="#a33809"/></radialGradient></defs>' +
  p('M6 38C8 21 29 5 45 7C61 9 63 29 52 44C44 56 24 61 12 53Q4 47 6 38Z','url(#magma)','stroke="#ffd864" stroke-width="1.7"') +
  p('M7 36L16 34 21 24 18 18M21 24L32 23 38 14 35 8M32 23L37 32 30 42 21 42 16 34M37 32L49 30 53 20 46 14 38 14M49 30L55 38M30 42L35 51 46 50M21 42L16 51 20 56M35 51L32 56','none','stroke="#fff6a6" stroke-width="1.3" opacity=".85"') +
  p('M23 18Q34 7 47 10Q35 11 23 18Z','#fffbd4','stroke="none"'));
add('spider_slime', 'Bava di ragno',
  '<defs><radialGradient id="silk" cx=".35" cy=".36" r=".67"><stop stop-color="#ffaccd"/><stop offset=".48" stop-color="#ff3595"/><stop offset=".83" stop-color="#ca136e"/><stop offset="1" stop-color="#73115a"/></radialGradient></defs>' +
  p('M38 3C34 19 54 23 54 39C54 61 24 68 13 50C2 30 28 24 38 3Z','url(#silk)','stroke="#ffe8ec" stroke-width="3"') +
  p('M15 44Q31 59 50 33Q39 55 21 51Z','#ff98c8','stroke="none"') +
  p('M9 35C0 52 62 35 54 23','none','stroke="#fff6df" stroke-width="2.8"') +
  p('M19 35Q20 28 30 23Q24 38 19 35Z','#fff','stroke="none"') +
  circle(14,18,4,'#ff84be') + circle(52,12,3,'#ffd9ee'));
add('spider_heart', 'Cuore di mamma ragno',
  p('M25 21 13 10 5 21M20 28 8 25 3 35M20 36 8 40 7 50M39 21 51 10 59 21M44 28 56 25 61 35M44 36 56 40 57 50','none','stroke="#ffd476" stroke-width="4"') +
  p('M32 57C22 49 9 38 11 24Q15 6 32 19Q49 6 53 24C55 38 42 49 32 57Z','#821634','stroke="#fff1bc" stroke-width="3"') +
  p('M32 50 16 31 18 21 25 20 32 25 40 19 47 23 48 31Z','#f34837') +
  p('M32 45 24 31 32 26 40 31Z','#ffba39') + circle(23,25,4,'#fff6db') + circle(42,24,2,'#fff'));
add('sticky_tongue', 'Lingua appiccicosa fuxia',
  p('M5 10Q19 11 22 31C24 51 49 49 48 32C47 21 32 21 33 31Q34 36 39 33Q43 28 46 34C43 44 24 43 23 30C21 9 53 5 59 26C67 54 28 68 13 48Q7 39 9 27Q10 19 5 10Z','#cc1265','stroke="#ffd1ef" stroke-width="2.6"') +
  p('M8 13Q18 19 18 32C19 55 54 53 53 31Q53 18 39 16Q57 15 58 33C59 54 26 65 14 43Q11 38 12 27Z','#ff419b') +
  p('M25 29Q27 12 45 16Q30 17 29 30Q28 34 25 29M17 40Q30 59 50 42Q35 62 17 40','#ffa7dd') +
  circle(52,23,3,'#fff2fc') + circle(13,25,2,'#fff'));
add('mother_gem', 'Gemma madre',
  p('M32 59 12 48 4 22 17 26 23 34 22 15 32 3 42 15 41 34 47 26 60 22 52 48Z','#f9ffff','stroke="#ffffff" stroke-width="3"') +
  p('M32 3 32 21 22 15Z M32 21 42 15 39 47 32 59Z M4 22 17 33 12 48Z M60 22 47 33 52 48Z','#aaebff','stroke="none"') +
  p('M22 15 32 21 32 59 24 40Z M12 48 17 33 32 59Z M47 33 52 48 32 59Z','#c6bdff','stroke="none"') +
  p('M32 59 21 44 24 32 32 36 40 32 43 44Z','#fff','stroke="none"') +
  p('M32 36 40 32 43 44 32 59Z','#c0e8ff','stroke="none"'));
add('worm_tooth', 'Dente di verme antipatico',
  p('M6 57Q19 40 14 19L24 6 46 7 57 19 50 34Q33 54 6 57Z','#d45719','stroke="#ffde88" stroke-width="2.5"') +
  p('M7 56Q21 39 15 19L34 16 49 30Q35 48 7 56Z','#ffb42c','stroke="none"') +
  p('M7 56Q21 38 15 19L34 16Q30 37 7 56Z','#fff2ab','stroke="none"') +
  p('M15 19 24 6 46 7 34 16Z','#ffd362','stroke="none"') +
  p('M34 16 46 7 56 19 49 30Z','#fa8823','stroke="none"') +
  p('M17 20 33 17 20 26Z','#fffbe1','stroke="none"'));
add('electric_scale', 'Scaglia dura elettrica',
  p('M6 48Q9 16 55 5L49 36Q42 55 19 58Z','#40207e','stroke="#beacff" stroke-width="2"') +
  p('M7 47Q19 19 54 6L34 35 18 53Z','#9558ec') +
  p('M54 6 46 32 19 54 35 32Z','#6033bc') +
  p('M13 48 32 24 31 32 52 10 29 44 29 36Z','#82ffff','stroke="#37dbff" stroke-width="1"'));
add('scream_drop', 'Goccia d’urlo',
  p('M32 4C29 16 12 27 12 40a20 20 0 0 0 40 0C52 27 35 16 32 4Z','#ff9c12') +
  circle(32,39,16,'#bd3c09') + circle(32,39,3,'#fffac5') +
  p('M26 33q-6 6 0 12m12-12q6 6 0 12M23 29q-10 10 0 20m18-20q10 10 0 20','none','stroke="#ffef77" stroke-width="2.5"') +
  p('M19 30 30 14 25 25Z','#fff6c1'));
add('pod_shell', 'Gusci di baccello',
  '<defs><linearGradient id="cap" x2="0" y2="1"><stop stop-color="#ffce57"/><stop offset=".48" stop-color="#ff8011"/><stop offset="1" stop-color="#bc3506"/></linearGradient></defs>' +
  p('M3 42C4 18 18 7 37 10Q57 12 61 39Q62 44 55 42Q37 33 16 53Q2 59 3 42Z', 'url(#cap)', 'stroke="#ffe396" stroke-width="2"') +
  p('M10 50Q28 25 58 40Q34 36 16 53Z', '#78260b', 'stroke="#ffac40" stroke-width="2"') +
  p('M9 29Q15 12 34 13Q18 17 9 29', '#fff6cb') +
  [ [17,32,-40], [28,22,-18], [42,27,22] ].map(([x,y,a]) => '<ellipse cx="'+x+'" cy="'+y+'" rx="5.6" ry="3.3" transform="rotate('+a+' '+x+' '+y+')" fill="#ffef44" stroke="#fff9b0"/>').join(''));
add('cursed_fungus', 'Pezzetti di funghi elettrici maledetti',
  p('M5 38Q7 7 36 6L58 34 44 31 48 43 33 39 28 54 11 47Z', '#171336', 'stroke="#67faff" stroke-width="4"') +
  p('M9 38Q17 29 32 36L26 49 14 45Z', '#7568f4') +
  p('M15 27Q17 15 32 12', 'none', 'stroke="#f3ffff" stroke-width="4"') +
  p('M38 18 26 33h9l-3 13 13-19h-9zM48 46l10 4-6 8-7-6Z', '#aeffff', 'stroke="none"'));
add('arcade_bomb', 'Bomba normale',
  p('M35 21Q37 6 49 12', 'none', 'stroke="#ffe3a2" stroke-width="5"') +
  p('M27 21 31 12 44 17 40 27Z', '#655678', 'stroke="#fff1d2" stroke-width="3"') +
  p('M50 2 53 8 61 7 56 13 61 19 53 17 49 24 48 16 41 13 47 10Z', '#ffbc26', 'stroke="#ff8231" stroke-width="2"') +
  p('M49 8 51 11 55 12 51 14 49 17 48 14 45 12 49 11Z', '#fffad4', 'stroke="none"') +
  '<circle cx="27" cy="39" r="21" fill="#121328" stroke="#fff1d2" stroke-width="3.6"/>' +
  p('M8 39A19 19 0 0 1 43 29Q39 50 14 52Q8 47 8 39Z', '#354264', 'stroke="none"') +
  p('M14 37Q16 28 25 26','none','stroke="#ecfaff" stroke-width="5"') +
  p('M28 55Q38 54 42 45','none','stroke="#8592b5" stroke-width="2.6"'));
add('blob_fissure', 'Tana dei blob',
  p('M4 51 18 31 28 24 43 7 50 8 58 38 55 48 10 56Z', '#534456') +
  p('M5 51 24 45 43 42 56 39 48 49 32 50 23 55Z', '#887184', 'stroke="none"') +
  p('M6 52 23 33 32 29 46 8 49 29 54 42 38 42 33 45 19 46Z', '#080610', 'stroke="none"'));
add('blob_coral', 'Blob Corallo',
  p('M32 22C20 1 4 22 5 38Q7 60 32 45Q57 60 59 38C60 22 44 1 32 22Z', '#7b3240', 'stroke="#ff8238" stroke-width="4"') +
  p('M32 22V45M13 25L19 20M43 20L48 24', 'none', 'stroke="#ffe098" stroke-width="3"'));
const shell = p('M32 12C21 12 11 35 18 46C26 58 47 53 48 39Q47 18 32 12Z','#fff2c8','stroke="#45d9cd"') +
  circle(27,38,3,'#36425a')+circle(36,28,2.6,'#36425a')+circle(38,43,2,'#36425a');
add('blob_thief', 'Blob Ladro',
  p('M5 43Q9 8 32 7Q56 8 59 43Q57 57 32 56Q7 57 5 43Z','#6a204e','stroke="#ff519e" stroke-width="4"') +
  p('M10 24Q32 17 54 24L48 33L32 30L16 33Z','#120c25','stroke="none"') +
  p('M17 25L27 27Q21 33 17 25M47 25L37 27Q43 33 47 25','#ffdc56','stroke="none"') +
  '<circle cx="32" cy="43" r="9" stroke="#77ffff" fill="#2590ac"/>'+circle(29,40,2,'#fff'));
add('blob_egg', 'Blob Egg', '<circle cx="32" cy="32" r="28" fill="#17576c" stroke="#35edda" stroke-width="4"/>'+shell);
add('spider_egg', 'Uovo di Pepe', shell);
add('spider_pepe', 'Pepe', p('M4 47L9 30L23 38M10 52L16 38L25 40M60 47L55 30L41 38M54 52L48 38L39 40','none','stroke="#574967" stroke-width="6"') +
  p('M12 35L7 25L16 26L12 14L23 19L25 8L33 16L42 9L41 19L53 14L49 26L57 25L52 37Q32 61 12 35Z','#120d1c','stroke="#ac98ce" stroke-opacity="0.2"') +
  p('M24 41L28 48L29 41M35 41L36 48L40 41','#fff1d2','stroke="none"') +
  [16,25,39,48].map(x=>circle(x,32,x===25||x===39?6:2,'#ff111b')).join(''));
add('blob_electric', 'Blob Elettrico',
  p('M8 41Q6 16 24 9Q41 2 52 21Q65 44 50 53Q14 63 8 41Z', '#725019', 'stroke="#fff143"') +
  p('M32 22 43 30 32 45 21 30Z', '#ffb519', 'stroke="#fff9ee" stroke-width="2"') +
  p('M22 30 32 23 31 32Z', '#fff', 'stroke="none"') +
  circle(21,19,4,'#ffffe4')+circle(48,38,2,'#fff747'));
add('glow_roots', 'Radici luminose', p('M8 5H20Q52 23 22 58H11Q42 26 8 5Z','#54bf70') + p('M37 5H52Q26 32 54 58H41Q14 34 37 5Z','#14aa9d') + circle(27,20,6,'#efff6c') + circle(36,43,5,'#efff6c'));
add('spore_wall', 'Cortina di spore', circle(21,27,13,'#5b9760') + circle(35,40,16,'#b1da53') + circle(43,20,10,'#b1f861') + circle(47,37,5,'#f5ff99') + circle(15,49,6,'#defe67') + circle(32,13,4,'#fff575'));
add('air_supply', 'Riserva di ossigeno', rect(24,6,16,10,'#86b5c8') + rect(17,15,30,41,'#53e4fa') + rect(17,28,30,15,'#33557d') + circle(32,35,5,'#e1ffff') + rect(21,19,6,6,'#e1ffff'));
add('landing_pad', 'Base di atterraggio', rect(5,14,54,36,'#665363') + rect(5,13,54,7,'#fff2d6') + rect(6,21,52,21,'#ead2b1') + rect(6,43,52,6,'#b59f93') + p('M26 21h10L25 42H15z','#fff5dc') + circle(13,31,2.4,'#847064') + circle(51,31,2.4,'#847064'));
const ombraCluster = p('M17 51 3 28 6 16 21 24 31 48 24 18 32 3 40 18 36 48 45 29 60 22 58 36 45 53Z','#9765fa') + p('M24 18 32 3 40 18Z M6 16 21 24 3 28Z M45 29 60 22 58 36Z','#f4e3ff') + p('M32 18 40 18 36 49 32 49Z','#e697ff') + p('M6 57 16 48H48L58 57Z','#553497');
add('ombra_crystal', 'Cristallo timido', ombraCluster);
add('blue_cube', 'Cubo di cristallo blu', p('M7 17 30 5l27 10v32L32 60 7 47z','#2063de') + p('M7 17 30 5l27 10-25 13z','#90ffff') + p('M7 17l25 11v32L7 47z','#1dccff') + p('M12 24l16 8-11 12z','#7bfcff') + p('M36 31l17-9-5 21-12 9z','#139ffa') + p('m17 16 13-7 12 5-11 6z','#fff'));
const digits = ['M19 38L23 35H25V46H22V39L19 41Z','M18 35H26V42H21V43H26V46H18V39H23V38H18Z','M18 36H26V45H18V43H23V42H20V39H23V38H18Z','M18 35H21V40H23V35H26V46H23V43H18Z'];
for (const n of [1,2,3,4]) {
  const color = ['#0089bd','#228750','#8e35ca','#d87609'][n-1];
  add('sticker_pack_'+n, n===1?'Box da 1 figurina':'Box da '+n+' figurine', rect(12,2,40,60,'#253558') + rect(15,4,34,56,'#ffe4b2') +
  rect(18,9,28,23,'#193262') + p('M23 27Q30 12 41 13Q40 24 23 27Z','#fff') +
  circle(34,18,3,'#4fc3ff') + p('M21 25L27 25L24 31Z','#ff753c') +
  rect(11,33,42,15,color) + p(digits[n-1],'#fff6cf') +
  Array.from({length:n},(_,i)=>circle(39+(i-(n-1)/2)*5.7,40,2.4,'#fff')).join('') + rect(22,52,20,3,color));
}
add('bubble_pack', 'Portabolle', rect(11,14,42,42,'#ed9332') + rect(18,9,28,8,'#fff2cd') + rect(16,19,32,31,'#25567b') + circle(27,30,8,'#74faff') + circle(39,40,6,'#a4edff') + circle(24,27,2,'#fff'));
add('gas_intake', 'Aspiratore', p('M14 30L23 34L14 56L5 51Z','#f6a12c') + rect(8,21,30,19,'#19527b') + rect(14,20,7,21,'#5bfdf2') + p('M25 21L44 9V52L25 40Z','#ffba29') + '<ellipse cx="45" cy="30" rx="11" ry="23" fill="#fff2dc"/>' + '<ellipse cx="46" cy="30" rx="8" ry="19" fill="#126485"/>' + '<ellipse cx="47" cy="30" rx="4" ry="12" fill="#50fff1"/>' + circle(55,20,5,'#bcff51') + circle(57,37,5,'#fa78ed'));
for (const [id, name, tint, light] of [['green','verde','#95e735','#ebff98'],['violet','viola','#c156ef','#ffb9ff']]) {
  const sample = circle(32,34,23,'#306182') + circle(32,34,20,tint) + p('M14 37Q28 45 38 32T50 40Q30 66 14 37Z',light) + circle(23,24,4,'#fff');
  add('gas_bubble_'+id, 'Bolla di gas '+name, sample);
  add('gas_bomb_'+id, 'Bomba a gas '+name, sample + rect(21,5,22,10,'#ffc64f') + rect(15,30,34,7,'#204267') + circle(32,34,8,light));
}
const directory = 'assets/ui/items';
const outputs = {};
for (const [id, entry] of Object.entries(entries)) {
  outputs[`${directory}/${id}.svg`] = `<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><title>${entry.name}</title><g stroke="#24404a" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${entry.body}</g></svg>\n`;
}
outputs[`${directory}/catalog.json`] = JSON.stringify({ version: 1, style: 'faceted-vector-inventory', icons: Object.fromEntries(Object.entries(entries).map(([id, entry]) => [id, { name: entry.name, path: `${directory}/${id}.svg` }])), aliases }, null, 2) + '\n';
const check = process.argv.includes('--check');
let failed = false;
for (const [path, content] of Object.entries(outputs)) {
  const absolute = resolve(root, path);
  if (check) {
    if (!existsSync(absolute) || readFileSync(absolute, 'utf8') !== content) { console.error(`Outdated icon asset: ${path}`); failed = true; }
  } else {
    mkdirSync(resolve(root, directory), { recursive: true });
    writeFileSync(absolute, content);
  }
}
console.log(`${Object.keys(entries).length} item icons, ${Object.keys(aliases).length} identity aliases: ${failed ? 'FAILED' : check ? 'up to date' : 'generated'}`);
process.exitCode = failed ? 1 : 0;
