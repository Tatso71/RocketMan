"use strict";

const el = id => document.getElementById(id);
const it = text => String(text).replace(/(\d)\.(\d)/g, "$1,$2");
const safe = text => it(text).replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll(">", "&gt;");
const cells = row => row.map(v => '<td>'+safe(v)+'</td>').join("");
const rows = list => list.map(row => '<tr>'+cells(row)+'</tr>').join("");

const economy = guide.economy;
const gemColors = {blue:"#42dfff",gold:"#ffbd36",violet:"#be76ff",red:"#ff4868",green:"#aff631"};
const percent = n => it((100*n).toFixed(2))+"%";
const amount = n => n.toLocaleString("it-IT",{maximumFractionDigits:2});
const ores = economy.tiers.filter(g => g.pieces);
const perCell = ores.reduce((sum,g) => sum + g.veins_per_100*g.pieces*g.value,0)/100;
const planetSelect = el("gem-planet");
for(const planet of Object.keys(economy.planet_weights)) {
  planetSelect.add(new Option(planet,planet));
}
planetSelect.value = "Ocra";
function rates(planet) {
  if (planet==="Abisso") planet="Nox";
  return economy.tiers.map((g,i) => ({...g,weight:economy.planet_weights[planet][i],chance:economy.gem_chance*economy.planet_weights[planet][i]/100}));
}
function familyValue(planet) {
  return rates(planet).reduce((sum,g) => sum+g.value*g.chance,0);
}
function renderGemRates() {
  el("gem-rates").innerHTML = rates(planetSelect.value).map(g =>
    '<tr><th scope="row"><i aria-hidden="true" style="--gem:'+gemColors[g.kind]+'"></i>'+safe(g.name)+'</th>'+
    cells([g.rarity,g.value+" blu",g.weight+" / 100",percent(g.weight/100),percent(g.chance)])+'</tr>'
  ).join("");
  el("gem-average").textContent = "Il "+percent(1-economy.gem_chance)+" dei nuclei è vuoto. Resa media per famiglia, nuclei vuoti inclusi, "+amount(familyValue(planetSelect.value))+" diamanti blu.";
  estimateIncome();
}
planetSelect.addEventListener("change",renderGemRates);
el("vein-rule").textContent = "Ogni 100 celle ordinarie del sottosuolo sono previste "+
  ores.map(g => g.veins_per_100+" vene di "+g.name.toLowerCase()+" da "+g.pieces+" pezzi").join(" e ")+
  ". Le quote sono arrotondate sul totale del pianeta. Ogni colore estraibile rende in media "+economy.value_per_100_per_ore+" diamanti blu per 100 celle.";
el("gem-planets").innerHTML = guide.maps.map(m => {
  const mined = ores.reduce((sum,g) => sum + m.veins[g.kind]*g.pieces*g.value,0);
  return '<tr><th scope="row">'+safe(m.name)+'</th>'+cells([m.loose,...ores.map(g => m.veins[g.kind]),mined,m.actors.length,amount(m.actors.length*familyValue(m.name))])+'</tr>';
}).join("");
function estimateIncome() {
  const blocks = Number(el("mined").value), families = Number(el("families").value);
  const mining = blocks*perCell, combat = families*familyValue(planetSelect.value);
  el("mined-count").textContent = blocks;
  el("family-count").textContent = families;
  el("expected-income").textContent = amount(mining+combat)+" diamanti blu attesi";
  el("income-parts").textContent = amount(mining)+" da scavo · "+amount(combat)+" dai blob";
}
for(const id of ["mined","families"]) el(id).addEventListener("input",estimateIncome);
renderGemRates();

