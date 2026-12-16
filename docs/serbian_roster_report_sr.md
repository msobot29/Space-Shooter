# Novi atlantski neprijatelji Srbije

Implementirano i provereno 7. novembra 2026, Godot 4.7.2. Postojeća četiri srpska tipa bila su stvarni funkcionalni neprijatelji, sa jednostavnom privremenom grafikom. Njihovi ID-jevi, osnovni HP, nagrade i postojeća infrastruktura ponovo su upotrebljeni; nova grafika i ponašanja nisu prebojene verzije starijih porodica. Gradovi, nivoi i minibossevi nisu ponovo pravljeni.

## Roster i dimenzije

| ID | Raniji privremeni tip → novi tip | Autorska širina × visina | Hitbox radijus | HP | Score / Scrap |
|---|---|---|---|---|---|
| 10 | Danube Skimmer → **Trident Lancer** | 54 × 60 | 21 | 20 | 300 / 18 |
| 11 | Orichalc Phalanx → **Orichalc Bastion** | 74 × 68 | 31 | 44 | 480 / 30 |
| 12 | Rift Harrier → **Nereid Phantom** | 54 × 62 | 20 | 22 | 330 / 20 |
| 13 | Abyssal Herald → **Atlas Ringcaster** | najviše 55 × 55 sa prstenovima | 22 | 26 | 360 / 22 |

Dimenzije su svetske jedinice, pre sitnog naginjanja/trzaja. Igralište ostaje 900 × 1200. Bastion je približno **1,35–1,37 puta širi** od običnih srpskih neprijatelja. Nema množenja skale pri spawnovanju. `SERBIA.VISUAL_SIZES` i `HIT_RADII` centralizuju dimenzije. Hitboxovi su konzervativni i ne obuhvataju ukrasne senke.

Grafika je originalna, napravljena u kodu i keširana kao Godot mesh geometrija: tamnoplavi trozubac sa tri prednja sečiva; providna morska utvara sa oklopnim fragmentima i perajima; tri nezavisno rotirajuća bronzana prstena sa reaktorom; širok bastion sa orihalkumskim pločama i cijan jezgrom. Nisu korišćeni tuđi filmski ili igraći asseti. Uvećani snimci jasno su označeni kao pregled umetničkih oblika; snimci gradova prikazuju stvarnu skalu igre.

## Kretanje i napadi

- **Trident Lancer:** ulazak odozgo kroz postojeći formation tween od 2,8 s; kontrolisano levo-desno kretanje do ±18 jedinica, sa prirodnim povratkom preko centra formacije. Tri mala projektila pod uglovima −0,22 / 0 / +0,22 radijana. Pri uništenju odvajaju se tri metalna dela uz kratke električne varnice.
- **Nereid Phantom:** glatko bočno talasanje do ±20 i najviše ±5 vertikalno; uklonjen je prethodni Harrier dive. Dve providne senke pojavljuju se 2,2 s u sedmosekundnom ciklusu. Senke se samo crtaju: nisu u `enemies`, nemaju sudar, HP, pucanje ili nagrade i nestaju zajedno sa stvarnim neprijateljem. Stvarni Phantom ispaljuje par blago razmaknutih projektila; pri smrti se rastvara u česticama, uz dva padajuća oklopna fragmenta.
- **Atlas Ringcaster:** sporo pomeranje do ±6; tri eliptično projektovana metalna prstena rotiraju različitim brzinama/smerovima. Reaktor se puni **0,85 s** pre šest pravolinijskih projektila, u fiksnom obrascu razdvojene krune. Centralni otvor je približno **66,5°**. Nema spirale, krivljenja ili električnih Tesla lukova. Pri smrti se tri prstena razdvoje i rotiraju, reaktor bljesne; sve koristi postojeći ograničeni pool i vek efekata.
- **Orichalc Bastion:** prednji red, malo stabilno pomeranje; dva spora konvencionalna projektila iz vidljivih donjih cevi, uz **0,70 s** najave. Nema hominga.

