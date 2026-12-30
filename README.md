# RocketMan

Prima di aprire Godot, inizializza Git LFS nel repository e scarica le risorse con `git lfs install --local` e `git lfs pull`. Per avviare il gioco con controllo automatico delle immagini usa `sh tools/godot.sh`. Per aprire l’editor usa `sh tools/godot.sh --editor`. Se Godot non è nel percorso, imposta `GODOT_BIN` sul suo eseguibile.

## RocketMan arcade · Tempesta elettrica

F5 opens the [3D title menu](arcade/story/title_menu.tscn) in Earth orbit, with the Sfera and looping conversations. **Gioca** opens the wormhole and enters the [story director](arcade/story/director.tscn). The settings panel stores language, music and effects volume, and the proposed difficulty selection. Campaign save/resume and the difficulty-specific defeat rules still need to be implemented. See the [menu design](docs/design/menu-iniziale.md). The skippable deep-space opening leads to Cenere, where Robbie guides the first training expedition. Space, Esc, Enter or A/Start on the controller skip the prologue. Complete Cenere’s tutorial on the first visit and choose **Decolla da Cenere** aboard the ship. Later visits and other planets allow departure with unfinished tasks. Local takeoff and landing are free. Interplanetary travel requires a direct route within battery range. Each expedition stays in memory during the session. The ascent opens the stellar map. Select and confirm Ocra to travel there. Its large story map uses the level-one ray, normal grenades and ladders without jetpack or gas collector. Return with 100 blue diamonds to recharge. Esc during the ascent opens the map immediately. Run [the arcade scene](arcade/ocra.tscn) with F6 to start directly at the sandbox lander. The captions and chart use [Italian](arcade/story/text/it.tres) by default. Launch with `sh tools/godot.sh -- --lang=en` to preview English, or `sh tools/godot.sh -- --stellar-map` to go directly to the test chart.

Press **Esc** during a cutscene to skip straight to the game. The **Cutscene** button in the editor lists the registered scenes.

Press **K** during the prologue or an arcade expedition to open the editor. Use **K** again or the arrow in the upper-right to hide and show the editor during playback. If you enter from the planet, Esc returns to the same expedition. Set the duration, camera angles, field of view and timed dialogue, then loop the shot or scrub the full scene. Save stores changes locally and keeps the editor open. Start game leaves the editor. Launch with `godot --path . -- --edit-intro` to open the editor directly.

Open **Carta stellare** from the launcher to simulate repeatable jumps. A level 1 galactic battery can cover up to three light-days per leg. The [route preview](docs/design/ocra-volo.md) does not change saves, spend diamonds or move the player.

### Launcher e editor dei livelli arcade

Avvia `sh tools/godot.sh arcade/editor/launcher.tscn` per scegliere l’esperienza completa, l’editor delle cutscene, la carta stellare, l’editor delle mappe o la prova diretta di un pianeta. Il pulsante Launcher torna al menu.

Nell’editor dei livelli scegli Cenere, Ocra, Ferrum, Nox, Viridia, Fulmen, Duna o Abisso. Su Mac usa due dita per spostare la vista e il pizzico o Cmd + scorrimento per lo zoom. Con la modalità Mano o Spazio + trascina puoi spostarti anche con un solo dito. Su altri sistemi la rotella cambia lo zoom, mentre il tasto destro sposta la vista. Il clic sinistro applica il pennello. Puoi scavare o cambiare il materiale, posare/rimuovere scale, collocare diamanti sciolti dei cinque colori a coordinate sub-cella (Shift o SNAP per agganciarli al centro), aggiungere/rimuovere Blob e fenditure indipendenti, piazzare pericoli e spostare il cuore. I controlli +/− e lo slider arrivano a 240 pixel per metro. Lo zoom dettagliato mostra l’atlante delle rocce e gli sprite acquisiti dai modelli dei Blob. La griglia mostra coordinate in metri. La palette **Pericoli autoctoni** permette di collocare e rimuovere funghi elettrici (solo su Nox), quarzi, spuntoni di fondale e funghi a soffietto. In **Elementi ambientali** usa **Cascata di lava** e **Togli lava** per modificare i getti senza toccare i pericoli autoctoni. Il pannello Grafica mostra il catalogo condiviso di icone e sprite acquisiti dai modelli di gioco. Creature e liquidi già presenti sono visibili come riferimento. Le celle protette conservano il portello, il perimetro e i punti fondamentali degli ordini di Cenere. Il conteggio dei diamanti è il potenziale della mappa, non una garanzia di raggiungibilità.

Su [Duna](docs/design/duna.md) scegli **Pericoli autoctoni → Fessura di sabbia → Crea**. Imposta direzione, larghezza e portata, poi clicca in una cella libera. Con **Modifica** clicca sulla freccia o sulla fascia colorata e cambia i valori nel pannello. Con **Cancella** clicca sulla freccia da rimuovere.

