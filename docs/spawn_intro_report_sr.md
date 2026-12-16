# FPS pri formacijama i novi LevelIntro

Implementirano 7. novembra 2026, Godot **4.7.2.stable.official.ed1daf0bf**, NVIDIA **GTX 1050 Ti**, Compatibility/OpenGL. Postojeći rad u projektu i oba stasha su sačuvani; nema commita, pusha, pulla, reseta ili restore operacije.

## 1. Utvrđen uzrok

Veliki trošak bio je **ponovljeno proceduralno crtanje**, posebno hrvatske pune formacije, poligona krhotina, varnica, prstenova i pickup simbola tokom grupnog uništenja. Nije potvrđeno da je instanciranje enemy scena glavni problem: obični neprijatelji su Dictionary zapisi, bez zasebnih SceneTree čvorova. Aktivacija talasa kreira **0 novih engine Object instanci i 0 novih čvorova**, uz 23/24/25/27 novih enemy zapisa u odgovarajućim probama. Izmereno vreme same aktivacije je približno **0,2–0,4 ms**.

Zadar 15 je reprodukovan kao treći izabrani hrvatski grad, sa stvarnih **46 neprijatelja** iz dve postojeće formacije. Snimak Bandicama nije bio priložen kao video fajl; reprodukcija je izvedena prema navedenom nivou/opterećenju, a nije predstavljena kao identičan frejm sa 176. sekunde.

Provereni su scheduler, ulazak, movement, swept collision, projectile update, kill/reward putanja, armor feedback, pickupi, multiplikatori i pozadina. U punoj Zadar sceni posle izmene glavni `_process` prosečno iznosi oko **0,78 ms**, enemy update **0,48 ms**, projectile update **0,08 ms**, dok je CPU deo `_draw` oko **1,66 ms**. Zato nisu uvedene nepotrebne nove kolizione strukture ili pool neprijatelja.

## 2. Poređenje na stvarnom release izvršnom fajlu

Mereni su zasebno debug/editor-engine prolazi i stvarni Windows release template; oba završna release JSON izveštaja potvrđuju **`debug_build=false`**. Release QA paketi nemaju MCP autoload i koriste izolovane QA profile, bez pravih save/preference fajlova. To je razvojna measurement scena u release template-u, ne novi distributivni build cele igre.

Uslovi: isti deterministički nivo/seed, iste formacije i resursi, prozor **1280×720**, isti logički **960×1280 SubViewport**, isti presentation scale; VSync je isključen samo u QA sceni radi vidljivog budžeta frejma. Po 90 frejmova za ulazak/punu formaciju i 32 za najskuplji trenutak efekata. U destruction uzorku efekti su namerno zamrznuti radi izolacije crtanja; trajanje efekata u produkciji nije menjano.

QA host preskače menu/audio inicijalizaciju i koristi kontrolisan ulaz i zaštitu igrača, ali poziva stvarne produkcione combat, reward i draw funkcije. Zato su ovo uporediva izolovana merenja, a ne tvrdnja o kompletnom ljudskom igranju sa Bandicam snimanjem.

| Slučaj | Prosek pre → posle, ms | p95 pre → posle, ms | Maksimum pre → posle, ms |
|---|---:|---:|---:|
| Zadar 15, puna formacija | 29,47 → **5,14** | 36,04 → **7,12** | 40,53 → **10,90** |
| Zadar 15, grupni efekti | 50,89 → **11,66** | 64,18 → **13,36** | 66,16 → **13,37** |
| Bosna 35, puna formacija | 11,10 → **8,27** | 13,44 → **10,48** | 14,04 → **11,48** |
| Bosna 35, grupni efekti | 39,57 → **6,84** | 44,51 → **9,54** | 44,64 → **9,60** |
| Ohrid 56, oba talasa | 4,23 → **4,95** | 7,20 → **8,42** | 8,71 → **11,24** |
| Ohrid 56, armor/death efekti | 19,66 → **5,00** | 22,56 → **6,76** | 24,14 → **7,25** |
| Srbija 96, mešovita formacija | 4,36 → **4,13** | 8,23 → **6,82** | 9,36 → **8,34** |
| Srbija 96, grupni efekti | 24,07 → **7,43** | 29,64 → **10,04** | 30,81 → **10,24** |
| Boss stress, 53 projektila | 5,16 → **5,11** | — → **6,52** | — → **8,03** |

