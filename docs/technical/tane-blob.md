# Tane dei Blob sui nuovi pianeti

Verificare le fenditure appena si prepara la prima superficie giocabile. Posare due tane vicine prima di approvare la grafica del bioma. La ripetizione del profilo e del taglio si vede subito in coppia.

## Riferimento Ferrum

![Tane di Ferrum in gioco](ferrum-tane.png)

Variante 3 approvata. Il masso irregolare con pietrisco è uno sprite indipendente (`arcade/rock/ferrum_outcrop.png`). Come su Ocra, la fenditura viene disegnata sopra dal materiale condiviso. Per i prossimi pianeti preparare un masso pieno con una faccia libera per lo shader. Usare Viridia come riferimento solo per una tana con apertura già dipinta.

## Come funziona oggi

- [Ocra, scena condivisa](../../arcade/ocra.gd) costruisce le tane da `s.blobs.fissures`. In superficie (`f.origin.y >= 0`) aggiunge un masso con `terrain.outcrop`, salvo su Viridia e Ferrum.
- [Terreno](../../arcade/rock/terrain.gd) prepara `fissure_material`. Cambiare il colore del materiale lascia invariata la sagoma del masso. Il taglio è disegnato dallo [shader](../../arcade/rock/fissure.gdshader).
- [Blob.Opening](../../arcade/cast/blob.gd) usa in superficie su Viridia un unico PNG trasparente, `viridia_nest.png`, con cavità già dipinta. Sottoterra resta il materiale procedurale.
- [Logica dei Blob](../../arcade/blobs.gd) usa `f.origin` per percezione e uscita. Mantenere questo punto e la posa indipendente di Blob e fenditure nell’[editor](../../arcade/editor/map_editor.gd).

## Procedura per il prossimo bioma

1. Catturare una schermata alla scala di gioco. Campionare roccia locale, direzione della luce, ombre e flora. Disegnare profili diversi con un ingresso leggibile, pareti interne in prospettiva, bordo illuminato e ombra di contatto. Evitare triangoli neri piatti e segnali riservati a minerali o nemici.
2. Esportare ogni variante come PNG trasparente separato in `arcade/rock/`, senza terreno, testo o sfondo. Annotare dimensioni, centro dell’apertura e linea di appoggio. Controllare i margini trasparenti.
3. Per estendere il codice, scegliere una sola volta la variante per pianeta e posizione. Usare la stessa scelta per omettere il masso generico e assegnare la texture illustrata. Evitare di aggiungere un booleano per ogni pianeta. Mantenere la variante stabile al rientro e differenziare quelle adiacenti. Questa selezione è da implementare.
4. Ancorare il disegno al punto di uscita, conservando le proporzioni. Con coordinate normalizzate dalla sinistra in alto, apertura (u,v), base b maggiore di v e quota di appoggio Y, usare la formula seguente. L’asse verticale del mondo cresce verso l’alto.

```text
H = (f.origin.y - Y) / (b - v)
W = H * larghezza_png / altezza_png
centro_x = f.origin.x - (u - 0.5) * W
centro_y = f.origin.y + (v - 0.5) * H
```

Su Ferrum la base dello sprite è al 97% dall’alto, Y=-0.08 e Z=-3.96. Il centro della fenditura è al 53% da sinistra e 54% dall’alto, Z=-3.3. Usare H minimo 0.98 per contenere il taglio anche vicino al suolo. Verificare sempre in gioco la copertura del bordo superiore.

Viridia usa u=0.58, v=0.46, b=1 e Y=-0.115. Rimisurare ogni illustrazione. Per una tana sospesa usare un ancoraggio alla parete dedicato. Conservare il piano Z di Opening e condividere le texture tra istanze.

## Collaudo prima di chiudere il pianeta

- [ ] Eseguire `python3 tools/check_asset_checkout.py` prima di avviare Godot con `sh tools/godot.sh`.
- [ ] In editor usare **Fenditura** per due tane contigue e una isolata. Provare anche **Togli fenditura**, salvare la bozza e riaprirla.
- [ ] In **Prova**, controllare che il Blob emerga dal vano e che Elio passi davanti. Nessun doppio masso, ritaglio, bordo trasparente visibile o base sospesa.
- [ ] Verificare ingresso in grotta, fenditure sotterranee, ritorno sul pianeta e resa di Viridia. Confrontare due schermate alla stessa scala.
- [ ] Registrare per il pianeta varianti approvate, ancoraggi, eventuali limiti e schermata di verifica. Distinguere flora decorativa e pericoli mimetici anche nell’album.
