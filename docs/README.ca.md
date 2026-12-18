<div align="center">

[English](../README.md)　·　[Español](README.es.md)　·　**Català**　·　[العربية](README.ar.md)

<img src="../game/branding/iron-court.png" width="100" alt="Iron Court">

# Iron Court

**Combat cos a cos en 3D per a 2 a 6 jugadors**

### [Descarrega Iron Court per al Windows de 64 bits](https://github.com/sulaimanryani-do/Iron-Court/releases/latest/download/Iron-Court.exe)

Un sol fitxer · Sense instal·lació ni registre · Versió de prova V13

### [▶ Tràiler de 39 segons](https://github.com/sulaimanryani-do/Iron-Court/releases/download/v0.13.0/Iron-Court-Trailer.mp4) · [Pòster del joc](poster-in-engine.png)

<a href="https://github.com/sulaimanryani-do/Iron-Court/releases/download/v0.13.0/Iron-Court-Trailer.mp4"><img width="66%" src="trailer-preview.gif" alt="Avanç del combat amb una parada i un trencament de guàrdia"></a> <a href="poster-in-engine.png"><img width="24.8%" src="poster-in-engine.png" alt="Pòster amb els sis models del joc"></a>

[Descarrega el tràiler amb so](https://github.com/sulaimanryani-do/Iron-Court/releases/download/v0.13.0/Iron-Court-Trailer.mp4) · MP4 · 51 MB

</div>

Tria un dels sis guerrers i sobreviu a la ronda. A **Tots contra tots** guanya l’últim supervivent. A **Equips** guanya l’últim bàndol que queda dret. Pots jugar un duel, formar tres parelles o enfrontar-te a cinc jugadors alhora. Tothom comença amb 100 punts de salut i 100 de resistència. Cada arma té un abast, una velocitat i un dany diferents.

## Com jugar amb amics

1. Obre **Iron-Court.exe** i tria un àlies. Comproveu que tothom vegi **V13** a l’angle superior dret.
2. L’amfitrió tria **Juga → Crea una sala → Copia el codi** i envia el codi en privat.
3. La resta de jugadors trien **Juga → Entra amb codi** i escriuen els vuit caràcters. Podeu utilitzar minúscules i ometre el guionet.
4. Tria un guerrer disponible o deixa que l’amfitrió activi el sorteig. L’amfitrió selecciona l’arena i els equips i prem **Comença la partida**.

Per practicar sense connexió, tria **Juga → Juga amb bots**. Els bots detecten si repeteixes el cop ràpid. Poden bloquejar, parar o esquivar el cop. Una puntada trenca la guàrdia i deixa temps per contraatacar.

## Tria l’arma

La llança persa té l’abast més llarg. L’espasa llarga anglesa fa més mal amb un cop fort, però és més lenta i deixa temps per contraatacar. Cada guerrer només es pot triar una vegada. Els companys d’equip no es fan mal entre ells.

| Guerrer | Arma | Abast | Dany del cop ràpid | Dany del cop fort |
| --- | --- | ---: | ---: | ---: |
| [Roma](weapons/0.jpg) | Gladi | 1,91 m | 16 | 28 |
| [Vikings](weapons/1.jpg) | Destral danesa | 2,10 m | 17 | 33 |
| [Pèrsia](weapons/2.jpg) | Llança | 2,45 m | 13 | 26 |
| [Anglaterra](weapons/3.jpg) | Espasa llarga | 2,33 m | 16 | 34 |
| [Aràbia](weapons/4.jpg) | Sabre | 2,05 m | 14 | 27 |
| [Bizanci](weapons/5.jpg) | Maça de pues | 1,96 m | 15 | 32 |

Obre **Armeria** per comparar el cop ràpid i el fort. També pots prémer el nom de cada guerrer de la taula per veure’n una captura. L’abast es mesura en metres. La marca verda de la línia de temps indica el moment de l’impacte. Després ve la recuperació abans de poder tornar a actuar.

## Com capgirar un combat

- **Anticipa el cop.** Si actives la defensa entre 33 i 217 ms abans de l’impacte, fas una parada perfecta. Recuperes el cost de la defensa i guanyes 5 punts de resistència. Un bloqueig normal consumeix resistència.
- **Trenca la guàrdia.** Una puntada a un rival que es defensa et deixa 0,85 segons per atacar. Una esquiva precisa o un salt ben calculat per evitar una puntada et retornen 5 punts de resistència.
- **Guanya el duel.** Qui elimina el rival recupera 20 punts de salut. La salut i la resistència no superen els 100 punts. Si caus, pots seguir la partida com a espectador.

![Els sis guerrers d’Iron Court](home.png)

## Una distribució nova a cada ronda

Les sis arenes són Pati del Sol, Fort glaçat, Porta del Paó, Fort del Lleó, Soc de les palmeres i Pòrtic daurat. L’amfitrió pot repetir l’arena amb una distribució inicial diferent.

Tria una de les sis arenes. A cada ronda, l’amfitrió genera les posicions de sortida i el dibuix del terra. Tots comenceu a la mateixa distància del centre. Recuperes la resistència quan descanses a qualsevol punt de l’arena.

<img src="layout-a.png" alt="Primera distribució al Pati del Sol" width="49%"> <img src="layout-b.png" alt="Segona distribució a la mateixa arena" width="49%">

## Controls

| Acció | Tecla per defecte |
| --- | --- |
| Moure’s | W A S D |
| Cop ràpid o fort | Clic esquerre / E |
| Bloqueig o parada | Mantén premuda F o el botó dret per bloquejar. Prem just abans de l’impacte per fer una parada. |
| Esquivar o saltar | Space / Shift |
| Trencar la guàrdia amb una puntada | Q |
| Canviar d’objectiu o de jugador observat | Tab |
| Xat de text o crits de guerra | Retorn per al xat, Y i després 1–6 per als crits |
| Mode de micròfon o prémer per parlar | M per canviar de mode, mantén premuda V per parlar |

El micròfon comença apagat. A **Configuració** pots canviar les tecles de combat i ajustar el volum general, la música, els efectes, els crits de guerra i el xat de veu. La interfície està disponible en anglès, àrab, castellà, francès, català i xinès.

## Jugar en grup

Pots escriure al xat o fer servir sis crits de guerra amb subtítols traduïts. El xat de la sala s’esborra quan comença la partida. Tria entre micròfon apagat, prémer per parlar i micròfon obert. Només veus les teves barres de salut i resistència. Al final apareixen els guanyadors, les baixes i el dany.

## Joc en línia

L’amfitrió controla la partida i ha de mantenir la connexió. La sala necessita internet i un servei públic de retransmissió accessible per a tothom. **LAN** indica una connexió local directa per al moviment. No cal introduir cap IP ni obrir ports. El servei pot patir retards o interrupcions. Si perdeu la connexió, comproveu la versió i creeu una altra sala. Feu servir àlies i eviteu compartir dades privades.

---

[Novetats](https://github.com/sulaimanryani-do/Iron-Court/releases/latest) · [Desenvolupament i proves en anglès](development.md) · [Pòster del joc](poster-in-engine.png) · [Motor del joc](../game/godot-license.txt) · [Llicències de tercers](../game/COPYRIGHT.txt) · [Crèdits de les veus](../game/VOICE-CREDITS.txt)

Versió de Windows sense signatura per a proves no comercials. Les imatges dels guerrers i les arenes provenen de Godot. Les veus s’han generat localment amb Piper.
