# RocketMan

Prima di aprire Godot, inizializza Git LFS nel repository e scarica le risorse con `git lfs install --local` e `git lfs pull`. Per avviare il gioco con controllo automatico delle immagini usa `sh tools/godot.sh`. Per aprire l’editor usa `sh tools/godot.sh --editor`. Se Godot non è nel percorso, imposta `GODOT_BIN` sul suo eseguibile.

## RocketMan arcade · Tempesta elettrica

F5 opens the [3D title menu](arcade/story/title_menu.tscn) in Earth orbit, with the Sfera and looping conversations. **Gioca** opens the wormhole and enters the [story director](arcade/story/director.tscn). The settings panel stores language, music and effects volume, and the proposed difficulty selection. Campaign save/resume and the difficulty-specific defeat rules still need to be implemented. See the [menu design](docs/design/menu-iniziale.md). The skippable deep-space opening leads to Cenere, where Robbie guides the first training expedition. Space, Esc, Enter or A/Start on the controller skip the prologue. After charging the battery on Cenere, choose **Decolla da Cenere** aboard the ship. The ascent opens the stellar map. Select and confirm Ocra to travel there. Its large story map uses the level-one ray, normal grenades and ladders without jetpack or gas collector. Return with 100 blue diamonds to recharge. Esc during the ascent opens the map immediately. Run [the arcade scene](arcade/ocra.tscn) with F6 to start directly at the sandbox lander. The captions and chart use [Italian](arcade/story/text/it.tres) by default. Launch with `sh tools/godot.sh -- --lang=en` to preview English, or `sh tools/godot.sh -- --stellar-map` to go directly to the test chart.

Press **Esc** during a cutscene to skip straight to the game. The **Cutscene** button in the editor lists the registered scenes.

Press **K** during the prologue or an arcade expedition to open the editor. Use **K** again or the arrow in the upper-right to hide and show the editor during playback. If you enter from the planet, Esc returns to the same expedition. Set the duration, camera angles, field of view and timed dialogue, then loop the shot or scrub the full scene. Save stores changes locally and keeps the editor open. Start game leaves the editor. Launch with `godot --path . -- --edit-intro` to open the editor directly.

Open **Esc → Cambia pianeta → Carta stellare** to simulate repeatable jumps. A level 1 galactic battery can cover up to three light-days per leg. The [route preview](docs/design/ocra-volo.md) does not change saves, spend diamonds or move the player.

**Esc → Campagna classica** opens the original campaign. You can also run [the classic entry point](scenes/app/game_root.tscn) with F6. Arcade runs are independent of campaign saves, production recipes and unlocks. The rest of this README describes the classic game.

### Launcher e editor dei livelli arcade

Avvia `sh tools/godot.sh arcade/editor/launcher.tscn` per scegliere l’esperienza completa, l’editor delle cutscene, la carta stellare, l’editor delle mappe o la prova diretta di un pianeta. Il pulsante Launcher torna al menu.

Nell’editor dei livelli scegli Cenere, Ocra, Ferrum, Viridia o Nox. Su Mac usa due dita per spostare la vista e il pizzico o Cmd + scorrimento per lo zoom. Con la modalità Mano o Spazio + trascina puoi spostarti anche con un solo dito. Su altri sistemi la rotella cambia lo zoom, mentre il tasto destro sposta la vista. Il clic sinistro applica il pennello. Puoi scavare o cambiare il materiale, posare/rimuovere scale, collocare diamanti sciolti dei cinque colori a coordinate sub-cella (Shift o SNAP per agganciarli al centro), aggiungere/rimuovere Blob e fenditure indipendenti, piazzare pericoli e spostare il cuore. I controlli +/− e lo slider arrivano a 240 pixel per metro. Lo zoom dettagliato mostra l’atlante delle rocce e gli sprite acquisiti dai modelli dei Blob. La griglia mostra coordinate in metri. La palette Pericoli permette di collocare e rimuovere funghi elettrici, lava, quarzi, spuntoni di fondale e funghi a soffietto. Il pannello Grafica mostra il catalogo condiviso di icone e sprite acquisiti dai modelli di gioco. Creature e liquidi già presenti sono visibili come riferimento. Le celle protette conservano il portello, il perimetro e i punti fondamentali degli ordini di Cenere. Il conteggio dei diamanti è il potenziale della mappa, non una garanzia di raggiungibilità.

**Salva** conserva la bozza in `user://map-drafts`, anche dopo il riavvio. **Prova** usa la bozza corrente, comprese le modifiche in memoria, con ritorno all’editor e album invariato. **Push al gioco** pubblica la mappa in `arcade/maps/<pianeta>.json` per le nuove spedizioni. **Pull dal gioco** recupera la mappa ufficiale e la sostituisce alla bozza dopo conferma. L’indicatore mostra se la mappa aperta è allineata al gioco e se ci sono modifiche da salvare. Annulla/Ripristina opera per pennellata. Le modifiche in corso dei diversi pianeti sono conservate mentre il launcher rimane aperto. Il Blob e il cuore del tutorial di Cenere restano nei punti previsti. Le nuove fenditure generano Blob secondo i pesi del pianeta.

Browse the [interactive arcade design guide](docs/design/arcade.html) for the atlas, companions, tools and blob tactics.

In the arcade sandbox, start on Ocra or choose **Esc → Cambia pianeta** for the spore forest of Viridia or the flooded depths of Nox. Each expedition begins with the astronaut stepping out of the lander. Blobs wait for your first action. The continuous landing platform provides safe footing. Dig down on either side and build a return ladder. Each planet has a different layout, with three hidden animals and a sealed lake. The gold Biosonar pulse marks a search area for species already in the album. Get close with a clear line of sight to spot an animal. Follow Luccivola's trail when it flees.

