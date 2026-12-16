# Combat improvements — 5. novembar 2026.

Implementirano u postojećem Godot 4.7.2 sistemu, bez novih grafičkih resursa, izmena project.godot, commit-a ili push-a.

## Ponašanje i izmerene vrednosti

| Sistem | Pre | Sada |
|---|---|---|
| Plasma osnovna / boss šteta | 12 / 12 | 21,6 / 21,6 (+80%) |
| Plasma interval, ROF 0–4 | 0,567 / 0,483 / 0,400 / 0,317 / 0,233 s | 0,850 / 0,725 / 0,600 / 0,475 / 0,350 s |
| Plasma brzina | 4059 px/s | 4059 px/s; postojeća swept nearest-hit kolizija |
| Plasma sa BRIMSTONE | jedan množilac 1,75 | 37,8 direktne štete; postojeći splash pri smrti |
| Plasma armor damage | 3 | 3 |
| Arc | leteći nosač električnog udara | trenutni električni puls, vidljiv 0,14 s |
| Arc šteta / mete | 8 / 6 / 4,5; najviše 3 | iste vrednosti, jednom po različitoj meti |
| Arc domet | postojeći lanac 130 px | prvi pogodak do 640 px napred u ograničenom konusu; skokovi do 130 px |
| Rift Serpent kugla | standardna balistička | 171,6 px/s = 65% standardnih 264 px/s, najviše 70°/s tokom 1,2 s |
| Rift Serpent paljba | zajednički slučajni izbor | sopstveni tajmer, 0,3 s najave; približno 4 s između uspešnih lansiranja |

Plasma zadržava postojeći okidač, Extra Bullets kapacitet i damage integraciju. Dodati su zeleni udarni prsten, belo jezgro i kratke varnice. Nema hitscan-a ni dvostrukog množenja štete.

Sentineli u normalnim severnomakedonskim formacijama zauzimaju pet odvojenih prednjih pozicija na y=666; slabije jedinice zauzimaju najviše šest redova na y=174–564. Rezervisane žive pozicije se ne koriste ponovo. Centri ostaju u igralištu i dovoljno udaljeni od broda. Oscilacije svake klase zadržavaju svoje frekvencije i oblik, uz smanjenu amplitudu unutar trake (najviše 10 px horizontalno i 6 px vertikalno) kako se pune formacije ne bi preklapale. Samostalne jedinice bez oznake formacije i boss putanje koriste dosadašnje kretanje. HP, armor break i paljba tenkova nisu menjani.

Samo Rift Serpent dobija homing. Ljubičasta kugla sa narandžastim obodom skreće postepeno i posle 1,2 s nastavlja balistički. Limit od četiri važi i za kugle kojima je praćenje isteklo, sve dok ne napuste ekran ili budu uništene. Rezervisane najave takođe ulaze u ograničenje. Zasićenje postojećeg ukupnog limita projektila odlaže lansiranje. Prva najava je blago razmaknuta po pozicijama. Neprijatelj van arene ne može da lansira kuglu. Pauza zaustavlja praćenje/tajmer; smrt i kraj aktivnog igranja prekidaju praćenje. Shield, God Mode i uklanjanje projektila koriste postojeći put kolizije. Abyssal Ray zadržava dva bočna hica; boss obrasci nisu menjani.

Arc koristi postojeći input i ROF cooldown: držanje FIRE ponavlja pulseve, otpuštanje prekida nova emitovanja. Svaki puls ima novu determinističku šaru sa belim/cijan jezgrom, plavim sjajem, ljubičastim rubom i sitnim varnicama. Prva vidljiva grana polazi iz oružja, a ostale tačno prate pogođene mete. Identitet rečnika mete sprečava ponovni pogodak i pri uklanjanju elemenata niza. Jedan kratak token u postojećem nizu projektila čuva Extra Bullets ograničenje, ali ne leti i ne nanosi drugu kolizionu štetu. Bez mete se prikazuje kratak električni udar napred bez globalnog auto-aim-a. BRIMSTONE dodaje narandžaste žeravice bez prekrivanja električne siluete. Boss šteta je izdvojena u zajedničku funkciju sa istim štitovima, nagradama i efektima smrti za sve oružje.