document.querySelectorAll("[data-field]").forEach(node => node.textContent = it(guide[node.dataset.field]));
el("violet-mode").textContent = guide.violetMode;
el("quick-slots").innerHTML = guide.modes.map((name,i) =>
  '<span><kbd>'+(i+1)+'</kbd><img alt="" src="../../assets/ui/items/'+guide.modeIcons[i]+'.svg">'+safe(name)+'</span>'
).join("");
// A key activates a slot. The player can equip the recipes in any order.
const beltNotes = {
  cloak: "I colpi già partiti possono ancora ferirti. Sparare o scattare interrompe il mimetismo.",
  recall: "Hai tre cariche. Se ti muovi o subisci danni, il teletrasporto si interrompe senza consumare una carica. Altrimenti riappari al portello ed entri come di consueto.",
  heal: "Anche un solo quarto di cuore mancante basta per attivarla. A salute piena resta nella cintura."
};
el("belt-recipes").innerHTML = Object.entries(beltNotes).map(([id,note]) => {
  const {name, icon, cost, effect} = guide.belt[id];
  return `<article>
    <div class="row"><img alt="" src="../../assets/ui/items/${icon}.svg"><strong>${safe(cost)} diamanti blu</strong></div>
    <h3>${safe(name)}</h3><p>${safe(effect)}</p><p>${safe(note)}</p>
  </article>`;
}).join("");

// Design exercise only. Keep the experimental costs out of the playable recipes.
const samples = {
  Ocra: [
    ["Silice", "Scava le vene chiare nei terrazzamenti. La prima vena si trova vicino alla scala della nave."],
    ["Biomassa vegetale", "Devia una cascata verso le radici di un cactus secco. Quando si apre il fiore, raccogli la polpa."]
  ],
  Nox: [
    ["Resina", "Libera una radice dalla roccia e raccogli le gocce che affiorano sulla corteccia."],
    ["Enzimi", "Avvicinati al fungo per fargli liberare le spore. Schiva la nube e raccogli il campione prima che il cappello si richiuda. Se lo manchi, riprova al ciclo successivo."]
  ],
  Abisso: [
    ["Silicato oscuro", "Segui le venature blu sulle pareti dei pozzi. Le prime si trovano sopra il livello dell’acqua."],
    ["Perla mnemonica", "Individua il bagliore sul fondo del pozzo. Puoi immergerti da un ripiano asciutto o scavare uno scarico laterale per far scendere l’acqua."]
  ]
};
const doses = [
  {id:"cloak", price:8, base:1, violet:25, effect:"Per 8 s i blob perdono la mira. Sparo e scatto interrompono l’effetto."},
  {id:"recall", price:15, rare:1, gas:50, effect:"Dopo 2,5 s fermo all’asciutto torni alla nave con il carico. Una sola dose in cintura."},
  {id:"heal", price:12, base:1, rare:1, effect:"Riporta la salute a tre cuori."},
  {name:"Respira", price:5, base:1, step:"Sigilla il campione sott’acqua.", effect:"Ripristina tutto l’ossigeno, anche in immersione."},
  {name:"TurboJet", price:6, base:1, gas:25, effect:"Ricarica il jetpack e concede 3 s di volo gratuito."},
  {name:"Guscio", price:10, base:2, effect:"Assorbe il prossimo colpo entro 12 s. La mancanza di ossigeno resta pericolosa."},
  {name:"Polarizzatore", price:6, base:1, step:"Fai colpire il campione da una scarica del Blob Elettrico.", effect:"Triplica la portata del magnete per 8 s. Le pareti continuano a bloccare i cristalli."},
  {name:"Schiuma pulente", price:4, base:1, step:"Risciacqua il campione sotto una cascata.", effect:"Azzera la contaminazione della tuta."}
];

