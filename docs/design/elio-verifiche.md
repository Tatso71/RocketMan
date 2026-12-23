# Elio · Verifiche dopo il cambio di personaggio

La tuta da minatore usa una scala grafica di 1,14. La fisica conserva le dimensioni precedenti. Il casco e il fucile possono quindi superare il contorno che attiva un contatto. Prima di ritoccare una collisione, verificare se basta correggere la posa.

**Come leggere la lista.** Le caselle indicano prove ancora aperte o interventi da valutare. Un test automatico sulla logica non garantisce che l'animazione sia convincente.

## Prima prova · Agave Infame su Ocra

La prova automatica in `tests/integration/ocra_natives_smoke.gd` conferma che passare accanto all'esca è sicuro, la presa trattiene Elio anche se tenta di volare e il rilascio funziona in uno spazio stretto. Nel fotogramma verificato le foglie coprono il busto. Avambraccio e fucile rimangono davanti alla morsa.

- [x] Entrare a piedi da destra e da sinistra. In tutte le otto prove la morsa è durata 30 passi a 60 Hz, con un solo evento di scatto e mezzo cuore di danno. Il test è in `check_agave_approach` nella suite dei pericoli di Ocra.
- [ ] Entrare in caduta da destra e da sinistra. Sfiorare le foglie e poi prendere il diamante. Controllare che la presa coincida con l'esca, senza assegnare la gemma.
- [x] Ripetere con e senza bombola e con l'arma puntata in alto e in basso. Mantenere la posa approvata con braccio e fucile visibili durante la stretta. Con la mira quasi verticale verso l’alto il guanto copre gli occhi. Con la mira verso il basso la smorfia resta leggibile.
- [ ] Rivedere insieme stelo, scatto, stridio, tremore e danno per mezzo secondo. Provare il rigetto contro un muro e sotto un soffitto. Nessun fotogramma deve trascinare Elio dentro la roccia.

File principali in `arcade/` — `hazard.gd`, `cast/hazard_model.gd`, `rush.gd`, `ocra.gd`, `cast/puppet.gd`.

## Priorità alta · Contatti e comandi

- [x] **Appoggio nella corsa sul piano.** I tre test in `tests/unit/test_ocra_stride.gd` passano. Il passo ora usa lo stesso perno dello scarpone del modello. Lo scorrimento in appoggio, prima di 0,036765 unità, resta sotto 0,0001. Il test controlla anche che l’escursione della testa rimanga fra 0,12 e 0,145 unità.
- [x] **Scala, logica.** `ocra_ladder_alignment_smoke` conferma che si può terminare la scala, scendere e tornare in superficie senza jetpack. Restano da verificare visivamente le pose di ingresso e uscita.
- [ ] **Cenere, corsa e atterraggio.** Invertire direzione sul bordo, saltare contro un soffitto e scendere in un pozzo largo un blocco. Controllare casco, punta degli stivali, malleoli e appoggio delle suole. Ripetere dopo una caduta lunga.
- [ ] **Scala.** Provare aggancio laterale, inversione a metà passo, arresto su un piolo, ultimo tratto incompleto e uscita in cima. Verificare che il casco resti unico e la schiena non mostri la fibbia anteriore.
- [ ] **Scala sotto tiro.** Sparare in entrambe le direzioni e in verticale. Controllare che la spalla rimanga dietro lo zaino, che i guanti non attraversino il busto e che il primo colpo parta dalla canna anche durante la rotazione.
- [ ] **Jetpack.** Distinguere il tutorial di Cenere, che blocca il volo, da una spedizione con gadget equipaggiato. Togliere e rimettere la bombola, controllare attacco dorsale, getto singolo, stivale posteriore, carburante esaurito e ripartenza.
- [ ] **Armi e costruzione.** Confrontare canna, mirino e punto colpito a distanza minima, in diagonale e sotto i piedi. Ripetere con raggio, bombe, aspiratore, raccolta gas, blocchi e scale. Verificare l'anteprima del blocco occupato da Elio.
- [ ] **Ombra.** Accendere e spegnere la torcia sulla scala, davanti a un muro e durante la mira. Verificare origine sulla lente del fucile, ombre, cristalli e reazioni dei pericoli. Provare mouse e controller.
- [ ] **Nave.** Entrare e uscire dal portello, riapparire e cambiare pianeta. Controllare scala, occlusione della visiera, bombola, posa e posizione dei piedi dopo il transito.

