# RocketMan Arcade · Analisi delle prestazioni

15 dicembre 2026 · [Versione a33d155](https://github.com/Tatso71/RocketMan/commit/a33d15545417d99f9c5bba5909f24aa3f9c95a10) · [Benchmark Godot](../../tests/integration/ocra_performance.gd)

**La cache dei pannelli è attiva nell’interfaccia Arcade.** Per raggiungere 60 FPS ci sono 16,67 ms a disposizione per fotogramma. Nella versione di partenza a 720p, anche con la nave ferma, il solo disegno dei riquadri richiedeva circa 9–10 ms. La simulazione a riposo richiede meno di 1 ms per passo. Nella prova con i pannelli riutilizzabili resta un margine per mantenere nemici, liquidi e antialiasing.

## Verifica dopo l’integrazione

[Il gioco](../../arcade/instruments.gd) ora riutilizza [le geometrie dei pannelli](../../arcade/rounded_panels.gd) tra due ridisegni consecutivi. I riferimenti scadono quando una forma esce dalla cache. Ogni pulsante può cambiare posizione, colore e trasparenza indipendentemente dagli altri. Il benchmark chiama il disegno effettivo del gioco, con il disegno precedente disponibile solo per il confronto.

| Scenario | FPS 720p | p95 720p (ms) | FPS 1080p | p95 1080p (ms) |
|---|---:|---:|---:|---:|
| Ocra · nave | 90,9 | 13,34 | 94,3 | 12,66 |
| Ocra · grotta | 92,9 | 11,82 | 92,7 | 11,75 |
| Ocra · esplosione | 72,4 | 18,03 | 70,6 | 18,53 |
| Viridia · nave | 102,8 | 11,14 | 86,1 | 14,65 |
| Viridia · grotta | 87,6 | 14,13 | 71,6 | 18,90 |
| Viridia · gas viola | 87,2 | 14,65 | 84,6 | 13,46 |
| Nox · nave | 104,3 | 10,77 | 99,2 | 11,12 |
| Nox · pozzo | 98,7 | 11,76 | 97,5 | 11,71 |
| Nox · travaso | 81,6 | 15,09 | 71,8 | 16,41 |

Su Ocra, davanti alla nave a 720p, il tempo medio dei soli riquadri è passato da 9,30 a 0,26 ms. Le medie superano i 60 FPS in queste sequenze guidate. Restano alcuni fotogrammi lunghi, soprattutto durante l’esplosione su Ocra. I risultati valgono per la macchina e le condizioni descritte sotto.

**Verifica grafica** · Abbiamo confrontato 11 stati a ciascuna risoluzione. Coincidono tutti i pixel in partita sui tre pianeti, con le barre quasi vuote, durante gli allarmi, in pausa e nelle schermate cintura, ordine e pianeti. Nel laboratorio a 1080p cambiano due pixel su 2.073.600 lungo il bordo inferiore del casco, nelle posizioni (908, 400) e (1011, 400), con entrambe le selezioni provate. A 720p anche il laboratorio coincide.

## Confronti iniziali sul prototipo

Ogni riga riporta 120 fotogrammi. Gli FPS sono calcolati dal tempo medio. Il p95 è il tempo in millisecondi entro cui si conclude il 95% dei fotogrammi. L’ultima colonna conta quelli oltre 16,67 ms con la variante.

### 1280 × 720

| Scenario | FPS originali | FPS con cache | p95 originale (ms) | p95 con cache (ms) | Oltre soglia con cache |
|---|---:|---:|---:|---:|---:|
| Ocra · nave | 47,3 | 103,3 | 22,77 | 10,90 | 0/120 |
| Ocra · grotta | 43,5 | 85,5 | 24,53 | 13,61 | 2/120 |
| Ocra · esplosione | 37,3 | 75,9 | 33,80 | 17,61 | 11/120 |
| Viridia · nave | 46,4 | 97,4 | 23,28 | 12,05 | 1/120 |
| Viridia · grotta | 42,1 | 86,9 | 25,55 | 13,62 | 1/120 |
| Viridia · gas viola | 42,5 | 77,9 | 25,47 | 16,63 | 6/120 |
| Nox · nave | 49,2 | 104,8 | 22,34 | 10,63 | 0/120 |
| Nox · pozzo | 46,9 | 100,2 | 23,16 | 11,43 | 0/120 |
| Nox · travaso | 40,6 | 83,5 | 27,87 | 14,35 | 2/120 |

### 1920 × 1080

| Scenario | FPS originali | FPS con cache | p95 originale (ms) | p95 con cache (ms) | Oltre soglia con cache |
|---|---:|---:|---:|---:|---:|
| Ocra · nave | 46,7 | 89,5 | 22,96 | 13,78 | 0/120 |
| Ocra · grotta | 43,0 | 91,4 | 24,94 | 13,17 | 1/120 |
| Ocra · esplosione | 38,5 | 75,8 | 31,88 | 17,19 | 11/120 |
| Viridia · nave | 44,3 | 99,5 | 26,57 | 11,19 | 0/120 |
| Viridia · grotta | 40,7 | 89,0 | 27,66 | 12,74 | 1/120 |
| Viridia · gas viola | 41,6 | 88,6 | 26,74 | 12,73 | 1/120 |
| Nox · nave | 45,5 | 102,5 | 25,39 | 10,98 | 0/120 |
| Nox · pozzo | 38,9 | 99,9 | 34,52 | 11,39 | 0/120 |
| Nox · travaso | 39,4 | 77,4 | 27,43 | 14,95 | 1/120 |

A 720p sono state effettuate tre prove con l’interfaccia originale. La tabella riporta l’ultima. Sulle tre prove l’esplosione oscilla tra 37,3 e 39,9 FPS, il gas tra 42,3 e 43,6 FPS e il travaso tra 40,6 e 42,0 FPS. In superficie su Viridia si va da 38,0 a 46,4 FPS. I valori risentono del carico della macchina. Per le altre configurazioni la tabella riporta una prova completa ciascuna.

## Perché partire dall’interfaccia

Con la simulazione e la telecamera ferme, dopo 12 fotogrammi di assestamento per variante, la mediana su 60 fotogrammi a 720p cambia così. Gli shader che usano il tempo del motore possono ancora animarsi.

| Variante | Nave su Ocra (ms) | Pozzo su Nox (ms) |
|---|---:|---:|
| Ridisegno originale | 19,69 | 19,66 |
| Interfaccia visibile, comandi del fotogramma precedente | 7,06 | 6,89 |
| MSAA 3D disabilitato | 19,69 | 18,87 |
| Livello di acqua e gas nascosto | 19,61 | 18,00 |
| Rettangoli senza arrotondamento | 8,03 | 7,13 |
| Riquadri con `StyleBoxFlat` | 38,26 | 35,97 |
| Interfaccia ed effetti 2D nascosti | 3,40 | 3,66 |
| Geometria riutilizzata, interfaccia ridisegnata | 8,58 | 8,38 |
| Ripristino del disegno originale | 19,75 | 19,56 |

[Il pannello](../../arcade/instruments.gd) usa cinque riquadri sovrapposti. Per ciascun riquadro, [il codice di disegno](../../arcade/sparks.gd) costruisce 36 triangoli e 36 segmenti di contorno. In superficie 72 riquadri generano 5.184 chiamate a `draw_primitive` a ogni ridisegno. Godot le raggruppa. Alla nave si misurano 393 chiamate di rendering per l’intero fotogramma anche quando si riutilizzano i comandi precedenti. In quel caso si risparmiano 12,63 ms senza nascondere l’interfaccia.

La cache riutilizza un `ArrayMesh` per dimensione e raggio, con posizione e colore assegnati a ogni disegno. Mantiene i riferimenti per il disegno corrente e il precedente, così le larghezze variabili delle barre non si accumulano. Alla nave ferma il costo medio di `box` scende da 9,23 a 0,23 ms. La mediana dell’intero fotogramma passa da 19,69 a 8,58 ms. Sostituire i riquadri con `StyleBoxFlat` risulta più lento su questa configurazione.

**Controllo visivo** · Al termine di ciascun evento si blocca lo stato, si nasconde il 3D e si leggono i pixel RGBA dell’interfaccia originale e della variante. Zero pixel differenti nei sei confronti, uno per pianeta a ciascuna risoluzione. La controprova con angoli squadrati rileva differenze in tutti i casi. Le verifiche estese sono riportate nella sezione sull’integrazione.

## Picchi residui

Il primo fotogramma dopo ciascun evento a 720p supera la soglia anche con la cache.

| Evento | Originale (ms) | Con cache (ms) | Simulazione con cache (ms) | Preparazione scena con cache (ms) |
|---|---:|---:|---:|---:|
| Ocra · esplosione | 40,18 | 35,16 | 1,65 | 7,84 |
| Viridia · gas viola | 37,49 | 24,45 | 1,13 | 10,45 |
| Nox · travaso | 35,42 | 23,17 | 6,89 | 5,71 |

1. **Ocra** · L’esplosione rompe 16 celle. Nel test a 720p con cache è il solo evento con p95 oltre 16,67 ms. Misurare separatamente i blocchi di terreno ricostruiti, le particelle e gli oggetti espulsi durante la stessa esplosione. La preparazione della scena spiega solo una parte del picco.
2. **Viridia** · [La nube temporanea](../../arcade/rock/waterworks.gd) calcola una maschera di 48 × 48 punti alla creazione e quando cambia il terreno. Cronometrare `sync_bursts` direttamente, poi provare a rigenerare solo le maschere vicine allo scavo. Controllare che la nube resti bloccata dai muri.
3. **Nox** · [La simulazione](../../arcade/liquid.gd) riattiva tutte le celle liquide dopo lo scavo e [la superficie](../../arcade/rock/fluid_surface.gd) scorre l’intera mappa dell’acqua a ogni revisione. Nel test separato su 240 aggiornamenti il passo del liquido richiede 0,94 ms di mediana e fino a 9,67 ms. Aggiornare la superficie richiede altri 1,54 ms di mediana. Provare a limitare gli aggiornamenti alle colonne cambiate e alle vicine, verificando volume, mescolamento e collegamenti fra pozze.

## Simulazione e caricamento

Prova CPU separata senza rendering, 240 passi da fermo e 240 durante lo scavo verticale per pianeta. I valori sono mediane per passo in ms. Il tempo dei blob è compreso in quello da fermo. L’aggiornamento della roccia è cronometrato a parte, solo nei passi che modificano celle.

| Pianeta | Blob | Celle liquide iniziali | Da fermo | Di cui nemici | Scavo | Celle scavate | Aggiornamento roccia | Passi con modifiche |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Ocra | 62 | 188 | 0,86 | 0,68 | 0,98 | 25 | 1,76 | 19 |
| Viridia | 79 | 202 | 0,96 | 0,77 | 1,19 | 31 | 1,52 | 19 |
| Nox | 76 | 820 | 0,84 | 0,65 | 1,01 | 13 | 1,64 | 9 |

[L’aggiornamento dei blob](../../arcade/rush.gd) occupa gran parte del passo a riposo, ma il guadagno possibile qui è ridotto rispetto al ridisegno dei pannelli. Manterrei invariato il numero di nemici.

Nella prova grafica a 720p l’istanziazione e l’aggiunta della scena richiedono 1,22 s su Ocra, 1,17 s su Viridia e 1,06 s su Nox. La misura esclude il caricamento iniziale delle risorse e il primo fotogramma. Nel test CPU separato [il terreno](../../arcade/rock/terrain.gd) prepara 288 zone da 4 × 4 celle in 455, 440 e 393 ms rispettivamente. Le due serie non vanno sommate.

**Prossimo intervento consigliato** · Affrontare i picchi partendo dall’esplosione su Ocra. Come obiettivo di prova userei un p95 entro 16,67 ms su tutte le scene attive a 1080p, tenendo sotto osservazione anche il primo fotogramma degli eventi.

## Come ripetere le misure

Senza opzioni il test usa il disegno integrato e confronta i pixel. Con `--reference` misura il codice originale e le varianti a scena ferma. Dalla radice del progetto, con Godot 4.7.2 disponibile nel PATH, eseguire un comando alla volta. Su Windows si può indicare il percorso dell’eseguibile console di Godot. Per una verifica breve aggiungere `--quick` dopo il separatore `--` (30 fotogrammi attivi, 15 per variante statica, 60 passi CPU).

```powershell
godot --path . --disable-vsync --resolution 1280x720 -s res://tests/integration/ocra_performance.gd
godot --path . --disable-vsync --resolution 1280x720 -s res://tests/integration/ocra_performance.gd -- --reference
godot --path . --disable-vsync --resolution 1280x720 -s res://tests/integration/ocra_performance.gd -- --full-hd
godot --path . --disable-vsync --resolution 1280x720 -s res://tests/integration/ocra_performance.gd -- --reference --full-hd
godot --headless --path . -s res://tests/integration/ocra_performance.gd
```

- **Macchina di prova** · Windows, Intel Core i7-2600 a 3,40 GHz, Radeon HD 6800, Godot 4.7.2 stable da riga di comando, `gl_compatibility` con ANGLE e Direct3D 11 selezionati dal motore. Finestra fuori schermo, VSync disabilitato, FPS liberi e MSAA 3D 4×. Il flag Full HD imposta la finestra senza bordi per ottenere 1920 × 1080 effettivi. Verificare sempre `PROFILE viewport`.
- **Percorso** · Scena Arcade, eroe invulnerabile, input disattivato, tutti gli avversari presenti. Il benchmark posiziona il personaggio davanti alla nave e poi in grotta. Dopo 30 fotogrammi di riscaldamento misura ciascuna vista. Per gli eventi inizia la misura subito. Su Ocra la detonazione avviene nel passo simulato. Su Viridia e Nox l’innesco diretto di `_land_capsule` e `shatter` precede il cronometro. Il primo fotogramma comprende le conseguenze nella simulazione e nell’immagine.
- **Tempi** · L’intervallo parte prima della simulazione e termina al segnale `process_frame` successivo. Include disegno differito e attese del motore. Non misura separatamente il tempo GPU o la latenza del monitor. La durata di `box` è inclusa in `_draw`. La strumentazione aggiunge un piccolo costo. Il primo fotogramma e i percentili sono riportati separatamente.
- **Confrontabilità** · La simulazione usa passi da 1/60 s e un accumulatore limitato a 120 ms per aggiornamento. A parità di fotogrammi, la versione più veloce copre meno tempo di gioco. Le sequenze attive descrivono l’esperienza in quelle condizioni. Per isolare il costo del ridisegno usare i confronti a scena ferma. Ripetere le prove a carico di sistema simile, anche in una build esportata prima di fissare obiettivi per altre macchine.
- **Lettura** · Ogni riga `PROFILE` contiene un nome e statistiche JSON. Controllare anche stderr e la presenza di `PROFILE DONE OK`. Il benchmark verifica che il motore disegni davvero, che lo scavo rompa celle e che il liquido si muova. Il risultato OK riguarda la validità della prova. Valutare a parte tempi, `frames_over_budget` e `pixels.different`.