Prosečan uncapped FPS u Zadar punoj sceni je **33,9 → 194,5**, a u izolovanom stress crtanju efekata **19,6 → 85,7**. Najniži pojedinačni ekvivalent FPS posle izmene je 91,8 za punu formaciju i 74,8 za izolovano crtanje efekata. To su rezultati QA scene sa isključenim VSync-om, ne tvrdnja da ekran prikazuje 194 FPS.

Izmeren je i **obračun svih ubistava + prvi kompletan nacrtani frejm**, kako callback vreme ne bi bilo sakriveno van render uzorka:

| Nivo | Pre → posle, ms |
|---|---:|
| Zadar 15 | 51,34 → **17,61** |
| Bosna 35 | 34,51 → **11,56** |
| Ohrid 56 | 18,60 → **7,29** |
| Srbija 96 | 27,48 → **8,15** |

Najekstremniji prvi Zadar death frejm i dalje prelazi **16,7 ms** za oko 0,9 ms. Stoga **nije proglašeno da je stabilnih 60 FPS garantovano u svim situacijama**. Ostali navedeni završni uzorci su ispod tog budžeta. Kraći raniji release par dao je 31,6 → 13,9 ms za Zadar efekte; ponovljene probe pokazuju varijacije opterećenja, pa tabela prikazuje poslednje sačuvane pune rezultate, bez biranja najboljeg FPS-a.

Kompletni proseci, minimalni FPS, maksimumi, p95, pojedinačni script troškovi, CPU render setup, peak brojevi neprijatelja/projektila/efekata/čvorova/objekata i aktivacioni brojači nalaze se u `build/spawn-intro-qa/release-before-profile.json`, `release-after-profile.json` i `final-comparison.json`. `count-parity.json` potvrđuje iste brojeve neprijatelja, projektila, efekata i dropova. Zadar slučaj ima 46 neprijatelja, 34 projektila, do 240 zapisa efekata i 44 dropa; ništa od toga nije smanjeno.

Korišćena je instrumentacija stvarnih funkcija i engine monitori. Dostupni RenderingServer API izlaže samo `get_frame_setup_time_cpu`; GPU Visual Profiler vreme nije bilo dostupno preko ovih alata. Sirovi engine physics monitor je zabeležen, ali coroutine/deferred QA scena u taj agregat uključuje i svoj rad, pa on nije predstavljen kao čisto vreme kolizione fizike. Igra koristi ručnu matematiku sudara, bez enemy PhysicsBody2D čvorova. Nije izmišljen precizan GPU/physics razrez koji nije izmeren.

## 3. Implementirane optimizacije

- Već postojeći atlas originalnih jellyfish/eel/lancer/siren crteža, ranije korišćen u BRIMSTONE misiji, sada se koristi i za iste obične tipove u kampanji. Animacioni fazni izbor ostaje aktivan svakog frejma.
- Novi `regular_tank_atlas.res` čuva **297 poza originalnog hrvatskog crab crteža**, sve važeće HP/shell raspone i devet subpixel claw položaja. Sprite izbor zavisi od stvarnog HP; izloženo jezgro i dalje pulsira uživo. Neočekivan HP/scale koristi originalnu proceduru. Stari armor algoritmi nisu menjani.
- Novi `combat_effect_atlas.res` i `cached_combat_art.gd` dele iste teksturne primitive za diskove, 65 fade/rim uzoraka, krhotine, ploče, varnice i multiplier simbol. Trajektorije, lifetime, boje, broj delova, cap i nagrade ostaju. Ne pravimo i triangulišemo iste male poligone svakog frejma.
- Smerovi generičkih krhotina računaju se jednom pri nastanku efekta, bez gameplay RNG-a. Srbija koristi isti cache za svoje sitne dissolve čestice; novi dizajni ostaju isti.
- Zadar puna formacija smanjuje draw pozive približno **827 → 120**, a najteži destruction slučaj **1429 → 307**. Novi stalni LevelIntro dodaje osam UI čvorova jednom, a ne pri svakom talasu.