Riferimenti in `arcade/` — `cast/actors.gd`, `cast/puppet.gd`, `cast/stride.gd`, `ocra.gd`, `rush.gd`, `burrow.gd`, `belt.gd`, `intake.gd`, `helmet_light.gd`.

## Priorità media · Ambiente, pericoli e compagni

- [ ] **Ocra.** Sostare sullo Scorpiondino, schivare la coda e attraversare la nube. Provare anche gli aculei radiali dello Sputaspine. Confrontare il primo danno con il contatto visibile.
- [ ] **Pericoli generici.** Provare blob, proiettili, ragni, esplosioni e contraccolpo. Controllare direzione del colpo, espressione, lampeggio di invulnerabilità e sconfitta.
- [ ] **Viridia e liquidi.** Entrare in acqua, nuotare, riemergere e tornare a terra. Controllare pinne, bolle, casco al pelo dell'acqua, zaino, acidi, lava e pulizia sotto una cascata.
- [ ] **Gas e tuta.** Verificare fumo e sporco su visiera, corazza, guanti e getto, anche senza jetpack. Controllare la rimozione alla nave e l'occultamento con il gadget.
- [ ] **Flora e rocce.** Controllare che erba e foglie reagiscano sotto le suole. Provare terreno in primo piano e blocchi ricostruiti vicino alla testa.
- [ ] **Robbie e creature amiche.** Cambiare direzione e attraversare una strettoia con una creatura trasportata. Controllare che Robbie, bolla e indicatori lascino leggibili volto e mira.
- [ ] **Espressioni.** Alternare raccolta, sparo, sonaglio e danno ravvicinati. Controllare priorità, battito di palpebre e ritorno a riposo al normale zoom di gioco.

Riferimenti in `arcade/` — `blobs.gd`, `spider.gd`, `hazard.gd`, `rock/grass.gd`, `sparks.gd`, `cast/elio_face.gdshader`, `cast/elio_visor.gdshader`.

## Interfaccia e materiale da aggiornare

- [x] Plancia, icona HUD, cintura, catalogo e testi di Ombra aggiornati per **Luce sul fucile**. La visiera del progetto tecnico resta oscurata.
- [ ] Verificare tutorial e comandi in gioco con le diverse lingue.
- [ ] Verificare ritratti, guardaroba, anteprime dell'editor e altre tute. Il fattore 1,14 è specifico del nuovo Elio.
- [ ] Controllare le inquadrature di partenza e arrivo, le schermate di pausa e le anteprime delle missioni. Annotare dove resta il vecchio modello giallo.
- [ ] Aggiornare le immagini di gioco nella scheda Elio e nell'atlante dopo l'approvazione delle pose. Distinguere i concept storici dai render attuali. Controllare la coerenza con copertina e diario.

## Prova di fluidità ripetibile

Su Cenere correre a destra e sinistra per tre secondi invertendo ogni 0,7 s. Ripetere con mouse fermo e con mira attiva. Controllare il busto rispetto allo sfondo e le suole rispetto ai blocchi. Ripetere dopo pausa e riavvio.

- [x] Mac a 120 Hz, prova automatizzata. Durante la corsa a destra a piena velocità lo spostamento orizzontale per fotogramma rispetto alla camera è passato da −5,13…+5,27 a −0,12…+2,97 pixel a 1280 × 720. È una misura locale, non una garanzia per altri schermi.
- [x] Verificati posizione intermedia, simulazione invariata e salto immediato in caso di teletrasporto con `tests/integration/elio_interpolation_smoke.gd`.
- [ ] Ripetere su PC a 60 Hz e su schermo a frequenza variabile. Verificare che il ritardo visivo massimo di un passo di simulazione (circa 17 ms) non disturbi mira e raccolta.
- [ ] Confrontare anche Robbie, gemme, nemici, particelle e colpi con la camera in movimento. L'interpolazione di Elio non si estende automaticamente a questi elementi.


## Altri controlli automatici eseguiti

Sono passate le prove di esplosioni, costruzione, pericoli, carico, tutorial, percorso della spedizione, pilota, guardaroba, torcia e interpolazione. Il test grafico dei liquidi è passato con il renderer attivo e verifica la continuità del disegno dell’acqua. Il contatto del nuovo modello con il pelo dell’acqua va ancora osservato. All’uscita del test di interpolazione Godot segnala risorse audio ancora attive.

Le suite generali `ocra_zones` e `ocra_arcade` avevano già errori prima di questo controllo. Tenere separati i risultati delle prove mirate da quelli delle due suite generali.