let recipeSite = guide.maps.find(m => m.name==="Abisso");
const picks = [1,2,3].map(n=>el("dose-"+n));
const doseName = d => d.id ? guide.belt[d.id].name : d.name;
function doseIngredients(items) {
  const [base,rare] = samples[recipeSite.name];
  const sum = key => items.reduce((total,d)=>total+(d[key] || 0),0);
  const green = recipeSite.gas.some(zone=>zone[4]===1) ? sum("gas") : 0;
  const violet = sum("violet")+sum("gas")-green;
  return [
    sum("base") && sum("base")+" × "+base[0], sum("rare") && sum("rare")+" × "+rare[0],
    green && green+"% di gas verde", violet && violet+"% di gas viola"
  ].filter(Boolean).join(" + ");
}
function compareDoses() {
  const chosen = picks.map(p=>doses[p.value]).filter(Boolean);
  const price = chosen.reduce((total,d)=>total+d.price,0);
  for (const pick of picks) {
    const option = pick.querySelector('[data-recall]');
    option.disabled = chosen.some(d=>d.id==="recall") && pick.value!==option.value;
  }
  const rareCount = chosen.filter(d=>d.rare).length;
  const cost = price+" diamanti blu spesi · "+(guide.goal-price)+" disponibili";
  el("dose-total").innerHTML = "<strong>"+safe(cost)+"</strong>"+safe(doseIngredients(chosen) || "Cintura vuota")+
    (rareCount>2 ? "<p>Hai scelto tre dosi rare. Le due fonti sulla mappa ne consentono solo due.</p>" : "");
}
function showRecipes(site) {
  recipeSite = site;
  for (const button of el("recipe-planets").children) {
    button.setAttribute("aria-pressed",button.textContent===site.name);
  }
  el("recipe-sources").innerHTML = samples[site.name].map(([name,source],i)=>
    '<article><span class="kicker">'+(i ? "Ingrediente raro" : "Ingrediente di base")+
    '</span><h3>'+safe(name)+'</h3><p>'+safe(source)+'</p></article>').join("");
  el("recipe-gas").textContent = (site.gas.some(zone=>zone[4]===1) ?
    "Su "+site.name+" puoi raccogliere gas verde e viola." :
    "Su "+site.name+" trovi solo gas viola. Qui sostituisce il verde nel Richiamo e nel TurboJet.")+
    " Le percentuali indicano la frazione di una bolla piena.";
  el("dose-rows").innerHTML = doses.map(d=>{
    const current = d.id ? guide.belt[d.id].cost+" diamanti blu" : "Da provare";
    return '<tr><th scope="row">'+safe(doseName(d))+'</th>'+cells([current,d.price+" diamanti blu"])+
      '<td>'+safe(doseIngredients([d]))+(d.step ? '<br><small>'+safe(d.step)+'</small>' : "")+'</td>'+cells([d.effect])+'</tr>';
  }).join("");
  compareDoses();
}
for (const site of guide.maps.filter(m => samples[m.name])) {
  const button = document.createElement("button");
  button.textContent = site.name;
  button.addEventListener("click",()=>showRecipes(site));
  el("recipe-planets").append(button);
}
picks.forEach((pick,slot)=>{
  pick.innerHTML = '<option value="">Libero</option>'+doses.map((d,i)=>
    '<option value="'+i+'"'+(d.id==="recall" ? " data-recall" : "")+'>'+safe(doseName(d))+'</option>').join("");
  pick.value = String(slot);
  pick.addEventListener("change",compareDoses);
});
showRecipes(recipeSite);

el("gas-targets").innerHTML = guide.gasIdeas.map(([target, ...effects]) =>
  '<tr><th scope="row">'+safe(target)+'</th>'+cells(effects)+'</tr>'
).join("");

// Native habitats come from the expedition, portraits from the concept board.
const gifts = {
  luccivola: "Apre i varchi di radici, anche sul lago di Viridia. Estende il richiamo del magnete, soprattutto per le gemme appena liberate.",
  mossback: "Estende di 0,8 m il raggio di scavo delle bombe.",
  sporello: "Apre i varchi di spore di Nox e filtra le nubi naturali. Pozze acide e attacchi dei blob restano pericolosi.",
  echofin: "Il jetpack passa da 2,25 a 3,15 s di volo e si ricarica il 20% più velocemente."
};
guide.catalogue.forEach(([name, origin], i) => {
  const portrait = '<div class="portrait" style="--x:'+(i%6)*20+'%;--y:'+Math.floor(i/6)*20+'%"></div>';
  el("gallery").insertAdjacentHTML("beforeend", '<div>'+portrait+'<b>'+safe(name)+'</b><small>'+safe(origin)+'</small></div>');
  const kind = Object.keys(guide.species).find(k => guide.species[k] === name);
  if (!kind) return;
  const sites = guide.maps.filter(m => m.friends.some(f => f[2] === kind)).map(m => m.name);
  el("pets").insertAdjacentHTML("beforeend", '<article>'+portrait+'<h3>'+safe(name)+'</h3><p>'+
    sites.map(safe).join(" · ")+'</p><details><summary>Rivela abilità</summary>'+safe(gifts[kind])+'</details></article>');
});