Vizuelna inspiracija: [Path of Exile Arc](https://www.poewiki.net/wiki/Arc) i [Risk of Rain 2 Ukulele](https://riskofrain2.wiki.gg/wiki/Ukulele). Nisu preuzeti grafika, zvuk ili animacije.

## Provere

- 22 Godot regresione grupe: ukupno **641.555 provera, 0 neuspeha** u završnim rezultatima. Novi skup ima 620.738 provera, većinom kombinatorne provere razmaka/prednje linije kroz simulirane frejmove. [Završni rezultati](../build/combat-improvements-qa/final-regressions.json).
- Šest Python testova build/save harness-a: prolazi.
- Plasma: svih pet ROF nivoa, direktna i boss šteta, BRIMSTONE jednom, postojeći swept pogodak pri 30/60/144/240 FPS. Najbliža meta prima jedan pogodak, uključujući segment koji izlazi sa ekrana.
- Arc: 1/3/6 obližnjih neprijatelja, najviše tri pogotka, zbir štete i broj vidljivih grana, kapacitet 0/8 Extra Bullets, BRIMSTONE, puls nestaje za 0,15 s. Postojeće provere hold/release, remap FIRE, ROF, pauze i smrti prolaze.
- Stvarne smrtonosne Arc grane i BRIMSTONE splash: svih 20 trial neprijatelja umire i broji se jednom; ponovljeni completion ne restartuje Level 51 i ne menja rezultat.
- Rift Serpent: najava pre lansiranja, brzina, granica skretanja, pauza, tačan istek praćenja, balistički nastavak, cap četiri, offscreen blokada, smrt, Shield/God Mode i očuvana dva Ray hica. Izbegavanje osnovnom brzinom, bez Shield-a, sa promenom pravca nakon praćenja prolazi pri 30/60/144 FPS. Neprekidno kretanje u zid nije bezbedna strategija.
- Sva četiri gradska skupa formacija: fizički položaj tenkova, razmak i granice kroz kretanje. Postojeće fleksibilne rute, svi boss-evi sa svim oružjima, armor break, Shop, save/load, geografija i Level 51 tranzicije prolaze.
- Uključeni su i simulirani 600-sekundni BRIMSTONE skill soak testovi za Triple, Arc i Plasma, sa vrhom od 65 aktivnih neprijatelja.
- Godot MCP potvrdio je verziju 4.7.2 i pokrenuo grafički QA scenario. Scenario se automatski zatvara po upisu JSON izveštaja; naknadni `get_debug_output` tada prijavljuje da nema aktivnog procesa.

## Snimci i performanse

Snimci su stvarno renderovani u 1280×720, 1920×1080 i 720×1280. U QA sceni koristi se izvorni 720×960 playfield sa očuvanim odnosom stranica i praznim trakama; project.godot nije menjan.

| Arc mete | 720p | 1080p | Portrait |
|---|---|---|---|
| 1 | [PNG](../build/combat-improvements-qa/arc-1-1280x720.png) | [PNG](../build/combat-improvements-qa/arc-1-1920x1080.png) | [PNG](../build/combat-improvements-qa/arc-1-720x1280.png) |
| 3 | [PNG](../build/combat-improvements-qa/arc-3-1280x720.png) | [PNG](../build/combat-improvements-qa/arc-3-1920x1080.png) | [PNG](../build/combat-improvements-qa/arc-3-720x1280.png) |
| 6, tri pogođene | [PNG](../build/combat-improvements-qa/arc-6-1280x720.png) | [PNG](../build/combat-improvements-qa/arc-6-1920x1080.png) | [PNG](../build/combat-improvements-qa/arc-6-720x1280.png) |

Dodatni snimci u istom direktorijumu: `tank-front-*`, `homing-*`, `plasma-impact-*`, `brimstone-arc-*`, `tesla-*` i `prism-*`. Arc je kratka cikcak veza; Tesla ostaje prsten, Prism putujući pravolinijski/razgranati zrak.

Grafički stres koristi 10/40/65 živih neprijatelja, držani Arc FIRE, homing i efekte tokom 120 frejmova po scenariju i rezoluciji. HP fixture sprečava smanjenje populacije; invulnerability štiti brod bez God Mode one-shot ponašanja. PNG readback nije deo merenja. [Izvorni FPS/p95 podaci](../build/combat-improvements-qa/visual-report.json).

Završni grafički prolaz: **620.747 provera, 0 neuspeha**.

| Rezolucija | 10 neprijatelja FPS / p95 ms | 40 neprijatelja FPS / p95 ms | 65 neprijatelja FPS / p95 ms |
|---|---|---|---|
| 1280×720 | 61,45 / 24,875 | 60,09 / 25,576 | 60,06 / 24,674 |
| 1920×1080 | 60,30 / 20,262 | 60,11 / 16,970 | 60,27 / 17,059 |
| 720×1280 | 61,24 / 16,763 | 60,13 / 16,766 | 60,14 / 16,774 |

Prosek je oko VSync granice od 60 FPS, ali p95 u 720p scenarijima pokazuje duže frejmove do približno 25,6 ms; nije dokazano odsustvo svakog mikroštucanja. Pri 40 i 65 neprijatelja zabeležene su četiri homing kugle, pri 10 dve.

Ograničenja: kratki automatizovani stres na GTX 1050 Ti/OpenGL compatibility sa VSync-om, a ne maksimalni FPS ili dugotrajni test na više uređaja. Testovi ne zamenjuju igračku procenu osećaja balansa. Headless Godot prijavljuje problem čitanja Windows root certificate store-a; testovi ipak prolaze i ne koriste mrežu. Postojeća upozorenja o integer division u drugim modulima nisu deo ove izmene.

## Izmenjeni fajlovi i bezbednost

- Produkcija: `main.gd`, `macedonia_combat.gd`, `macedonia.gd`.
- Novi QA: `tests/combat_improvements_suite.gd`, `tests/combat_improvements_test.gd`, `tests/combat_improvements_visual.tscn`.
- Usklađeni regresioni fixture-i: `tests/weapon_system_test.gd`, `tests/gameplay_polish_suite.gd`, `tests/brimstone_skill_test.gd`, `tests/macedonia_cities_test.gd`. Očekivanja nove Plasma štete/tajminga i trenutnog Arc pogotka zamenjuju pretpostavku o starom letećem Arc projektilu; boss/nagrade provere su zadržane.
- QA build integracija: `tools/build_playtest.py`, `tests/test_build_playtest.py`; dokumentacija: `README.md`, ovaj fajl.

QA fixture-i koriste izolovane profile; nije pravljen release/export niti prepisivan kampanjski save. `project.godot` SHA256 pre/posle: `242BAC03CD21B61C1F33B9E076A654FD259F3CDE9A2DA418B92B640E990AACE1`. Oba postojeća Git stash-a ostaju sa istim imenima i redosledom. Raniji lokalni rad ostaje u radnom stablu, uključujući postojeću izmenu project.godot u odnosu na Git HEAD. Nije rađen reset, commit ili push.

Pokretanje: `godot --headless --path . --script res://tests/combat_improvements_test.gd`; za grafiku `godot --path . res://tests/combat_improvements_visual.tscn`. Rezultati i PNG fajlovi su u ignorisanom `build/combat-improvements-qa/` direktorijumu.