Konfigurisane brzine Lancer/Bastion/Phantom/Atlas su 260/200/235/175 jedinica/s; postojeći zajednički faktor 0,80 daje stvarne brzine **208/160/188/140**. Sudari i vidljiva veličina projektila koriste postojeći sistem. Globalna granica ostaje **36 projektila**. Salvo se ispaljuje samo ako ceo staje u granicu; napad podrške pod ograničenjem sačeka, bez dodavanja delimičnog nečitljivog salve. Direktor ne zakazuje novu najavu dok prethodna čeka.

## Bastion — postojeći oklop ostaje

**44 HP**, šest vidljivih ploča, postojeća funkcija `plates = ceil(HP / 44 × 6)`. Nije uveden novi armor sistem. Ploče otpadaju na HP pragovima:

| Preostali HP | Ploče |
|---|---|
| više od 36⅔ do 44 | 6 |
| do 36⅔ | 5 |
| do 29⅓ | 4 |
| do 22 | 3 |
| do 14⅔ | 2 |
| do 7⅓ | 1 |
| 0 | uništenje |

Redosled/centri svih šest ploča poklapaju se sa postojećim odvajanjima na radijusu 26. Pogodak koristi postojeće odvajanje, rotaciju krhotina, varnice, trzaj i završnu eksploziju. Kada ploče otpadnu, cijan jezgro ostaje jasno vidljivo. HP i nagrade ostaju isti; BRIMSTONE kredit je postojeća vrednost **3** za tenk, odnosno **1** za običnog neprijatelja. Stari hrvatski, bosanski i makedonski algoritmi oklopa nisu menjani.

## Gradovi, redosledi i formacije

- **Niš:** prva misija Lancer, druga postepeno uvodi Phantom, treća više Phantom jedinica; od četvrte mešane formacije sa Bastionom i kasnijom podrškom.
- **Novi Sad:** naglasak na Phantom/Ringcaster kombinaciji, uz Lancer podršku i do dva Bastiona u prednjem redu.
- **Kragujevac:** veći udeo Bastiona, do četiri istovremeno raspoloživa tenka, Lancer napadi i Ringcaster podrška.
- **Beograd 93–99:** sva četiri tipa; limit tenkova postepeno raste 2 → 3 → 4. Pritisak pucanja raste sa stvarnim brojem nivoa.

Interval direktora je 1,25 s na nivou 72 do 0,78 s na 99, nezavisno od odabranog prvog grada. HP nije proizvoljno povećavan po imenu grada. Postojeća gustina i broj neprijatelja ostaju: zamena tipa kada je tank limit popunjen ne briše neprijatelja. Zadržana su **dva logička talasa**, podgrupe i svih šest redosleda oslobađanja.

Bastioni koriste isključivo front slotove 12–15, na Y=700; slabi neprijatelji ostaju u zadnja tri reda, na Y=190/355/520. Ulazak se obavlja iznad ekrana. Ograničena bočna pomeranja, razmaci i postojeći player-clearance čuvaju donju zonu. Pozicija broda ostaje Y=960.

Identiteti i grafika Citadel Breaker / Danube Dreadnought / Iron Forge Titan nisu menjani. Kod nivoa 100 i njegova posebna grafika su identični početnoj kopiji. Tamo se preko istih ID-jeva vide novi oblici pratnje, ali finalni direktor i dalje sam upravlja grupama 10–15, pauzom 20 s i strogo vertikalnim projektilima; novi regularni napadi se tamo ne izvršavaju.

## QA — stvarni rezultati

| Test | Rezultat |
|---|---|
| Novi roster | **34.883 provere, 0 neuspeha** — kretanje, napadi/najave/otvori, cap, senke, pojedinačni kill, Scrap/score/charge, svih šest armor pragova i centri krhotina, cleanup, formacije i normalni/F2 paritet; ciljane regresije tri stare porodice oklopa |
| Postojeća Serbia suite | **29.381 provera, 0 neuspeha** — svi nivoi/formacije, svih sedam oružja, minibossevi, save/Continue, respawn, R/BRIMSTONE, shop/reward gate, svi redosledi |
| Samostalna provera šest redosleda | **144 provere, 0 neuspeha** |
| Level 100 regresija | **424 provere, 0 neuspeha**; nema promene tajmera, vertikalnih napada ili završetka |
| Postojeći weapon suite | **816 provera, 0 neuspeha** |
| Render/display | **24 provere, 0 neuspeha**; sva četiri grada na 1280×720, 1920×1080 i 720×960, Windowed/Fullscreen, fiksno igralište i resizable podrška |
| Godot MCP | Pokrenuta `serbian_roster_mcp.tscn`, **8 provera, 0 neuspeha**, bez script/runtime grešaka. Zabeležena su postojeća upozorenja iz drugih modula/testova. |

