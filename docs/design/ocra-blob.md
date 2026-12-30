# Spedizioni arcade · Tipi di blob e attacchi

[Indice](README.md) · [Gas, bolle e pericoli](ocra-gas-e-pericoli.md) · [Mappe](../../arcade/sites.gd) · [Comportamento dei blob](../../arcade/blobs.gd)

## Come riconoscerli

Il catalogo comprende sette tipi di blob. La distribuzione varia per livello. I Pippilettrici e i Saldatori della [Valle schermata](fulmen.md) seguono regole proprie e non nascono dalle fenditure. Su Ocra non compaiono Elettrici. Forma e colore anticipano l’attacco. Il nucleo mostra la ricompensa.

L’esploratore ha tre cuori divisi in quarti. Il Ladro ruba senza ferire. L’urto con gli altri adulti costa ½ cuore, quello con un piccolo di Corallo costa ¼ anche dopo la seconda divisione. Ogni colpo concede 1,8 secondi di protezione. La cattura lascia invariata la salute. Su ciascuna mappa trovi un solo cuore bonus.

| Tipo | Prima dell’attacco | Attacco |
| --- | --- | --- |
| **Rosso** | Si schiaccia a terra per 0,28 s. | Salta verso l’esploratore. Recupera per 1,12 s. |
| **Verde** | Si comprime per 0,48 s. | Sputa acido. Un colpo costa ½ cuore, contamina la tuta e respinge. Recupera per 2,2 s. |
| **Viola** | Nessun preavviso. Lascia la scia mentre ti insegue. | Vola fino a 3,05 m/s. Rilascia una nube contaminante ogni 0,28 s. Ogni nube dura 1,15 s. |
| **Corallo** | Dopo la divisione un piccolo si abbassa, l’altro si allunga prima di saltare. | Se lo colpisci si divide. Un piccolo scatta rasoterra, l’altro salta in alto. Ogni piccolo toglie ¼ di cuore al contatto. |
| **Elettrico** | La linea tratteggiata si illumina quando la mira si blocca, 0,3 s prima della scarica. | Entro 3,5 m carica per 0,7 s e spara un raggio da un cuore. Recupera per 1,5 s. |
| **Egg** | L’uovo maculato si vede nel blob turchese. | Salta come il Rosso. Quando scoppia libera con una piccola spinta verso l’alto un uovo che libera Pepe al primo impatto con il terreno. |
| **Ladro** | Il blob rosa con maschera nera punta la bolla più vicina. | Ingloba una bolla e cerca riparo. Servono tre colpi ravvicinati. |

## Blob Ladro

<img src="../../assets/ui/items/blob_thief.svg" width="64" alt="Blob Ladro">

Il Ladro compare solo dove lo piazzi in **Pericoli generici** nell’editor. Puoi inserirne uno per mappa. Una seconda posa lo sposta. Non rinasce dalle fenditure. Il portello e il mimetismo impediscono il furto.

A pancia vuota insegue le bolle a 4,6 m/s. Se ha una bolla da raggiungere può teletrasportarsi alle tue spalle. Un anello rosa indica l’arrivo per 0,45 s. Se ti giri, attivi il mantello, raggiungi la nave o blocchi l’arrivo, il salto si annulla. Dopo il salto deve aspettare 0,3 s prima di rubare e 5 s prima di saltare ancora. Con il bottino fugge a 4,8 m/s senza teletrasporto.

Quando raggiunge una bolla a distanza di presa, il Ladro la ingloba. Conserva il gadget, la creatura o la quantità esatta di gas, anche per un campione parziale. Compagni equipaggiati e carico depositato sono al sicuro. Ogni 0,32 s cerca una via di fuga fra i passaggi asciutti, favorendo svolte al riparo e gallerie con più uscite. Il segnalatore indica il bottino fuori schermo.

La barra sopra la testa perde un terzo a colpo. Dopo 0,85 s senza colpi la barra diventa turchese e si riempie in 1,15 s. Un nuovo colpo interrompe la cura. Tieni il raggio puntato su di lui per tre impulsi consecutivi.

Alla sconfitta la bolla resta sospesa e cerchiata d’oro. Avvicinati con uno spazio libero per riprenderla. A carico pieno puoi tornare alla nave, scaricare e poi recuperarla. Se perdi la vita, la creatura torna al suo habitat e il gas si perde come il resto del carico in viaggio.

## Blob Egg e Pepe

<img src="../../assets/ui/items/blob_egg.svg" width="64" alt="Blob Egg"> → <img src="../../assets/ui/items/spider_egg.svg" width="64" alt="Uovo"> → <img src="../../assets/ui/items/spider_pepe.svg" width="64" alt="Pepe">

Segui la superficie verso destra fino a x = 11 m. Colpisci il Blob Egg durante un salto. L’eventuale gemma cade subito. L’uovo sale di circa 18 cm e si sposta appena di lato. Un soffitto basso interrompe la salita senza rompere il guscio. L’uovo attraversa l’acqua e si rompe sul primo appoggio solido, anche su un cubo. Per 0,4 s dopo la schiusa Pepe è innocuo e invulnerabile.