// Match each portrait by name, independently of the order of the design table.
const silhouettes = {
  red:"M12 61C2 45 14 9 40 9S78 45 68 61C63 69 51 62 40 64S18 68 12 61Z",
  green:"M4 57C4 40 17 26 39 26S76 43 76 57Q76 67 40 65T4 57Z",
  violet:"M13 57Q3 45 35 12C63-17 78 46 63 55Q36 79 13 57Z",
  coral:"M40 23C19-6-7 44 10 60Q23 70 40 59Q57 70 70 60C87 44 61-6 40 23Z",
  electric:"M10 60Q3 32 26 16Q40 5 54 16Q77 32 70 60Q62 70 40 63Q18 70 10 60Z"
};
function blobPortrait(kind) {
  if (kind==="thief") return '<img class="icon" src="../../assets/ui/items/blob_thief.svg" alt="">';
  if (kind==="egg") return '<img class="icon" src="../../assets/ui/items/blob_egg.svg" alt="">';
  const color = guide.colors[kind];
  return `<svg viewBox="0 0 80 74" aria-hidden="true">
    <radialGradient id="t-${kind}" cy="40%" r="62%"><stop stop-color="#160f2c"/><stop offset=".56" stop-color="${color}" stop-opacity=".33"/><stop offset="1" stop-color="${color}"/></radialGradient>
    <path d="${silhouettes[kind]}" fill="url(#t-${kind})" stroke="${color}" stroke-width="2"/>
    <path d="M16 43q2-6 6-8" transform="translate(${kind==="violet"?"8 0":kind==="green"?"0 3":"1 -7"})" fill="none" stroke="#fff9ee" stroke-linecap="round" stroke-width="4"/>
    ${kind==="electric"?'<path d="M31 36l2-4m15 17 4-5M42 25l4 4" stroke="#fffccb" stroke-width="3"/>':""}
  </svg>`;
}
el("blob-rows").innerHTML = guide.blobs.map(([name, ...values]) => {
  const kind = Object.keys(guide.kinds).find(k => guide.kinds[k] === name);
  return '<tr><th scope="row" style="color:'+guide.colors[kind]+'">'+blobPortrait(kind)+safe(name)+'</th>'+cells(values)+'</tr>';
}).join("");
const spawnKinds = Object.keys(guide.profiles.Ocra.weights);
el("spawn-head").innerHTML = ["Pianeta", ...spawnKinds.map(k => guide.kinds[k]), "Attesa"].map(label => '<th>'+safe(label)+'</th>').join("");
el("spawn-rates").innerHTML = rows(Object.entries(guide.profiles).map(([planet, profile]) => {
  const total = Object.values(profile.weights).reduce((a,b) => a+b,0);
  return [planet, ...spawnKinds.map(k => amount(100*profile.weights[k]/total)+"%"), profile.rest.join("–")+" s"];
}));
el("generations").innerHTML = rows(guide.coral);

const cargo = guide.tools.find(t => t.id==="cargo");
const equipment = guide.tools.filter(t => t!==cargo);
el("levels").innerHTML = "<tr><th>Strumento</th>"+equipment[0].levels.map((_, i) =>
  "<th>Livello "+(i+1)+(i?" · "+equipment[0].prices[i-1]+" diamanti blu":"")+"</th>").join("")+"</tr>";
el("tools").innerHTML = equipment.map(t =>
  '<tr><th scope="row"><img alt="" src="../../assets/ui/items/'+t.icon+'.svg">'+safe(t.name)+'</th>'+cells(t.levels)+'</tr>').join("");
el("slots").innerHTML = '<tbody><tr><th scope="row">Posti</th>'+cells(cargo.levels.map((_,i)=>i+1))+
  '</tr><tr><th scope="row">Costo in diamanti blu</th>'+cells(["Base",...cargo.prices])+'</tr></tbody>';

