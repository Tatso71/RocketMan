# Ferrum · Terrazze di ambra

[Apri l’atlante illustrato](atlante-fauna.html#Ferrum-pericoli) · [Album delle figurine](album-figurine.md#ferrum) · [Mappa della produzione](mappa-produzione.md)

Ferrum ha tre pericoli autoctoni giocabili. La spedizione contiene tre Cristalli baionetta. Per incontrare Rimbombo e Cirripede usa i pennelli dei pericoli autoctoni o le prove dedicate. La cascata di lava è un elemento ambientale. Da Ocra servono quattro tacche per Ferrum e altre quattro per [Fulmen](fulmen.md). La fascia di asteroidi chiude il passaggio diretto a Brina. **Mossback** è la creatura amichevole del pianeta e amplia lo scavo delle bombe. La lava è un pericolo ambientale comune a più mondi.

## Rimbombo

![Rimbombo con le fauci aperte durante l’urlo](ferrum-rimbombo.png)

Una bocca che pulsa lentamente tradisce la roccia in cui dorme. Ogni rumore percepito entro 5,5 m accende una tacca e genera un piccolo anello. Dopo 3 secondi di silenzio le tacche iniziano a spegnersi, una ogni 1,2 secondi.

Alla terza tacca Rimbombo balza fuori. Riparati dietro la roccia oppure allontanati oltre i 4 m dell’onda. **Spara appena finisce l’urlo**, quando le venature si spengono. Lo stordimento dura 0,4 secondi. Se sopravvive corre a cercare un altro rifugio. Se lo elimini lascia **1 Goccia d’urlo**.

Nell’editor scegli **Ferrum → Pericoli autoctoni → Rimbombo**. Clicca su una roccia scavabile senza premi nascosti oppure su uno spazio asciutto con pavimento. Lascia due celle libere sopra per il balzo. In gioco Rimbombo sostituisce la roccia. Nell’editor **Togli pericolo** ripristina la cella originale.

Prova dedicata con `sh tools/godot.sh -s res://tools/rimbombo_preview.gd`.

## Cirripede

![Tridente, Laterale in carica e Ventaglio](ferrum-cirripede.png)

Tridente, Laterale e Ventaglio hanno lo stesso comportamento. Il tubo principale è solido. Salta quelli sul pavimento e osserva anche pareti e soffitti.

| Fase | Segnale | Come passare |
|---|---|---|
| Riposo | Guscio color ruggine, foro libero | Salta il guscio o usalo come gradino. |
| Carica | Ambra, filo di fumo e lapilli | Esci dalla traiettoria del tubo principale. |
| Getto | Rosso brace, vapore e pietrisco | Il vapore collegato al foro infligge mezzo cuore. I detriti sono innocui. |
| Fine getto | La coda di vapore si stacca | Puoi già attraversarla. |
| Morto | Guscio grigio, nessun getto | Sgretolalo con il raggio per raccogliere **1–3 unità di Cenere di ferro**. |

Le radici proteggono il singolo blocco di appoggio da raggio, bombe e scatto. La protezione resta dopo la morte e termina quando sgretoli l’ultimo guscio ancorato al blocco.

**Il gas definitivo è ancora da scegliere.** Nelle prove di Ferrum usa una bomba a gas verde e fai investire il guscio dalla nube. Questa combinazione è abilitata solo in anteprima.

Nell’editor scegli **Ferrum → Pericoli autoctoni → Cirripede** e una delle tre forme. Dipingi nella cella libera vicino alla faccia di roccia desiderata. Regola durata del getto, pausa e ritardo iniziale per ciascun esemplare. Il primo preavviso dura 0,85 secondi dopo il ritardo. Nei cicli successivi occupa la parte finale della pausa. Per alternare due getti con la stessa durata e pausa, sfalsa il secondo di mezzo ciclo.

Prova dedicata con `sh tools/godot.sh -s res://tools/cirripedi_preview.gd`. F5 riporta Elio all’ingresso della galleria.

## Cristallo baionetta

![Fila di cristalli in diverse fasi di estensione](ferrum-baionetta.png)

Le punte vibrano e scattano in sequenza dal lato da cui arrivi. La prima sale dopo 0,85 secondi, le successive a intervalli di 0,26 secondi. Segui l’onda e passa sul tratto appena rientrato. Per rimuovere una punta servono dieci colpi sul sostegno. Una bomba vale un colpo. Lo scatto non lo indebolisce.

Nell’editor scegli **Pericoli autoctoni → Cristallo baionetta**. Affianca più esemplari sullo stesso ripiano per creare una sequenza.

## Scoperta e trasporto

Avvicinati con la visuale libera per registrare ciascun incontro nell’album. Le tre forme del Cirripede condividono una voce. Le figurine nei box hanno una progressione separata.

Robbie raggruppa gli ingredienti in una bolla per tipo. Il numero in alto a destra indica le unità trasportate. Riporta le bolle alla nave per depositarle. La morte fa perdere il carico in viaggio.

## Da definire

- Flora autoctona, reazioni di ogni specie e condizioni per scoprirla nell’album. I ventagli dorati e gli arbusti a bacche rosse sono per ora elementi scenografici.
- Gas definitivo per il Cirripede e distribuzione dei nuovi incontri nelle gallerie.
- Calamorsa resta un’idea da sviluppare, esclusa dal conteggio dei tre pericoli.