[Cave contours](arcade/caverns.gd) follow the digging grid. Look for stepped chambers on Ocra, paired vaults on Viridia and jagged shafts with submerged pockets on Nox. The layout stays the same on each visit to a planet. The landing platform and the two lake entrances have protected clearance.

The lake has two entrances. On Ocra and Nox, upgrade the ray to level 2 and drill through the layered rock, or bring Luccivola to the roots on the other side. On Viridia, either entrance responds to Sporello or the level 2 suit filter. The cyan marker helps you return to a gate after finding it. Open passages stay open during the expedition. Sporello also filters natural gas clouds. Acid and attacks from blobs remain dangerous.

Bring all three creatures and a cumulative 50 blue diamond equivalents aboard. Explore new habitats and follow gold markers for familiar species. A new friend travels in a bubble with its ability hidden. Return to the lander at the top of the permanent ladder and press **E** to board. When the hatch closes, passengers are deposited for free and the lab opens. Select a species in the lab to study it for 5 blue diamond equivalents. Select **Porta in missione** to equip a studied companion or **Lascia a bordo** to leave it on the ship. Press **Esc** or select **Torna alla spedizione** to step outside. Hazards pause during both animations. Only equipped companions fly alongside you and apply their skills. The victory menu lets you keep exploring and study the last arrival.