GTX 1050 Ti, Compatibility/OpenGL: tri kratka uzorka po 240 frejmova sa **15 živih neprijatelja, do 36 projektila i do 12 istovremenih zapisa efekata/krhotina**. Prosek **60,41 / 60,56 / 60,43 FPS** za 720p/1080p/portrait; p95 **16,73–16,79 ms**, najsporiji frejm **17,86 ms**. Probe uključuju dodatna sintetička ispaljivanja kroz pravi projectile cap i periodično ubacivanje stvarnih efekata radi opterećenja; to nisu dodatni talasi u kampanji. Merenje je kratko i VSync ograničeno.

CLI i dalje prijavljuje `Failed to read the root certificate store`; završni testovi prolaze. Početne greške u novim testnim skriptama i pogrešne pretpostavke testa o starim Sentinel pragovima ispravljene su pre završnih prolaza. Automatizovane provere nisu predstavljene kao ljudsko igranje.

## Snimci i izmenjeni fajlovi

Ukupno **19 PNG** snimaka u `build/serbian-roster-qa/`:

- [Sva četiri dizajna](../build/serbian-roster-qa/four-enemy-inspection-sheet.png)
- [Trident Lancer](../build/serbian-roster-qa/trident-lancer.png)
- [Nereid Phantom i senke](../build/serbian-roster-qa/nereid-phantom-echoes.png)
- [Atlas Ringcaster](../build/serbian-roster-qa/atlas-ringcaster.png)
- [Orichalc Bastion](../build/serbian-roster-qa/orichalc-bastion.png)
- [Sve faze ploča](../build/serbian-roster-qa/bastion-seven-armor-stages.png)
- [Stvarni pogodak i odvajanje ploča](../build/serbian-roster-qa/bastion-breaking-plates-gameplay.png)
- [Niš](../build/serbian-roster-qa/city-0-1280x720.png), [Novi Sad](../build/serbian-roster-qa/city-1-1280x720.png), [Kragujevac](../build/serbian-roster-qa/city-2-1280x720.png), [Beograd 1080p](../build/serbian-roster-qa/city-3-1920x1080.png)

Produkcija: novi `serbian_enemy_art.gd`; izmenjeni `serbia.gd`, `serbia_art.gd`, `serbia_combat.gd`; mala integracija izbora srpskih death efekata u `main.gd`. U `main.gd` nije menjan algoritam štete ili oklopa.

QA/dokumentacija: novi `tests/serbian_roster_test.gd`, `tests/serbian_roster_suite.gd`, `tests/serbian_roster_visual.gd`, `tests/serbian_roster_visual.tscn`, `tests/serbian_roster_mcp.tscn`; dopunjen `tests/serbia_suite.gd` za novu progresivnu Niš postavu i upareni RNG u proveri pariteta; `README.md` i ovaj izveštaj. Logovi/JSON/početne kopije nalaze se u istom QA direktorijumu. QA profili su izolovani od stvarnih čuvanja.

Ostaje ručna procena balansa novih obrazaca, kontrasta utvare na različitim pozadinama i umetničkog ukusa za proceduralni 2.5D stil. Nisu utvrđeni blokirajući problemi u završnim automatizovanim proverama. Ručno menjanje prozora mišem i cela ljudska kampanja nisu proglašeni obavljenim.

`project.godot`, oba fajla završnog susreta i boss sekcije srpskih modula proveravaju se prema početnim kopijama. Ranije lokalne izmene i oba Git stasha ostaju. Nisu izvršeni commit, push, pull ili reset.