const canvas = document.querySelector("canvas");
const ctx = canvas.getContext("2d");
const labels = {6:"Raggio 2",8:"Luccivola",9:"Filtro 2 o Sporello"};
el("gates").innerHTML = rows(guide.maps.filter(m => m.gates.length).map(m => [m.name, ...m.gates.map(g => labels[g[2]])]));
const liquid = ["#26c8fd","#bdff41","#fa53ba"];
const terrain = {
  Fulmen:["#324e84","#483c7a","Segui le scale fino al bunker a 47 m. Salta prima che la scarica raggiunga il piolo. Svela gli incontri per localizzare il jetpack."],
  Viridia:["#257c65","#155661","Distingui la Liana dal bocciolo innocuo osservando le gocce. Cerca Echofin nel lago."],
  Ferrum:["#9c5037","#744351","Aspetta che le punte di quarzo rientrino. Mossback aumenta il raggio di scavo delle bombe."],
  Ocra:["#ae6038","#773d42","Scava tra i terrazzamenti e costruisci scale per ritrovare la strada verso la nave."],
  Nox:["#266663","#194352","Sfrutta le cascate tra le volte della foresta per lavare la tuta dopo le nubi di gas."],
  Abisso:["#213e75","#202b53","Cerca un ripiano asciutto prima di immergerti. Il casco ha "+guide.oxygen+" secondi di aria."]
};

let siteIndex = 0;
function draw(index) {
  siteIndex = index;
  const m = guide.maps[index], [earth,rock,route] = terrain[m.name];
  const materials = [null,earth,rock,null,null,"#030912","#9fb7dc","#e69750","#82c189","#85c189","#f5e1c4"];
  const reveal = el("reveal").checked;
  el("site").textContent = m.name+" · "+m.title;
  el("counts").textContent = m.actors.length+" blob  ·  "+m.acid+" pozze acide  ·  "+m.springs+" cascate";
  el("route").textContent = route;
  const revealed = [
    ...m.gates.map(g=>labels[g[2]]), ...m.friends.map(f=>guide.species[f[2]]),
    ...new Set(m.hazards.map(h=>h[2])), ...(m.jetpack ? ["Jetpack"] : [])
  ];
  el("map-note").textContent = reveal ? revealed.join(" · ") :
     "Mappa iniziale · "+m.cells[0].length+" × "+m.cells.length+" m · Profondità in metri";
  const legend = [["Acqua",liquid[0]],["Acido","linear-gradient(90deg,#bdff41,#fa53ba)"],["Gas","linear-gradient(90deg,#bdff4177,#fa53ba77)",true],["Roccia compatta",materials[6]],["Breccia",materials[7]],["Nucleo",materials[5]]];
  if (m.ladders.length) legend.push(["Scala","#ffbd60"],["Acciaio",materials[10]]);
  if (el("actors").checked) Object.entries(guide.kinds).forEach(([k,name])=>legend.push([name,guide.colors[k],true]));
  if (el("holes").checked) legend.push(["△ Tana","#050815"]);
  el("legend").innerHTML = legend.map(([name,color,round])=>'<span><i class="'+(round?'dot':'')+'" style="background:'+color+'"></i>'+safe(name)+'</span>').join("");
  Array.from(el("planets").children).forEach((btn,j)=>btn.setAttribute("aria-pressed",j===index));
  canvas.classList.toggle("zoom",el("zoom").checked);
  canvas.setAttribute("aria-label","Mappa iniziale di "+m.name+" · "+el("map-note").textContent);
  ctx.fillStyle = "#071325";
  ctx.fillRect(0,0,canvas.width,canvas.height);
  ctx.save();
  ctx.translate(832,72);
  function box(x,y,w,h,color) {
    ctx.fillStyle = color;
    ctx.fillRect(x*16,y*16,w*16,h*16);
  }
  function dot(x,y,r,c,stroke) {
    ctx.beginPath();
    ctx.arc(x*16,y*16,r,0,Math.PI*2);
    ctx.fillStyle = c;
    ctx.fill();
    ctx.strokeStyle = stroke;
    ctx.lineWidth = 2;
    ctx.stroke();
  }
  function label(x,y,msg,c) {
    ctx.font="bold 21px system-ui";
    ctx.textAlign="center";
    ctx.strokeStyle="#071329";
    ctx.lineWidth=6;
    ctx.lineJoin="round";
    ctx.strokeText(msg,x*16,y*16);
    ctx.fillStyle=c;
    ctx.fillText(msg,x*16,y*16);
  }
  m.cells.forEach((row,y)=>[...row].forEach((v,j)=>{
    if (v!=="0") box(j-row.length/2,y,.97,.97,materials[parseInt(v,16)]);
  }));
  m.ladders.forEach(([x,y])=>{
    for(const dx of [.18,.72]) box(x+dx,y-1,.1,1,"#ffbd60");
    for(const dy of [.25,.75]) box(x+.18,y-dy,.64,.1,"#ffbd60");
  });
  m.water.forEach(([x,y,h,k])=>box(x,y-h,1,h,liquid[k]));
  m.falls.forEach(([x,y,w,h])=>{box(x,y,w,h,"#00a4de");box(x+w*.38,y,.1,h,"#baffff")});
  m.gas.forEach(([x,y,w,h,k])=>{
    ctx.beginPath();
    ctx.ellipse(16*x,16*y,8*w,8*h,0,0,Math.PI*2);
    ctx.fillStyle=liquid[k]+"77";
    ctx.fill();
  });
  for (let h=0;h<=m.cells.length;h+=8) label(-50,h+.4,h+"","#a1b9dd");
  m.actors.forEach(([x,y,kind,hx,hy])=>{
    if (el("holes").checked && hx!=null) {
      ctx.beginPath();
      ctx.moveTo(hx*16-13,hy*16+8);
      ctx.lineTo(hx*16+6,hy*16-13);
      ctx.lineTo(hx*16+11,hy*16+8);
      ctx.closePath();
      ctx.fillStyle="#040713";
      ctx.fill();
      ctx.strokeStyle="#f8dfc7";
      ctx.lineWidth=2;
      ctx.stroke();
    }
    if (el("actors").checked) dot(x,y,7,guide.colors[kind],"#101227");
  });
  dot(guide.origin,-.45,8,"#ffe898","#fff6da");
  label(guide.origin,-1.7,"Nave","#ffe898");
  if (reveal) {
    if (m.jetpack) {
      const [x,y] = m.jetpack;
      dot(x,y,9,"#40eaff","#fff");
      label(x+4,y,"Jetpack","#40eaff");
    }
    const seen = new Set();
    m.hazards.forEach(([x,y,name])=>{
      dot(x,y,9,"#f48029","#fff3d4");
      if (!seen.has(name)) label(x,y+1.9,name,"#ffbf72");
      seen.add(name);
    });
    m.gates.forEach(([x,y,k],i)=>{
      dot(x,y,8,"#46ffe6","#fff");
      label(x+(i?2:-2),y-1.25,labels[k],"#56ffed");
    });
    m.friends.forEach(([x,y,kind])=>{dot(x,y,9,"#ffa83d","#fff");label(x,y-1.3,guide.species[kind],"#ffe286")});
    const [hx,hy] = m.heart;
    dot(hx,hy,10,"#fb405a","#fff3d4");
    label(hx,hy-1.35,"♥ Cuore","#ff95a3");
  }
  ctx.restore();
}