**Nema pool-a neprijatelja, novih pojednostavljenih AI režima ili uklonjenih neprijatelja.** Nema promena HP, štete, weapon intervala, kill charge-a, reward obračuna, wave gustine ili formacija. GPU reuse odnosi se na nepromenljive slike/geometriju, pa ne može zadržati stari HP, signale ili kill-credit oznake. Dva nova kompresovana resursa zajedno zauzimaju oko **0,64 MiB na disku**, odnosno procenjenih **27,6 MiB RGBA tekstura** pre dodatnih backend troškova.

## 4. Novi LevelIntro i wave stanje

Jedan `level_intro.gd` komponent koristi **CenterContainer → PanelContainer → MarginContainer → VBoxContainer → Label**. Panel je tamnoplavi, poluprovidan, sa tankim cijan linijama, ujednačenim paddingom i blagim fade/scale ulazom/izlazom. City, LEVEL broj i opciono stvarni mission naslov imaju jasnu hijerarhiju. Širina i font se računaju iz raspoloživog sveta i dužine naziva; naslov nije poravnat fiksnim X pomerajem.

Banner je centriran unutar prostora ispod osnovnog HUD-a i ne menja kameru, svet ili poziciju broda. Provereni su svi postojeći nazivi gradova i `OPERATION BRIMSTONE`.

Vidljiva animacija traje **1,8 s**. Postojeći automatski prelaz nivoa i dalje ukupno traje **5,0 + 3,5 = 8,5 s** do prvog talasa; kraći banner koristi završnih 1,8 s tog intervala i nije dodat preko starog čekanja. Za direktan ulazak iz putovanja, Continue, Shop-a i F2 koristi se samo kratak 1,8-sekundni pre-wave intro, bez dodatnog 8,5-sekundnog čekanja.

`begin_level_transition()` odmah postavlja `waves_spawned=0` i novi `level_time=0`. HUD tada prikazuje **PREPARING**, a ne prethodni WAVE 2/2. Pre završetka introa nema neprijatelja; zatim ista autoritativna `start_level()` putanja pokreće tačno jedan prvi talas, od vremena 0, bez prosleđivanja viška delta vremena. Razmak sledećeg talasa ostaje 5 s.

Pozadina i dalje skroluje, dozvoljeno pucanje/kretanje i padajuće nagrade ostaju aktivni po postojećim pravilima. Pauza zamrzava intro; ponovni `_draw` ne restartuje animaciju. Guardian Shop/warning i radio dijalozi ostaju odvojeni. Podgorica koristi isti layout za svoje naslovne delove, uz nepromenjene postojeće chat delove. Level 100 state machine nije menjan.

## 5. QA i snimci