**Terreno e scale → Acciaio indistruttibile** offre Piastra, Griglia e Condotto da 2×1 o 3×1 su ogni pianeta. Clicca sulla cella sinistra del condotto. L’anteprima mostra l’intera larghezza. Puoi usare **Scava** per togliere i blocchi aggiunti. Se tagli un condotto, le celle rimaste diventano piastre. Sulla prima fila di Fulmen puoi cambiare solo la finitura e la scala di accesso resta libera.

**Salva** conserva la bozza in `user://map-drafts`, anche dopo il riavvio. **Prova** usa la bozza corrente, comprese le modifiche in memoria, con ritorno all’editor e album invariato. **Push al gioco** pubblica la mappa in `arcade/maps/<pianeta>.json` per le nuove spedizioni. **Pull dal gioco** recupera la mappa ufficiale e la sostituisce alla bozza dopo conferma. L’indicatore mostra se la mappa aperta è allineata al gioco e se ci sono modifiche da salvare. Annulla/Ripristina opera per pennellata. Le modifiche in corso dei diversi pianeti sono conservate mentre il launcher rimane aperto. Il Blob e il cuore del tutorial di Cenere restano nei punti previsti. Le nuove fenditure generano Blob secondo i pesi del pianeta.

Browse the [interactive arcade design guide](docs/design/arcade.html) for the atlas, companions, tools and blob tactics.

[Atlante della fauna](docs/design/atlante-fauna.html) · Cenere has no companions. Story Ocra introduces Luccivola, who joins automatically on delivery. Choose Viridia in the launcher to explore the root forest.

In the arcade sandbox, start on Ferrum or use the launcher for the spore forest of Nox. The flooded depths of Abisso are available in the editor. Each expedition begins with the astronaut stepping out of the lander. Blobs wait for your first action. The continuous landing platform provides safe footing. Dig down on either side and build a return ladder. Each planet has a different layout, with three hidden animals and a sealed lake. The gold Radar pulse marks a search area for species already in the album. Get close with a clear line of sight to spot an animal. Follow Luccivola's trail when it flees.

[Cave contours](arcade/caverns.gd) follow the digging grid. Look for stepped chambers on Ocra, paired vaults on Nox and jagged shafts with submerged pockets on Abisso. The layout stays the same on each visit to a planet. The landing platform and the two lake entrances have protected clearance.

The lake has two entrances. On Ocra, Ferrum and Abisso, upgrade the ray to level 2 and drill through the layered rock, or bring Luccivola to the roots on the other side. On Nox, either entrance responds to Sporello or the level 2 suit filter. The cyan marker helps you return to a gate after finding it. Open passages stay open during the expedition. Sporello also filters natural gas clouds. Acid and attacks from blobs remain dangerous.

Bring all local creatures (four on Viridia, three on Ferrum and Nox) and a cumulative 50 blue diamond equivalents aboard. Explore new habitats and follow gold markers for familiar species. A new friend travels in a bubble with its ability hidden. Return to the lander at the top of the permanent ladder and press **E** to board. When the hatch closes, passengers are deposited for free and the lab opens. Select a species in the lab to study it for 5 blue diamond equivalents. Select **Porta in missione** to equip a studied companion or **Lascia a bordo** to leave it on the ship. Press **Esc** or select **Torna alla spedizione** to step outside. Hazards pause during both animations. Only equipped companions fly alongside you and apply their skills. The victory menu lets you keep exploring and study the last arrival.