Pepe è un ragnetto nero e peloso, con otto zampe e occhi rossi senza pupille. Corre a 5,2 m/s lungo il profilo dei blocchi, gira sugli spigoli e cammina a testa in giù. Se scavi il suo appoggio, cade. Quando la roccia ti separa da Pepe, il ragno esplora i due versi lungo la superficie fino a 24 m per lato e sceglie la strada più corta per raggiungere un punto di attacco. Se non trova un passaggio, si ferma e ricontrolla ogni 0,45 s. Entro 4,6 m, con visuale e traiettoria libere, fissa il punto di arrivo. Gli occhi diventano più luminosi per 0,35 s. Spostati dopo il segnale per schivare il balzo.

Solo il morso in volo costa ¼ di cuore. Pepe rimbalza via, cerca di mantenere 3 m di distanza e aspetta 2 s prima di preparare un altro salto. Puoi colpirlo con il raggio, schiacciarlo o attraversarlo in scatto. La tana resta occupata fino alla sua sconfitta, che vale 75 punti.

## Corallo

| Fase | Numero massimo vivo per famiglia | Taglia | Velocità di pattuglia rispetto all’adulto | Pianeti |
| --- | ---: | ---: | ---: | --- |
| Adulto | 1 | 100% | 100% | Tutti |
| Prima divisione | 2 | 70% | 130% | Tutti |
| Seconda divisione | 4 | 49% | 169% | Nox e Abisso |

Ogni figlio si divide solo quando viene colpito. Le due metà partono in direzioni opposte e rispettano la roccia. Per 0,4 s dopo la separazione restano innocue e invulnerabili. Questo intervallo lascia al giocatore il tempo di cambiare posizione e impedisce al fulmine di colpire i figli nella stessa scarica. Con la taglia si riduce anche l’ingombro, così i piccoli possono attraversare passaggi bassi.

Lo scattista si abbassa per 0,25 s e recupera per 1 s. Il saltatore aspetta altri 0,45 s, si allunga per 0,32 s e recupera per 1,4 s. Se il soffitto è troppo basso, rimanda il salto. Alla seconda divisione anche le due coppie partono con tempi sfalsati.

## Tane nella roccia

I blob presenti all’arrivo sono usciti dalle stesse tane poco prima dell’atterraggio. Il Ladro compare separatamente. Ogni tana ospita una famiglia alla volta. Alla morte dell’ultimo membro la tana estrae di nuovo specie e attesa secondo i [pesi del pianeta](../../README.md). Il Blob Egg ha il 5% su Ocra, il 10% su Nox e il 15% su Abisso. Le tane sospese sopra acqua o salti profondi ammettono solo il Viola. Per interrompere la nascita puoi coprire il foro con un cubo, allagarlo o togliere l’appoggio ai tipi terrestri.

La tana è una crepa buia. I bordi seguono la geologia locale, dall’arenaria di Ocra al muschio di Nox e al basalto violaceo di Abisso. Un rumore breve e qualche scheggia annunciano l’uscita. Il blob spunta al 30% della taglia, si gonfia oltre la larghezza normale e si assesta con due rimbalzi in circa un secondo. Diventa pericoloso alla fine dei 1,5 s di preavviso.

La nascita richiede visuale libera, distanza fra 3 e 8 m e dislivello entro 4,5 m. Al portello, sulla scala fissa e sotto la cascata le tane restano inattive. Finché si vedono solo le schegge puoi interrompere l’uscita avvicinandoti o nascondendoti. Appena spunta il corpo, il blob è un bersaglio e completa i rimbalzi anche se ti avvicini. Puoi colpirlo nell’aria. Conserva la stessa probabilità di portare una gemma e il Corallo si divide come di consueto.

## Premi

Ogni blob ha il **50% di probabilità** di portare una gemma. Il vortice indica un nucleo vuoto. Nel Corallo il sorteggio vale per tutta la famiglia. A ogni divisione un solo figlio eredita l’eventuale gemma. Il portatore finale la libera alla sconfitta, anche se altri piccoli sono ancora vivi.

Il pianeta determina quali colori possono uscire e i rispettivi pesi. Il nucleo mostra il premio già estratto. [Probabilità e simulatore delle gemme](arcade.html#gemme).

Ogni famiglia sconfitta vale 75 punti. Per il Corallo arrivano quando cade l’ultimo membro. Raccogliere una gemma assegna 10 punti per diamante blu equivalente. Riporta le gemme al portello per metterle al sicuro.

**TODO · Tabella dei drop dei nemici.** Definire per ogni specie e pianeta d’origine le ricompense (diamanti, ingredienti ed eventuali oggetti), con quantità e probabilità proporzionate alla pericolosità. Distinguere la probabilità di ottenere un premio dai pesi dei colori per pianeta. Rispettare i colori con probabilità zero e il sorteggio unico della famiglia di Corallo.

## Prove in partita

- **Ocra, prima scala.** Apri la breccia sulla sinistra e cerca il Corallo nella stanza asciutta. Colpiscilo vicino alla parete e osserva le due traiettorie. A destra della scala, nella stanza della nube verde, osserva invece la tana del Viola.
- **Nox, galleria a est della nave.** Separa una sola metà del Corallo. Confronta il profilo dei due piccoli tondi con quello del gemello che può ancora dividersi.
- **Abisso, galleria occidentale a 8 m di profondità.** Lascia separare entrambe le metà, individua il portatore se c’è una gemma e prova a recuperarla prima di sconfiggere gli altri.
