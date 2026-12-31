# Mappe arcade personalizzate

Questa directory contiene le mappe ufficiali pubblicate dall’editor dei livelli di Cenere, Ocra, Ferrum, Viridia, Nox, Fulmen e Duna. Il JSON contiene le modifiche alla mappa deterministica, comprese scale, diamanti, nemici, fenditure, pericoli e cuore. Le nuove spedizioni applicano i dati prima di creare geometria e oggetti di gioco.

- **Salva** conserva la bozza in `user://map-drafts` anche dopo il riavvio.
- **Prova** avvia le modifiche correnti in una spedizione temporanea.
- **Push al gioco** pubblica la bozza qui, pronta per le nuove spedizioni.
- **Pull dal gioco** recupera la versione ufficiale e sostituisce la bozza, previa conferma se diversa.

I diamanti si posano liberamente oppure al centro della cella tenendo Shift o attivando SNAP. Ogni Blob occupa una cella centrata nell’editor e viene sistemato dalla fisica all’avvio della spedizione. Le fenditure sono elementi indipendenti dai Blob posati. I pericoli utilizzano le stesse geometrie e connessioni del gioco. Le celle essenziali di Cenere restano protette.

La piattaforma di atterraggio è continua su ogni pianeta. Solo Cenere ha una scala laterale preinstallata e protetta per il tutorial. Le altre scale sono collocate e rimovibili nell’editor. Le scale seguono le celle libere effettive della mappa. Editor, caricamento della mappa e costruzione in gioco usano lo stesso controllo per le celle delle scale.

Il pannello Grafica usa il catalogo di icone condiviso e gli sprite dei modelli 3D. Per rigenerare questi ultimi, eseguire `sh tools/godot.sh -s res://tools/design/build-map-editor-sprites.gd` con un renderer grafico attivo.

La Breccia usa quattro campioni del terreno 3D per bioma, acquisiti con lo stesso shader del gioco. Rigenerarli con `sh tools/godot.sh -s res://tools/design/build-map-editor-breccia.gd` con un renderer grafico attivo.