Prices and mission progress use blue diamond equivalents. The lab accepts all five colours. Lab purchases draw on other colours first, leaving as many blue diamonds as possible for construction. The lab offers three upgrades per tool for 5, 10 and 15 blue diamond equivalents. Cargo capacity grows separately from one to ten slots, at provisional prices from 5 to 13 blue diamond equivalents. The Biosonar tracks previously encountered animals and adds distance, then species names, then simultaneous signals. Pause to check the local encounter album. It persists across expeditions. See the [album rules and planned Robbie passages](docs/design/ocra-gas-e-pericoli.md#album-degli-incontri-e-radar). The suit filter slows contamination and the ship workshop reduces bomb recharge time. Research, equipment and wallet reset with each expedition.

Each new companion or captured gas bubble takes one slot. Equipped companions, prepared gas bombs and diamonds travel separately. A full pack leaves excess gas in the cloud and uncollected animals in the cave. The HUD shows the number and value of diamonds at risk. Returning through the hatch banks them. Robbie explains the shared slots. The loss screen identifies the fatal hit. On death choose **Riparti dalla nave** to resume on the same planet. Undelivered bubbles and unbanked diamonds are lost, animals return to their habitats, and the excavated world, banked stock, research and upgrades stay intact.

Jump on blobs, dash through them or use the lightning ray. Red blobs leap, green ones spit acid and violet ones trail mist. An acid hit stains the suit and knocks you back. Rock and waterfalls stop the shot. Electric blobs charge for 0.7 seconds within 3.5 m. Jump after their aim locks for the final 0.3 seconds or take cover.

The three hearts drain in quarters. A Coral fragment takes ¼ heart on contact. An adult blob or an acid shot takes ½ heart. An electric discharge or running out of air costs a full heart. Each hit grants 1.8 seconds of protection. The lost portion flashes briefly and the last heart pulses. The loss screen explains how much health you had and what took the last fraction.

Each map has one floating heart. Touch it to recover up to one heart. It stays put at full health and ignores the magnet. Digging underneath it makes it fall. Once used, it stays gone until a new expedition, even after a respawn. Capturing animals leaves health unchanged.

Open **Cintura** at the ship lab to craft supplies for the three slots below the weapons. Click a slot in the lab to store its item on board and retrieve it later for free. Unused supplies survive a respawn. In the field, click the icons, press **Z / X / C** or hold **RT** and press **X / Y / B**. **Mimetismo** (4 blue diamond equivalents) breaks blob targeting for 8 seconds, ending early on fire or dash. Contact and existing projectiles still hurt. **Richiamo** (7 blue diamond equivalents, one per belt) brings you and your cargo to the hatch after 2.5 seconds standing still on dry ground. Moving or taking damage cancels it without spending the item. **Ricarica totale** (8 blue diamond equivalents) restores all missing hearts.

**Coral** blobs split into two smaller, faster blobs when hit. A pinched waist means another split is possible. Expect up to two fragments on Ocra and four on Viridia and Nox. You have 0.4 seconds to react after each split. One rushes along the floor, the other jumps high after a delay. Try the dry room behind the breccia to the left of Ocra’s first ladder. See the [blob design table](docs/design/ocra-blob.md).

Resident blobs emerge from small, dark triangular holes in the cave wall. Each hole supports one family. After its defeat the opening rolls a new species and rest time. The same species can appear twice. Suspended holes over water or deep drops only release violet blobs. Initial patrols keep their designed species unless its weight is zero. When you are in sight, 3–8 metres away, a tiny blob squeezes out, inflates and bounces twice. You can hit it as soon as its body appears. It is harmless for that 1.5-second entrance. Block the hole with a blue cube, flood it or dig out the footing of a ground opening to prevent a birth.

| Planet | Red | Green | Violet | Coral | Electric | Egg | Rest |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ocra | 45% | 25% | 15% | 10% | 0% | 5% | 12–16 s |
| Viridia | 20% | 35% | 15% | 15% | 5% | 10% | 10–14 s |
| Nox | 10% | 20% | 20% | 15% | 20% | 15% | 8–12 s |

**Blob Ladro** is a masked visitor. One can appear while you carry a bubble, within 6 m of a visible wild creature, or anywhere on Nox outside the ship. A pink ring warns you before an empty thief teleports behind you. Turn around during the warning to cancel the jump. It steals one trailing gas or animal bubble and looks for cover. Land three hits less than 0.85 s apart before its health bar refills. Pick up the released bubble by moving close with a free slot. Banked cargo and equipped companions are safe.

**Blob Egg** patrols the surface to the right of the ship. Its spotted egg pops up slightly and arcs down when the blob bursts. The shell cracks on solid ground and releases Pepe, a black spider that runs along walls and ceilings. When its red eyes flare, dodge the leap. A bite costs ¼ heart. Pepe springs away and waits two seconds before preparing another attack. The blob drops any gem immediately. Defeat Pepe to earn the family's 75 points and start the hole's rest.

Every blob has an independent **50% chance** of carrying a gem, including each new birth. Every species can carry any colour. A swirling core means the blob is empty. Coral rolls once per family. One fragment inherits the original gem at each split. Defeat the final carrier to release it. Each defeated family awards 75 points.

Press **Esc** for gem values and your balance at risk. Blue, green, red, violet and yellow diamonds give 1, 2, 3, 4 and 5 blue diamond equivalents respectively. If a family carries a gem, the draw weights are 60, 30, 20, 15 and 12 out of 137. Each colour contributes equally to expected blob income. Pickups score 10 points per blue diamond equivalent. Spending leaves the five physical counters intact.

The [gem economy](arcade/gem_economy.gd) budgets 24 blue diamond equivalents per mined colour per 100 eligible underground cells. Eight blue veins yield three diamonds each and three green veins yield four each. Quotas round once per planet and include the starter veins. Each expedition has four loose starter diamonds and two per trail. The [economy simulator](docs/design/arcade.html#gemme) compares mining and combat using generated data.

Hold **Shift** to preview a crystal cube in the cell under the pointer. The dashed frame turns cyan on a valid target and red on a blocked one. Click once per block to seal a hole or extend a walkway. Each cube costs one available blue diamond. The preview shows the remaining supply. Breaking a cube gives no refund, loot, points or digging credit. Build within ray range in empty, dry cells with a clear line of sight. The ship, ladders and lake entrances stay accessible.

The single-deck lander sits above a 96 × 48 grid of one-metre cells. Look for blue light inside cracked rocks. Loose diamonds fly out, bounce and hover just above the ground. The suit magnet pulls nearby diamonds toward you through open space. Its starting range is 1.55 m. Each additional level adds 0.6 m and a faster pull.

Digging away a ledge drops diamonds, wild Mossback and ground blobs onto the next floor. Echofin swims while submerged and falls if the pool drains. Build a free ladder in any open dry shaft. Each press extends it from the bottom and preserves existing rungs. Each use adds up to 1, 4 or 10 blocks, then the whole shaft at maximum level. The fixed ship ladder is independent.

The jetpack recharges whenever the thrusters are off, including midair, on ladders and while swimming in water or acid. A full refill takes 3.2, 2.6, 2.1 or 1.7 seconds. Equipped Echofin increases flight time from 2.25 to 3.15 seconds and the refill rate by 20%. If the tank runs dry, hold **Space** or **A** to restart automatically at one bar (20%). When swimming, you rise to the surface and wait there until the jetpack is ready. Release jump to float and refill completely before a long climb.

Each lightning pulse stops at the first exposed rock face. Rock shields crystals and blobs from that pulse, even if it breaks. Hold fire to dig one layer per pulse.

| Arcade rock | How to dig |
| --- | --- |
| Earth and crystal deposits | Ray, dash or normal bomb |
| Stone | Two pulses with the starting ray, one with an upgraded ray or a bomb |
| Copper-coloured breccia with angular fragments | Normal bomb only |
| Layered blue-grey compact rock | Ray levels 2, 3 and 4 need three, two and one pulses respectively |
| Glossy black core | Indestructible. Dig around it |
| Satin beige landing pad | Three permanent blocks on each side of the ship’s ladder. You can dig underneath them. |

Contact with green or pink gas stains the suit. Acid of either colour works faster, even in shallow water. The suit and helmet change colour and the contamination meter pulses. A clogged jetpack sputters and smokes during flight. At full contamination it uses 65% more fuel and loses 20% of its climb speed and upward acceleration. Jumping and braking during a fall are unaffected. Follow the cyan indicator to a waterfall and stand in the spray until the cleaning bar fills and the suit sparkles. The ship also washes the suit for free each time you board. Both restore normal fuel consumption and thrust. Boarding also fills the partial heart, so 1½ hearts become 2 and 2 stay at 2. Waterfalls leave health unchanged. The waterfall follows the terrain down to the next rock and leaves a wet patch without filling the tunnels.

Robbie explains first encounters during each expedition. Low oxygen and contamination take priority over cargo tips. An interrupted tip resumes when there is time to read it, provided it still applies. Robbie remembers completed lessons after a respawn and repeats urgent low-air and full-cargo warnings as needed.

Opening a reservoir lets its contents spill, fall and level out through connected passages. Acid spreads through liquid it touches. Pink takes precedence when the two acids mix. Once submerged, swim in any direction or hold jump to surface. Only bombs work underwater. The ray, jetpack, dash and ladder construction return when you emerge.

The helmet holds 12 seconds of air in water or acid. Robbie warns you at 30%. At zero you lose a heart, then another every three seconds. Get your helmet above the liquid to refill in 1.25 seconds. Waterfalls and gas clouds leave the air supply intact.

| Action | Keyboard and mouse | Controller |
| --- | --- | --- |
| Move, climb, swim, aim | WASD or arrows, mouse for independent aim | Left stick, right stick to aim |
| Build or extend a ladder | L | Y |
| Enter the lab at the lander door | E | View / Back |
| Lightning ray | Hold left click, aim down to dig below your boots | X |
| Jump, then fly | Hold Space, land to refill | A |
| Place a crystal cube | Hold Shift and left-click | Hold LT, aim with the right stick and press X |
| Dash | Ctrl | RB |
| Select a tool | Click a slot or press 1 ray, 2 normal bomb, 3 intake, 4 green bomb, 5 violet bomb, 6 overload bomb | B |
| Cycle tools | B or right click | B |
| Collect green or violet gas | Hold left click and track the moving cloud | Hold X, aim with the right stick |
| Charge a throw and release, tap to drop | Hold left click | Hold X |
| Detonate normal bombs, including in flight | Q, Enter or middle click | LB |
| Pause, retry, switch to classic | Esc, arrows and Enter | Start, D-pad and A |
| Toggle audio | M | Y while paused |

Select **Ordine armi** in the lab to reorder the cycle. Use up/down to select a tool and left/right to shift it. Empty gas colours are skipped. The dotted path includes bounces. Normal bombs have four charges, initially refilling every 3.7 seconds. The launcher stays metallic for the round bomb with a fuse. Its band glows green for green gas or fuchsia for violet gas.

Use **B** to switch to **Aspiratore**. It draws natural gas directly into a carried sphere without spending charges. Its initial 2 m, 40° cone widens and reaches farther with upgrades. Stay back to skim the edge or move closer for a faster fill. You can hold the trigger safely as long as your body stays outside the cloud. The rising pitch and percentage track the fill level. Sporello protects you from natural gas and the filter slows contamination. The current can also draw in nearby gems and flying violet blobs.

Normal bombs jostle nearby objects on impact. A detonation scatters diamonds and loose bubbles, stirs clouds and pushes wildlife and surviving blobs. The wave reaches one metre beyond the damage zone. Rock shields targets at the instant of detonation.

A close normal-bomb explosion costs a quarter to one heart depending on distance and scatters 20% of the unbanked, unspent physical diamonds (at least one if carried, up to eight) away from the blast. After 0.8 seconds they can be collected again. On Cenere each hit costs at most half a heart and scatters at most one diamond. The usual hit immunity covers chained explosions.

**Collectible ingredients** are created by player actions and never placed by the map. Select **6** (or cycle with **B** within 10 m of a mushroom) and release the overload bomb while the electric arcs are visible. It uses the rechargeable normal magazine. When it lands, each mushroom that was discharging at release, within blast range and clear of rock, bursts into three floating fragments. Walk up to them or use the intake. The hatch banks ingredients separately for this expedition. Death loses only the ingredients still in transit. They do not occupy bubble slots, count as diamonds or have a recipe yet.

The glass level and percentage show how much gas you captured. You can top up a partial sphere of the same colour even with all slots occupied. At 100%, release and press again to start another sphere if there is space. Excess stays in the cloud. The lab combines deposits across trips and charges **100% of one colour and 2 blue diamond equivalents** per gas bomb, keeping any remainder. Prepared gas bombs burst on landing. The four-second cloud stops at rock, cannot be collected and leaves the terrain intact. Violet gas calms Viridia’s puffing mushroom until three seconds after the cloud clears. On Ocra, three quartz spikes rise in sequence on the eastern terrace at 4 m depth. Wait for them to retract or fly over them. A wave costs one heart. In the western cave at 31 m depth, a lethal lava fall pulses for 1.35 seconds before pouring from the wall. Wait for the last drop to land, then cross during the 2.6-second pause. Nox has retractable underwater spikes that cost half a heart. See [playable encounters](docs/design/arcade.html#pericoli) and [four further proposals](docs/design/ocra-gas-e-pericoli.md).

The score record lasts until you leave the arcade scene.

[Salto di cratere](arcade/music/ocra.ogg) is Ocra's original 30-second stereo loop at 128 BPM. Each of [Cenere](arcade/music/cenere.wav), [Ferrum](arcade/music/ferrum.wav) and [Viridia](arcade/music/viridia.wav) has its own 30-second stereo loop supplied by Paolo. [Fulmen](arcade/music/fulmen.wav) already has its track ready for its future expedition. Nox is awaiting its own music. The stellar map has a separate ambient theme. The [offline score and synthesizer](tools/audio/render-ocra.py) are optional.

Tested with Godot 4.7.2 Compatibility on Windows. After importing the project, run `godot --headless --path . -s res://tests/integration/ocra_arcade_smoke.gd` and `godot --headless --path . -s res://tests/integration/ocra_zones_smoke.gd`. For screenshots omit `--headless` and append `-- --capture`. The GdUnit suite includes [a complete arcade route](tests/unit/test_ocra_arcade.gd) and [liquid flow tests](tests/unit/test_ocra_liquid.gd).

## Classic campaign

Godot 4 exploration game about landing on unknown planets and building a home beneath a three-storey rocket. The playable prototype is native 2D, with metric physics and a faceted rock renderer. PC target: 1280 x 720 and 1920 x 1080, 16:9.

For Aurora: [a message from Paolo and how to experiment](docs/team/per-aurora.md). Repository agents read [AGENTS.md](AGENTS.md) first.

## Current Prototype

The November 10 component economy supersedes the older physical-room-cube workflow. Design catalogs for the full 12-planet game contain future and historical proposals, not a list of implemented features.

November 13 production update: placing a construction blueprint is a complete order in the human variant. Robbie collects ore, unloads at the ship, has the ship prepare only the first project's missing components, retrieves ready components, delivers and constructs on site while the player keeps digging. Projects follow strict original-placement FIFO: a blocked first project pauses the queue until resolved or cancelled. Ready stock and already-paid output, including manual orders, are reused before paying for more batches; only the shortfall is rounded up to existing recipe batches. There is no minimum stock or speculative production for later projects. This supersedes the November 12 manual-only production requirement. Player-controlled Robbie retains manual orders, pickup and assembly. Additional robot manufacture remains future design.

- Choose **Umano** or **Robbie** before the first departure. Start with Ocra; the first completed underground laboratory unlocks Viridia and Brina.
- Three-floor rocket: cockpit, bedroom/cryogenic crew, workshop. New arrivals start in the cockpit. The ship workshop already functions, but there are no free mineral stocks.
- One logical cell is one metre, or 40 prototype pixels. Mining, placement, collision and finite fluid simulation share this geometry.
- Controlled Robbie uses a 0.5 x 0.8 m capsule and compact artwork, so one-cell-high passages are traversable. The human remains 0.6 x 1.6 m. Body centers/bounds also drive mining, scanner/light origins, liquid exposure, placement and tight-tunnel save validation.
- Soil, stone and compact-rock excavation produce no cargo. Keep excavating even with a full hold or absent Robbie; valuable ore that cannot be collected remains on the ground.
- Collect copper, iron, crystals, quartz and rare cobalt. Pulse handles the starting ores; upgraded tools handle cobalt and compact rock. Anchor formations remain indestructible.
- A refused mining attempt shows a short fading message near the target as well as in the status bar: incompatible tools name the first suitable tool from the catalog (Risonatore for cobalt, Plasma for compact rock); indestructible cores say so explicitly. Refused attempts emit no extraction pulse and consume no energy. The message avoids the cargo/tutorial panels and clears when changing tools or returning home.
- Robbie carries materials and components: initial capacity 20, upgraded by 8 per drone level. Four components of one type occupy one cargo unit, rounded up. Companion Robbie automatically unloads when nearly full or after a brief collection pause; Y remains an optional manual dispatch. When playing Robbie, Y deposits at the accessible laboratory instead.
- Companion Robbie follows through explored safe passages anywhere on the finite planet, without a ship-distance or depth limit. Local assistance still requires being within 3 m and a clear path; the magnet has its own upgradeable local radius. Closed hatches, solid terrain and dangerous liquids still block movement. Installation power-link reach is separate and unchanged.
- Companion navigation includes collision-checked open air beneath and around the hull. An open hatch can lead to a separate left/right surface shaft without excavating beneath the rocket; a closed hatch or real hull wall still blocks the route. There is no teleport or automatic terrain removal.
- Production computer: right-click a reachable laboratory to inspect queue status and stock or optionally anticipate component needs with manual orders. Select batches and review owned/needed ingredients, time and energy before ordering. Multiple paid orders are processed sequentially per station; independent laboratories work concurrently. Paid queues persist, pause without power and retain output when storage fills. A human construction blueprint already authorizes its missing-component production; returning to the computer is not required. **Ritira componenti** remains available for manual/player-controlled-Robbie logistics. Maintenance and material transfers are secondary station actions.
- Right-click free space, choose a structure, then position its metric outline. Only an excavated, supported, reachable and safe footprint is valid. Human projects enter Robbie's strict placement-order queue, including when components are not ready. He prepares only the head project's missing components, physically brings them and stays on site for paid construction before advancing to the next project. Missing materials, blocked passages, damaged machinery or missing power at the head pause the entire project queue, never skip to an easier later project. Right-click a project for live status, optional manual assembly or cancellation; cancelling the head advances the queue. Player-controlled Robbie keeps manual assembly.
- The compact assembly popup shows item icons and component icons with available / required counts (**Hai / Servono**, e.g. 0 / 4). Green names indicate sufficient components; missing components and unaffordable names are gray. Human automatic logistics shows real ready stock across laboratories and Robbie as delivery information, never a remote payment. Manual logistics counts accessible cargo only. Unaffordable projects remain selectable.
- Pending-project popups show the current blocker directly below the cost, rather than only in the disabled button tooltip. The blocked first FIFO project gives a concrete reason, such as missing iron, a closed hatch, full output storage or unavailable power; later projects wait for it. The message updates as cargo, reach and laboratory power change; an unblocked project shows **Pronto al montaggio**.
- Lamps, pumps, gas fans, furnaces, gas-energy converters, greenhouses and water containers unlock after the first field laboratory. A field laboratory is a local component workshop, not remote access to the ship depot.
- Solar panels are available before the first field laboratory: supported outdoor 2 x 1 m projects costing 2 structural + 1 electronic component. Each active, enabled, healthy panel continuously generates 6 kWh/min (0.1 kWh/s), with no night cycle. A free automatic cable links directly to the ship at any distance, without a laboratory or industrial cable network. Multiple panels add their production to the shared ship battery, capped at its capacity; planned or assembling panels generate nothing. The existing free +15 kWh recharge remains an emergency service.
- Lamps can relay power: ship -> laboratory -> lamp -> lamp. The first link uses the laboratory radius (8 m at level I, +2 m per laboratory level); each lamp-to-lamp link is at most 8 m. Only active, enabled, healthy lights in safe cells relay power. All consumption belongs to one real source lab, with no self-powered lamp loops or double billing. A disabled/damaged intermediate cuts its branch unless another rooted path is available. Paid construction pauses without chain power; planned and assembling lamps never relay. Automatic red orthogonal cables show actual upstream parents, turn muted when unpowered and add no extra recipe cost or collider. Labs still require ship power/reach; fan and industrial-cable rules are unchanged. Pumps have no laboratory or ship-distance limit for placement, assembly or operation. Chains reconstruct after save/load.
- Underground ladders and background water pipes are immediate and free to place/remove. Internal ship ladders remain protected. Gas pipes and energy cables still consume components. All manual utility lines stay on a background plane below placed installations, ladders and characters, including pumps mounted directly on pipes. Installed utility lines remain dimly visible outside the explorer's light; they do not illuminate hidden terrain. Water pipes have a thicker casing and directional motion only on edges that actually transfer water, not merely because a pump rotor is spinning.
- Jetpack: five seconds of base thrust, instantly replenished by a real landing on a solid floor. Ladders and water do not recharge it. Ship energy no longer recharges the jetpack. Duration and thrust are separate parameters for future upgrades.
- The human explorer has procedural articulated walking, upward/downward ladder cycles, jump and jetpack-launch poses, sustained flight, falling and a brief landing compression. Mining aims the two-handed tool and retriggers recoil per pulse; the beam starts at its animated muzzle. These poses do not change movement or colliders.
- Hard landings flash the controlled human/Robbie red for 0.9 seconds and consume personal energy, not ship power or suit integrity. The penalty scales with downward impact speed above 440 px/s, capped at 50 energy points. Normal jumps are safe; jetpack braking reduces impact, and standing on the ground never repeats the penalty.
- Personal HUD vitals use two thin 4 px meters with percentages: amber energy and cyan suit integrity. The human rest panel shares the same widget and colors, updating during recovery. Controlled Robbie uses charge/hull labels; the cryogenic-crew panel does not offer human rest or recovery meters.
- Four initial bombs, finite laboratory replenishment, numbered placement and distance-safe ordered detonation. Blasts can damage installations; repairs cost components.
- Bombs bypass mining-tool compatibility for ordinary ores and pure veins, including cobalt, but never break compact rock (`bedrock`), indestructible cores or terrain protected by installations. Explosions are not a universal substitute for tool upgrades.
- Sealed irregular water, acid and oil reservoirs can leak into excavated tunnels. Natural gas pockets are temporarily disabled, including their cavities; retained gas physics is exercised only by explicit QA opt-ins. Darkness intensifies with depth; powered laboratories and lamps maintain local lighting.
- The terrain renderer blends rock faces and irregular fractures without changing physics. G reveals the diagnostic metre grid. The editor export `organic_terrain` permits visual A/B comparison with the previous renderer.
- Terrain mixes GPT-painted rock surfaces in continuous world coordinates, with seeded noise warping, large-scale strata and chipped exposed rims. Decorative silhouettes protrude 1-5 pixels into excavated space, without changing the square metre colliders. Images do not restart on each cell.
- Terrain geometry/UV/noise and sealed-pocket masks are cached. Four atlas-layer batches replace per-cell triangle submissions; illumination remains live and shared vertices are evaluated once per frame. Native pixel comparisons retain the prior appearance. Profiling commands and measured limits: [terrain performance](docs/technical/terrain-performance.md).
- Ore identity is hidden outside scanner mode, including already analysed deposits. Passive scanner waves place a centered icon on each detected special cell, without floating popups or group labels. Nearby identified cells show the material icon and a thin material-colored cell border; both fade together. Distant or insufficient-level detections use one neutral gray icon without a content-colored border. Hover identifies a current reveal only within 2.5/4/5.5/7 m at scanner levels I/II/III/IV, capped by detection range 4/5/6/7 m. Cobalt requires level III to identify. Traces fade over 2 seconds at level I (+0.7 seconds/level), clear when leaving scanner mode, and do not illuminate or excavate terrain. Discovered analyses persist in saves; scanner clicks do not perform point scans or emit an extraction beam. Bomb/jetpack modes also never emit that beam; their own placement/thrust controls remain.
- Water cavities are physically visible as continuous blue liquid with small rising bubbles, even before breaching their rock walls. Shapes follow the existing arbitrary cell masks, not rectangular containers; normal darkness still applies. Other sealed reservoir cavities remain camouflaged as host rock until breached. Visibility never releases fluid; rock removal still triggers leaks. Ambient audio clues are not implemented yet; existing Robbie danger warnings remain.
- Dispersed valuable ore yields 1 unit (65%), 2 units (25%) or 3 units (10%), including bomb excavation. Pure ore veins are finite irregular solid masks of copper, iron, crystal, quartz or cobalt: each block requires 10 mining strength and yields 12 units. The softer starter deposits remain unchanged. Exposed, lit pure faces show irregular continuous mineral seams and small inclusions over the painted host rock, rather than full-cell tints. The cached world-space decoration crosses cell boundaries without repeating a tile, leaves most rock visible and does not reveal buried ore or glow in darkness. Mining progress is visible on the selected block; metric collision geometry is unchanged.
- Ore falls and bounces in at most three weighted physical bundles per cell. Robbie seeks reachable fragments and attracts them with a 2 m magnet, gaining 0.35 m per drone module upgrade. Full cargo leaves all residual quantities on the ground; partial pickup, bundle counts, positions and velocities persist in saves. The autonomous worker returns for uncollected ore after unloading. Common soil/stone still produce no inventory items.
- New two-/three-piece drops briefly show a rising, fading x2/x3 at the broken block. One-piece drops and common rock have no badge; loading saved ore never replays old bonuses.
- Robbie's data-authored tutorial covers collection, room excavation and the first laboratory blueprint: automatic missing-component preparation, delivery and building in the human variant; manual orders, component pickup and assembly when controlling Robbie. Texts remain editable in the text-lab scene.
- Robbie's speech automatically inserts small catalog icons after named minerals, fluids and construction components, including plurals. Dialogue and replay retain the editable plain text; no icon markup is required in the text lab.

## First Laboratory

| Production | Ingredients | Output |
| --- | --- | --- |
| Structural batch | 4 iron | 2 structural components |
| Electronic batch | 3 copper + 1 crystal | 2 electronic components |

Mine **8 iron, 3 copper and 1 crystal** near the ship, clear a supported **4 x 3 m** room and place the laboratory blueprint. Robbie collects and physically unloads the ore; the ship prepares the missing components, then Robbie retrieves, delivers and constructs while you keep digging. Starting from empty component stock, this uses **2 structural batches + 1 electronic batch**, yielding **4 structural + 2 electronic components**. There is no forced return to the production computer. Basic batch recipes still take 2 seconds and 0.01 kWh at level I; costs are reserved once when submitted. In the controlled-Robbie variant, order those batches at the computer, then retrieve and assemble the components manually.

Automatic production is limited to the missing components of the first project in original placement order, after counting real ready stock and output already paid for. Existing batch sizes may leave a real surplus; it is reused, not a minimum-stock target. A blocked head reports its concrete reason and pauses later projects until resolved or cancelled. Robbie does not auto-mine, create ingredients, bypass cargo capacity, cross closed hatches or hazardous liquid passages, or spend remote materials directly at a project. Paid assembly pauses if the worker leaves. Unfinished orders, real cargo and project order survive save/load; tasks/routes are reconstructed. Multiple Robbie manufacture is not implemented.

Copper and iron lie immediately left of the access ladder. Three additional starter crystal blocks sit just beyond that iron on the same left-hand route, before deep hazards; the original right-hand crystals remain. Robbie's material hint explains the route. An actually blocked companion path takes precedence over tutorial hints; distance from the ship does not stop Robbie.

Assembly costs: solar panel 2 structural + 1 electronic; lamp 1 electronic; pump 2 structural + 2 electronic; fan 1 structural + 2 electronic; furnace 3 structural + 1 electronic; converter 2 + 2; greenhouse 4 + 2; water container 2 structural + 1 electronic. Solar panels occupy a supported outdoor 2 x 1 m footprint and need no first-lab unlock. Pumps now occupy one pipe-mounted cell without floor support; water containers occupy 2 x 2 m. Other machine footprints, activation times and power links are unchanged. No structure provides services while merely planned or still assembling.

The furnace remains optional for initial progression. It smelts copper ingots and quartz-based glass for the alternate electronic recipe. Rare cobalt allows a more efficient structural alloy. There are still only two construction-component types.

Runtime costs: [prototype_components.json](design/v1/prototype_components.json). Approved specifications: [free digging and components](docs/superpowers/specs/2026-11-10-scavo-libero-componenti-design.md), [blueprints as complete FIFO orders](docs/superpowers/specs/2026-11-13-project-orders-design.md). The [November 12 manual-only direction](docs/superpowers/specs/2026-11-12-production-orders-design.md) is historical and superseded for the human variant; optional manual production remains available.

Living crafting reference: [production map](docs/design/mappa-produzione.md), generated from the playable prototype's recipes and cost functions. It includes inputs, outputs, stations, unlocks and a reverse ingredient index, separately from future proposals. [Structured map](design/generated/production-map.json) is ready for a future ship-computer guide; that in-game screen is not implemented yet.

## Run And Controls

Open `project.godot` in Godot 4.6.3 and press F5 for the complete game, including protagonist selection. **Arriva subito al pianeta** skips flight and landing presentation without granting supplies. F6 on `scenes/prototype/rocket_home.tscn` or `robbie_home.tscn` starts an isolated sandbox and intentionally skips selection.

For construction playtests, launch the complete game with `-- --construction-test` (Godot editor/debug builds only). Fresh campaigns start with 24 structural and 40 electronic components in Robbie, using 16 of its 20 real cargo units. Recipes, first-lab unlocks and deployment constraints remain unchanged. Normal starts stay empty; loading a campaign replaces this initial stock with its saved cargo rather than granting more.

- A/D move; W/S climb; Space jumps or supplies jetpack thrust. There is no component-economy cube pickup/drop command.
- E interacts with the hatch/nearby laboratory. Right-click laboratories, machines or free construction space for their contextual menus.
- 1 mining tool, 2 scanner, 3 bomb, 4 jetpack. Left-click/F uses the selected tool; Enter detonates placed bombs from at least 4 m away.
- Playtest shortcut: in scanner mode, + / - (including the numeric keypad) adjusts a local level-I-IV override. It changes real detection/identification range, shows the level in the HUD and clears old scan waves; it does not purchase upgrades or modify the shared catalog/save data.
- B places a free ladder, Shift+B removes it; the extraction beam also removes underground ladders.
- T offers blue valves, water pipes, pumps, greenhouses and water containers, plus gas pipes and energy cables. P selects the water-pipe mouse tool without placing anything; T > Cavo energia selects red cables. Both accept left click/drag at the cursor with continuous cardinal cells and automatic elbows; Shift+left click/drag removes only the selected medium, right click or Escape exits. Rock, construction reach, material cost and pump-axis limits stop a stroke at its last valid cell. Gas pipes cost 1 structural component per metre; cables cost 1 electronic component per metre and may also run aboveground and inside the ship.
- Network lines use red for power, blue for water and green for gas. Automatic ship/laboratory/lamp leads use orthogonal 90-degree bends. The cable drawing itself is not a separate relay item: active lamps extend their rooted network in 8 m hops.
- I opens inventory; Y handles Robbie's delivery/deposit; H requests advice. Clicking companion Robbie repeats his last balloon.
- G toggles the grid; mouse wheel zooms; C switches close/overview camera; Home performs emergency return.

Controller bindings remain supported by the prototype, but complete hardware-controller QA and controller access to all new context menus remain outstanding.

## Industry And Crew

Gas pipes feed converters from finite real reservoirs; energy cables connect converters to furnaces or supply greenhouses as an alternative to local laboratory power. Free blue valves occupy rock cells beside water, leaving rock and water intact; all four faces accept pipes, without drilling, tools or orientation. Mining beams cannot excavate a valve's rock: right-click the valve and choose **Rimuovi valvola** first. This removes the valve without digging its rock. Free water pipes run in the background without collision, including behind ladders. Dangling ends never spill. Passive flow is limited to 0.35 units/s below the source head; powered pumps deliver up to 0.7 units/s with 6 m lift. A pump occupies one cell on an existing terminal or straight pipe, without a floor; corners and junctions are invalid. Right-click controls its switch and direction. Pump costs are unchanged and its buffer holds 8 units.

Water containers are normal 2 x 2 m construction projects costing 2 structural and 1 electronic component, unlocked after the first field laboratory. They hold 32 units and need no operating energy; paid assembly still consumes ship energy. Greenhouses store 4 units, retain seeds/crops, and grow only while actually consuming irrigation water and energy. A continuous red cable can connect their bottom-left energy socket to either red ship socket (below the blue booster valves) or the bottom-left socket of an operational laboratory, without a cable-length or greenhouse-distance limit. The shared ship battery pays real growth exactly once; a cut cable or unavailable source pauses crops. The existing nearby automatic laboratory supply and cabled gas converter remain alternatives. The machine panel shows the selected source and socket coordinates. Rain marks actual irrigation, not merely a connected pipe. Natural gas generation is currently paused, so ordinary new worlds cannot yet fuel converters or furnaces. Water pumps use the shared ship battery through an operational laboratory anywhere on the site, with no proximity gate or mandatory local relay. Empty batteries, disabled/damaged pumps and hazardous footprints still stop operation; the six-metre hydraulic lift limit remains separate from electrical distance.

Broken connections retain paid work and stored water; a greenhouse can use its remaining buffer before pausing. The ship has two permanent blue booster ports, each connected to its own 40-unit water tank, retained through travel and save/load. The ship starts with three seed potatoes; excavated capsules reveal other cultivars. Human food consumption restores personal energy; Robbie cannot eat crops. Only water is transported by hydraulics; mixtures, reactions, other tank fluids and buildable floors/volumes remain future work. Incompatible old hydraulic saves require a new game and are rejected without deleting files or replacing the current game.

In Robbie mode, the middle floor has upright cryopods for a male biomedical/technical scientist, a female botanist/chemist and a cat. The crew remains asleep; waking and specialist abilities are not implemented. Powered laboratories recharge Robbie's personal battery and repair his shell using ship energy. This maintenance is distinct from the jetpack's free landing recharge.

Ship battery upgrades increase the shared reserve from 60 to 100/140 kWh. Laboratory/device energy bars report actual charge and consumption, not a separate invented lab capacity. Off-world outposts and offline fabrication are not simulated.

## Saves And Texts

This experimental economy uses **new save slots**: `user://saves/campaign_components_v1.json` and `rocket_home_components_v1.json`, with `_robbie` before the extension for the robot variant. Old `campaign_v1.json`, `rocket_home_v1.json` and `slot_01.json` are not imported or overwritten. Start a new game to test this branch. Mixed economy payloads are rejected before restoring the current world.

Open `scenes/labs/robbie_text_lab.tscn` and press F6 to edit [robbie_texts.json](design/v1/robbie_texts.json), including variant overrides. The lab does not run or overwrite a campaign. See [tutorial authoring](docs/technical/robbie-tutorial-authoring.md).

## Verification

Use the installed Godot console executable as `godot`:

```powershell
godot --headless --path . -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests/unit/ --ignoreHeadlessMode
godot --headless --fixed-fps 60 --path . -s res://tests/integration/autonomous_robbie_smoke.gd
godot --headless --fixed-fps 60 --path . -s res://tests/integration/autonomous_robbie_safety_smoke.gd
godot --rendering-method gl_compatibility --fixed-fps 60 --path . -s res://tests/integration/organic_terrain_smoke.gd -- --capture
node tools/design/validate.mjs
node tools/design/check-ladders.mjs
node tools/design/build-item-icons.mjs --check
godot --headless --path . -s res://tools/design/build-production-map.gd -- --check
```

Additional component checks: `free_digging_smoke.gd`, `component_production_smoke.gd`, `component_assembly_smoke.gd`, `ground_jetpack_smoke.gd`. Independent suites still cover travel, hatch navigation, hazards/reservoirs, inventory/guide, workstations, industry, utilities, scanner and both protagonists. Historical cube-only command-line entry points delegate to their component replacements. Native `-- --capture` writes screenshots under ignored `reports/`.

## Assets And Further Design

The current economy has a dedicated set of 49 transparent, faceted SVG item icons in `assets/ui/items/`. Inventory, fabrication, construction, industry, tool slots and ship selectors use `scripts/data/item_icon_catalog.gd`; the production map exports the same paths. Levels and repair states share object identity. Regenerate assets with `node tools/design/build-item-icons.mjs`; no hidden-ore world markers are added.

Image/source-art assets are tracked with Git LFS, configured with skip-smudge. Fetch only when required: `git lfs pull --include="assets/**,source_assets/**"`. SVG icons are ordinary Git assets.

- [Full proposed design](docs/design/README.md)
- [Reservoir model](docs/technical/reservoirs.md)
- [Industry and crops](docs/technical/industry-and-crops.md)
- [Historical AI handoff](docs/technical/ai-handoff.md)
- [Steam release plan](docs/technical/steam-release-plan.md)

This is a development prototype, not yet a Steam export/release build or final 2.5D/3D art production.
