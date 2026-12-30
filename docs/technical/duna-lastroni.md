# Lastroni indistruttibili di Duna

La prova usa le celle indistruttibili esistenti (`Map.CORE`). Disegnare una superficie piena, una scala o una cornice richiede lo stesso materiale. Il profilo viene calcolato in partita. Le collisioni restano quadrate e le piastre metalliche restano separate.

## Raccordi

| Vicino | Risultato sul lato comune |
| --- | --- |
| Lastrone | Venature continue e nessun bordo interno |
| Vuoto o scala libera | Profilo irregolare, con rilievo solo visivo fino al 2,8% di cella sopra e all’8% sui fianchi e sotto |
| Roccia scavabile | Profilo frastagliato, ombra sottile e schegge del colore del vicino |
| Acciaio o cubo costruito | Separazione netta, senza schegge |

[Slab tiles](../../arcade/rock/slab_tiles.gd) esamina otto celle. I primi quattro bit indicano i lati in ordine basso, destra, alto, sinistra, con Y crescente verso l’alto. Il bit i+4 indica la diagonale fra i lati i e i+1. Conta solo se entrambi i lati sono collegati. Le 256 combinazioni producono 47 profili. Due blocchi in diagonale restano separati.

[Terrain](../../arcade/rock/terrain.gd) smussa gli angoli esterni e conserva entrambi gli estremi di ciascun lato condiviso. UV.y porta la maschera. COLOR.rg indica la posizione locale nella cella e COLOR.b la variazione del gruppo. UV2 adatta le facce al gruppo di celle connesse per lato fino a 6 × 4 celle. Oltre quella scala la proiezione si ripete a specchio con inclinazione variabile, anche sul fondo continuo della mappa. Lo [shader](../../arcade/rock/slab_tiles.gdshaderinc) misura le distanze dai bordi e dagli angoli rientranti. Il monolite sfaccettato mantiene le facce ferme durante lo scavo delle rocce ordinarie. Solo aggiungendo o togliendo celle indistruttibili si ricalcolano gli ingombri, anche quando due gruppi si uniscono o si dividono.

Ogni raccordo appartiene alla geometria del lastrone. Quando cambia una cella, passarla a `terrain.refresh(changed)` insieme alle altre modifiche del fotogramma. Vengono ricostruite le sezioni 4×4 interessate, comprese quelle confinanti. Il seme dipende da posizione e lato. Scavare una roccia elimina solo il relativo innesto e riposizionarla riproduce lo stesso profilo.

## Verifica e riuso

- Avviare `sh tools/godot.sh -s res://tools/duna_slabs.gd` per la tavola delle forme. In basso a destra si vedono anche contatti con roccia scavabile.
- Eseguire `sh tools/godot.sh --headless -s res://tests/integration/duna_slabs_smoke.gd` per verificare maschere, triangolazione, lati condivisi e pulizia dei quattro bordi dopo lo scavo.
- Nella [sandbox](../../arcade/duna_sandbox.tscn) scavare accanto alla scala di fuga. Verificare che il bordo calpestabile resti libero, le schegge scompaiano e le gemme rimangano leggibili.

Il sistema è attivo nella sandbox di Duna, su Cenere, Ocra, Ferrum, Viridia, Fulmen e Nox. Su Nox gli spigoli lilla della pietra indaco restano opachi per lasciare il bagliore ai funghi. Su Viridia il verde petrolio si accompagna a riflessi turchesi opachi. Su Ferrum le ombre sono bruno ferroso con bordi in rame opaco. Su Ocra il monolite è bruno ferruginoso con bordi ambrati. Le schegge riprendono il colore del terreno alla profondità del contatto. Cenere usa la mappa di allenamento di Ocra, identificata dal flag di tutorial, con ardesia e riflessi grigio perla. Per estendere la resa a un pianeta aggiungere la sua tavolozza a `FINISHES`, abbinare la tinta delle schegge al suo materiale locale in `_rock_joint` e verificare la resa nella tavola e in gioco. Su Fulmen i lastroni blu ardesia con riflessi viola mantengono le giunzioni elettriche per ogni cella, anche sulle facce continue. Verificare la propagazione con `tests/integration/fulmen_storm_smoke.gd`. Su Cenere, Ocra, Ferrum, Viridia, Fulmen e Nox, in **Terreno e scale**, il pennello **Indistruttibile** unisce le celle. **Scava** le separa. Con **Sprite** attivo l’editor usa lo stesso shader delle facce, con luce semplificata. **Prova** mostra anche i raccordi con il terreno. Duna rimane una sandbox separata.