- **145 fokusiranih provera — 0 neuspeha:** 12→13, 13→14 i reprezentativni regionalni prelazi, wave reset, nepromenjeno automatsko vreme ulaska, pauza, skrol, bez prevremenog spawna, čuvanje lives/loadout/charge, Continue, F2 izolacija, Shop i boss upozorenje, svi city nazivi i stari/novi armor pragovi.
- **39 render/display provera — 0 neuspeha:** 720p, 1080p i portrait; Windowed, Borderless Fullscreen i Exclusive Fullscreen; centriranje, padding i očuvana world geometrija/resizable podrška.
- **MCP — 13 provera, 0 neuspeha**, bez script/runtime grešaka; zabeležena su postojeća upozorenja iz drugih modula/testova.
- **Srpski roster — 34.883 provere, 0 neuspeha:** formacije, sva četiri tipa, armor/death cleanup, nagrade i normal/debug paritet.
- **Weapon suite — 816 provera, 0 neuspeha. Level 100 — 424 provere, 0 neuspeha.**
- Glavna scena pokrenuta je fokusirano; nema script grešaka. Pri kratkom izlasku ostaje prethodno viđeno upozorenje o dve ObjectDB instance. CLI prijavljuje postojeći Windows root-certificate-store problem. Izolovani release QA template dodatno ne može da napravi shader-cache folder u svom ograničenom `user://`; cache je nedostupan u oba poređena prolaza. To nije proglašeno rešenim, niti je zbog njega pisan u stvarni korisnički profil.

Snimci u istoj logičkoj skali:

- Level 12: [PRE](../build/spawn-intro-qa/release-before-intro-12.png) / [POSLE](../build/spawn-intro-qa/release-after-intro-12.png)
- Level 14: [PRE](../build/spawn-intro-qa/release-before-intro-14.png) / [POSLE](../build/spawn-intro-qa/release-after-intro-14.png)
- [Kragujevac, 1080p](../build/spawn-intro-qa/intro-level-86-1920x1080.png)
- [Operation BRIMSTONE, 720p](../build/spawn-intro-qa/intro-level-51-1280x720.png)
- Puna Zadar formacija: [PRE](../build/spawn-intro-qa/release-before-dense-15.png) / [POSLE](../build/spawn-intro-qa/release-after-dense-15.png)
- Grupno uništenje: [PRE](../build/spawn-intro-qa/release-before-destruction-15.png) / [POSLE](../build/spawn-intro-qa/release-after-destruction-15.png)

Screenshot sam po sebi nije dokaz FPS-a; odgovarajući brojevi su u profilima i logovima.

## 6. Fajlovi i ograničenja

Produkcija: `main.gd`, novi `level_intro.gd`, `cached_combat_art.gd`, `regular_tank_atlas.res`, `combat_effect_atlas.res`; entry pozivi u `macedonia_flow.gd`, `serbia_flow.gd`, `debug_level_select.gd`; dve cache integracije čestica u `serbian_enemy_art.gd`.

Reproduktivni alati: `tools/bake_combat_atlases.gd`, `tools/bake_effect_atlas.gd`, `tools/pack_spawn_intro_qa.gd`. QA: `tests/spawn_intro_profile.gd/.tscn`, `spawn_intro_suite.gd`, `spawn_intro_test.gd`, `spawn_intro_visual.gd/.tscn`, `spawn_intro_mcp.tscn`; postojeći helper `tests/debug_campaign_parity_suite.gd` sada sačeka pravi intro pre poređenja combat stanja. Dokumentacija: README i ovaj izveštaj.

`project.godot`, `campaign_density.gd`, `serbia_combat.gd` i finalni encounter kod provereni su prema početnim kopijama i nisu menjani. Sve ranije lokalne izmene ostaju. Početne QA greške potpisa/tipova skripti ispravljene su pre završnih prolaza; sopstveni zaostali testni procesi su zaustavljeni. Postojeće korisnikove Godot instance nisu zatvarane. QA kopije, logovi, snimci i release measurement paketi ostaju u `build/spawn-intro-qa/`.

Ostaje ručni playtest sa Bandicamom i stvarnim dugim igranjem, naročito prvi frejm velikog lančanog uništenja, subjektivni izgled sitnih keširanih čestica i ručno prevlačenje ivice prozora. Izolovani test ne dokazuje stabilnih 60 FPS u svih 100 nivoa niti na svakom stanju Windows/GPU opterećenja. GPU vreme nije posebno izmereno. Ozbiljni ponovljivi 30+ ms troškovi ciljnih scena znatno su smanjeni; preostali izmereni first-death maksimum 17,61 ms je jasno zadržan kao ograničenje.