Prices and mission progress use blue diamond equivalents. The lab accepts all five colours. Lab purchases draw on other colours first, leaving as many blue diamonds as possible for construction. The lab offers three upgrades per tool for 5, 10 and 15 blue diamond equivalents. Select the bubbles in the ship header to unlock the second and third transport bubbles for 5 and 10 blue diamond equivalents. Each newly rescued animal, gadget, gas vial or ingredient type occupies one bubble. The **Squadra** row shows active companions flying freely behind the pilot. Unlock its second and third positions separately for 5 and 10 blue diamond equivalents. The Radar tracks previously encountered animals and adds distance, then species names, then simultaneous signals. Pause to check the local encounter album. It persists across expeditions. See the [album rules and planned Robbie passages](docs/design/ocra-gas-e-pericoli.md#album-degli-incontri-e-radar). The suit filter slows contamination and the ship workshop reduces bomb recharge time. Research, equipment and wallet reset with each expedition.

Each new companion or captured gas bubble takes one slot. Equipped companions, prepared gas bombs and diamonds travel separately. A full pack leaves excess gas in the cloud and uncollected animals in the cave. The HUD shows the number and value of diamonds at risk. Returning through the hatch banks them. Robbie explains the shared slots. The loss screen identifies the fatal hit. On death choose **Riparti dalla nave** to resume on the same planet. Undelivered bubbles and unbanked diamonds are lost, animals return to their habitats, and the excavated world, banked stock, research and upgrades stay intact.

Jump on blobs, dash through them or use the lightning ray. Red blobs leap, green ones spit acid and violet ones trail mist. An acid hit stains the suit and knocks you back. Rock and waterfalls stop the shot. Electric blobs charge for 0.7 seconds within 3.5 m. Jump after their aim locks for the final 0.3 seconds or take cover.

The three hearts drain in quarters. A Coral fragment takes ¼ heart on contact. An adult blob or an acid shot takes ½ heart. An electric discharge or running out of air costs a full heart. Each hit grants 1.8 seconds of protection. The lost portion flashes briefly and the last heart pulses. The loss screen explains how much health you had and what took the last fraction.

Each map has one floating heart. Touch it to recover up to one heart. It stays put at full health and ignores the magnet. Digging underneath it makes it fall. Once used, it stays gone until a new expedition, even after a respawn. Capturing animals leaves health unchanged.

Select a **Gadgets** slot aboard the ship. The first is free, the others cost 5 and 10 blue diamond equivalents. The belt starts empty. Place optional gadgets in the map editor under **Gadgets**. Carry ordinary gadgets in a bubble and board the ship to secure them across planets. See the [Fulmen field guide](docs/design/fulmen.md) for the published encounters and editor-only placements. On Fulmen, the first ladder is the only opening in the indestructible steel deck. The first landing at 4 m contains a violet diamond and an abandoned suit. Follow the ladders through the dry galleries to the steel bunker at 47 m. The jetpack floats beside a second explorer and installs permanently on contact without a bubble or belt slot. Hold jump in midair to fly. Move or remove individual species under **Creature**. Move or remove a gadget for free without resetting charges or upgrades. The passive magnet extends pickup range by 0.6 m per level while fitted. Unused supplies survive a respawn. In the field, click the icons, press **Z / X / C** or hold **RT** and press **X / Y / B**. **Mimetismo** (refill for 4 blue diamond equivalents) breaks blob targeting for 8 seconds, ending early on fire or dash. Contact and existing projectiles still hurt. **Teletrasporto nave** (equip after discovery, starts with three charges, refill when empty aboard for 7 blue diamond equivalents) brings you and your cargo to the hatch after 2.5 seconds standing still on dry ground. Moving or taking damage cancels it without spending a charge. **Ricarica totale** (refill for 8 blue diamond equivalents) restores all missing hearts.

**Coral** blobs split into two smaller, faster blobs when hit. A pinched waist means another split is possible. Expect up to two fragments on Ocra and four on Nox and Abisso. You have 0.4 seconds to react after each split. One rushes along the floor, the other jumps high after a delay. Try the dry room behind the breccia to the left of Ocra’s first ladder. See the [blob design table](docs/design/ocra-blob.md).

Resident blobs emerge from small, dark triangular holes in the cave wall. Each hole supports one family. After its defeat the opening rolls a new species and rest time. The same species can appear twice. Suspended holes over water or deep drops only release violet blobs. Initial patrols keep their designed species unless its weight is zero. When you are in sight, 3–8 metres away, a tiny blob squeezes out, inflates and bounces twice. You can hit it as soon as its body appears. It is harmless for that 1.5-second entrance. Block the hole with a blue cube, flood it or dig out the footing of a ground opening to prevent a birth.

| Planet | Red | Green | Violet | Coral | Electric | Egg | Rest |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ocra | 45% | 25% | 15% | 10% | 0% | 5% | 12–16 s |
| Nox | 20% | 35% | 15% | 15% | 5% | 10% | 10–14 s |
| Abisso | 10% | 20% | 20% | 15% | 20% | 15% | 8–12 s |

**Blob Ladro** is a masked visitor. Place at most one per map under **Pericoli generici** in the editor. A pink ring warns you before an empty thief teleports behind you. Turn around during the warning to cancel the jump. It steals one trailing gas, gadget or animal bubble and looks for cover. Land three hits less than 0.85 s apart before its health bar refills. Pick up the released bubble by moving close with a free slot. Banked cargo and equipped companions are safe.

**Blob Egg** patrols the surface to the right of the ship. Its spotted egg pops up slightly and arcs down when the blob bursts. The shell cracks on solid ground and releases Pepe, a black spider that runs along walls and ceilings. When its red eyes flare, dodge the leap. A bite costs ¼ heart. Pepe springs away and waits two seconds before preparing another attack. The blob drops any gem immediately. Defeat Pepe to earn the family's 75 points and start the hole's rest.

Every blob has an independent **50% chance** of carrying a gem, including each new birth. Every species can carry any colour. A swirling core means the blob is empty. Coral rolls once per family. One fragment inherits the original gem at each split. Defeat the final carrier to release it. Each defeated family awards 75 points.

Open **Ordine armi** on board for the album and gem values. Blue, green, red, violet and yellow diamonds give 1, 2, 3, 4 and 5 blue diamond equivalents respectively. If a family carries a gem, the draw weights are 60, 30, 20, 15 and 12 out of 137. Each colour contributes equally to expected blob income. Pickups score 10 points per blue diamond equivalent. Spending leaves the five physical counters intact.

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
| Pause and adjust music or effects volume | Esc, arrows and Enter | Start, D-pad and A |
| Toggle audio | M | Y while paused |

Select **Ordine armi** in the lab to reorder the cycle. Use up/down to select a tool and left/right to shift it. Empty gas colours are skipped. The dotted path includes bounces. Normal bombs have four charges, initially refilling every 3.7 seconds. The launcher stays metallic for the round bomb with a fuse. Its band glows green for green gas or fuchsia for violet gas.

Use **B** to switch to **Aspiratore**. It draws natural gas directly into a carried sphere without spending charges. Its initial 2 m, 40° cone widens and reaches farther with upgrades. Stay back to skim the edge or move closer for a faster fill. You can hold the trigger safely as long as your body stays outside the cloud. The rising pitch and percentage track the fill level. Sporello protects you from natural gas and the filter slows contamination. The current can also draw in nearby gems and flying violet blobs.

Normal bombs jostle nearby objects on impact. A detonation scatters diamonds and loose bubbles, stirs clouds and pushes wildlife and surviving blobs. The wave reaches one metre beyond the damage zone. Rock shields targets at the instant of detonation.

A close normal-bomb explosion costs a quarter to one heart depending on distance and scatters 20% of the unbanked, unspent physical diamonds (at least one if carried, up to eight) away from the blast. After 0.8 seconds they can be collected again. On Cenere each hit costs at most half a heart and scatters at most one diamond. The usual hit immunity covers chained explosions.

**Collectible ingredients** are created by player actions and never placed by the map. Select **6** (or cycle with **B** within 10 m of a mushroom) and release the overload bomb while the electric arcs are visible. It uses the rechargeable normal magazine. When it lands, each mushroom that was discharging at release, within blast range and clear of rock, bursts into three floating fragments. Walk up to them or use the intake. The hatch banks ingredients separately for this expedition. Death loses only the ingredients still in transit. Fragments of the same kind share one transport bubble. They do not count as diamonds or have a recipe yet.

The glass level and percentage show how much gas you captured. You can top up a partial sphere of the same colour even with all slots occupied. At 100%, release and press again to start another sphere if there is space. Excess stays in the cloud. The lab combines deposits across trips and charges **100% of one colour and 2 blue diamond equivalents** per gas bomb, keeping any remainder. Prepared gas bombs burst on landing. The four-second cloud stops at rock, cannot be collected and leaves the terrain intact. Violet gas calms Nox’s puffing mushroom until three seconds after the cloud clears. On Ocra, three quartz spikes rise in sequence on the eastern terrace at 4 m depth. Wait for them to retract or fly over them. A wave costs one heart. In the western cave at 31 m depth, a lethal lava fall pulses for 1.35 seconds before pouring from the wall. Wait for the last drop to land, then cross during the 2.6-second pause. Abisso has retractable underwater spikes that cost half a heart. See [playable encounters](docs/design/arcade.html#pericoli) and [four further proposals](docs/design/ocra-gas-e-pericoli.md).

The score record lasts until you leave the arcade scene.

[Salto di cratere](arcade/music/ocra.ogg) is Ocra's original 30-second stereo loop at 128 BPM. Each of [Cenere](arcade/music/cenere.wav), [Ferrum](arcade/music/ferrum.wav) and [Viridia](arcade/music/viridia.wav) has its own 30-second stereo loop supplied by Paolo. [Fulmen](arcade/music/fulmen.wav) uses its own ambient track with independent distant thunder. The [Duna sandbox](arcade/music/duna.wav) uses a 60-second stereo loop at 112 BPM. Nox is awaiting its own music. The stellar map has a separate ambient theme. The [offline score and synthesizer](tools/audio/render-ocra.py) are optional.

Tested with Godot 4.7.2 Compatibility on Windows. After importing the project, run `godot --headless --path . -s res://tests/integration/ocra_arcade_smoke.gd` and `godot --headless --path . -s res://tests/integration/ocra_zones_smoke.gd`. For screenshots omit `--headless` and append `-- --capture`. The GdUnit suite includes [a complete arcade route](tests/unit/test_ocra_arcade.gd) and [liquid flow tests](tests/unit/test_ocra_liquid.gd).