guide.maps.forEach((m,index)=>{
  const button = document.createElement("button");
  button.textContent = m.name;
  button.addEventListener("click",()=>draw(index));
  el("planets").append(button);
  const show = ()=>{el("reveal").checked=true; draw(index)};
  const route = el("show-"+m.name);
  if (route) route.addEventListener("click",show);
  if (m.name==="Ferrum") el("show-lava").addEventListener("click",show);
  if(!guide.ideas[m.name].length) return;
  el("proposals").insertAdjacentHTML("beforeend", '<details><summary>'+safe(m.name)+" · "+safe(m.title)+
    '</summary><div class="scroll"><table><thead><tr><th>Pericolo</th><th>Segnale e movimento</th><th>Contromisura</th><th>Possibile uso del gas</th></tr></thead><tbody>'+
    rows(guide.ideas[m.name])+'</tbody></table></div></details>');
});
document.querySelectorAll(".controls input").forEach(box=>box.addEventListener("change",()=>draw(siteIndex)));
draw(0);

// Ordinary anchors work on file:// and allow direct links into a section.
const links = [...document.querySelectorAll("nav a")];
function trackSection() {
  const y = document.querySelector("header").offsetHeight + 50;
  let index = 0;
  links.forEach((link,i)=>{if(el(link.hash.slice(1)).getBoundingClientRect().top<=y) index=i});
  if (innerHeight+scrollY>=document.documentElement.scrollHeight-4) index=links.length-1;
  links.forEach((link,i)=>{
    if (i===index) link.setAttribute("aria-current","location");
    else link.removeAttribute("aria-current");
  });
}
addEventListener("scroll",trackSection,{passive:true});
addEventListener("resize",trackSection);
trackSection();
