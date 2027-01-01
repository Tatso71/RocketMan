# Liquidi nell’editor Arcade

Apri **Elementi ambientali** su una mappa di spedizione. Cenere mantiene il tutorial guidato.

- **Acqua, Acido verde, Acido fucsia, Lava** dipingono ogni cella al **25%, 50%, 75% o 100%** (predefinito). Usa i pennelli 1×1, 3×3 o 5×5 anche per sostituire il contenuto di una pozza esistente.
- **Gomma liquidi** asciuga le celle dipinte senza cambiare la roccia.
- **Riempi cavità** usa il liquido selezionato. L’anteprima evidenzia gli spazi comunicanti sotto il cursore, inclusa la sua riga. La percentuale vale solo per questa riga, quelle inferiori sono piene. Una galleria laterale può collegare più vasche. Il riempimento sostituisce anche il liquido già presente.
- **Svuota cavità** segue le celle bagnate collegate per un lato, anche sopra il cursore. Una parete o uno spazio asciutto fermano la selezione.
- **Simula liquidi** applica fino a 180 passi da 1/60 s all’intera bozza. Si ferma prima se il flusso si stabilizza. Premi di nuovo per continuare. Puoi fermare la simulazione e annullare il risultato con un solo comando Annulla.

La simulazione usa la fisica di gioco. Le pozze a contatto si mescolano e prevale il tipo con priorità maggiore. La priorità decrescente è lava, acido fucsia, acido verde, acqua. Nella prova di Vulcania tieni la lava separata dagli altri liquidi. Non sono previste reazioni di solidificazione o vapore. Usa **Prova** per controllare i percorsi e l’habitat di Echofin. **Salva** conserva la bozza. **Push al gioco** pubblica la disposizione iniziale.

## Lava e cascata

**Lava** crea una riserva finita. **Cascata di lava** piazza una sorgente intermittente. Con la prima puoi scavare un varco e deviare la colata. Una pressione di **Simula liquidi** copre al massimo 3 secondi, quindi ripeti il comando per osservare uno svuotamento lungo.

Nella [Caldera tiepida](../design/atlante-fauna.html#Vulcania-lava) la prova usa una sacca a ovest della prima scala e una vasca più in basso. Il profilo della pozza e della caduta determina il contatto letale per Elio e Bombardino. Per i casi di prova vedi [Vulcania](../../tests/integration/vulcania_smoke.gd) e [Bombardino](../../tests/integration/bombardino_smoke.gd).

## Aggiungere un tipo

Aggiungi una voce in fondo a [Liquid.Catalog.TYPES](../../arcade/liquid_catalog.gd). Mantieni un identificativo testuale unico e stabile, un nome, il colore del pennello, la priorità e i colori lineari di superficie, profondità e schiuma. Scegli un effetto di contatto esistente (0 pulito, 1 verde, 2 fucsia). Un comportamento inedito richiede anche la logica di gioco corrispondente. Non riordinare gli indici già usati dalle mappe generate. Lo shader supporta 16 tipi.

Il campo facoltativo `liquids` salva le sole differenze rispetto alla mappa generata. Ogni riga contiene [x, y, identificativo, volume]. Il volume può essere frazionario fino a 1. Un identificativo vuoto con volume 0 rimuove il liquido originale. La bozza conserva il volume iniziale fino alla simulazione esplicita.

Verifica con `sh tools/godot.sh --headless -s res://tests/integration/map_liquids_smoke.gd` e, con grafica attiva, `sh tools/godot.sh -s res://tests/integration/ocra_liquid_visual_smoke.gd`.
