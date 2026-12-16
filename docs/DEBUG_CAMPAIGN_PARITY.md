# F2 Debug Level Select — isti tok kampanje

Godot 4.7.2, 5. novembar 2026.

## Potvrđeni uzroci

F2 nije imao poseban spawner: `launch()` je već pozivao `start_level()`, a `_process()` je koristio normalni raspoređivač. U reprodukciji pre izmene **nije potvrđeno stvarno preskakanje spawn događaja** na Level 55. Normalni i debug početak stvarali su 18 neprijatelja na t=0 i još 18 na t≈5 s. To je zabeleženo pre izmene u [baseline.json](../build/debug-parity-qa/baseline.json).

Potvrđena greška koja je kvarila izgled talasa nalazila se u zajedničkom `macedonia_combat.gd`: `start = target - Vector2(0,8)`. Svih 18 jedinica odmah je bilo u vidljivom delu ekrana, gotovo na odredištu, iako je animator i dalje računao ulazak od 2,7 s. Negativna starost po indeksu nije skrivala jedinice; zadržavala ih je na toj već vidljivoj početnoj poziciji. Problem je pogađao i kampanju i F2. Test sada izričito poredi događaje, broj, vrste i žive jedinice u oba režima.

Otklonjene su i odvojene greške F2 inicijalizacije:

- Baseline opreme nije uključivao Arc/Plasma/NM primary. Poseta Hrvatskoj gasila je napredna oružja, pa povratak na NM nije vraćao izabranu test opremu. NM primary i prerequisite zastavice mogli su ostati iz prethodnog test regiona.
- F2 je koristio ranije keširan redosled gradova i posle prirodnog izbora drugog grada u debug kampanji. Sada prednost ima trenutni važeći prefiks rute; nepotpun ostatak popunjava se planiranom rutom. Neispravan prefiks dobija validan lokalni fallback, bez izmene realnog profila. Prihvaćeni legacy bosanski redosledi ostaju podržani.
- Obavezni Skopje Shop otvarao se pre zajedničkog resetovanja misije. Ulazak iz Game Over-a mogao je ostaviti score-name UI i tajmere stare misije. Reset i priprema sada prethode odluci o Shop-u, pre bilo kog spawn-a.
- F2 je bezuslovno postavljao `fire_held=true`, različito od normalnog početka. Sada se potiskuje samo input koji je zaista i dalje pritisnut pri zatvaranju selektora.

Snimak igrača nije priložen ovom zadatku, pa pojedinačni kadrovi originalnog Ohrid snimka nisu mogli biti pregledani. Nije dodat izmišljeni „debug spawner fix” za preskakanje koje zapis nije pokazao.

## Zajednička inicijalizacija i talasi

Debug podešava samo odabrani nivo, važeći privremeni redosled gradova/prerequisite zastavice i izabranu test opremu. Zatim poziva postojeći `start_level()`. Normalni Continue, automatski sledeći nivo, Shop izlaz i retry koriste isti initializer i isti `_process()`.

`start_level()` resetuje stare borbene faze, brojače, projectile/effect nizove, boss stanje, FIRE i mission tajmere, uz očuvanje postojećeg falling-reward pravila. Tek zatim otvara obavezni Shop ili započinje regularne talase/boss intro. Skopje 67–71 i dalje dobija jedan Shop pre svakog nivoa, a Guardian 71 nema regularne talase ni drugi pre-boss Shop.

Normalne NM formacije sada kreću 800 px iznad svojih odredišta. Zajednički pomak i isti početni age čuvaju međusobni razmak i prednju liniju tenkova tokom ulaska od 2,7 s. Slabije jedinice zauzimaju donje slobodne redove pre gornjih, tako da naredni talas dolazi iza ranije zauzetih slabijih redova. Konačne trake, broj, pool tipova, sentinel cap, HP, armor break i ponašanje posle ulaska ostaju u postojećem sistemu. Nije povećavana gustina radi prikrivanja problema.

Raspoređivač i dalje stvara prvi talas na početku i drugi po postojećem pragu od pet aktivnih sekundi, bez čekanja na uništenje prvog. To je postojeće dizajnirano pravilo, isto u oba režima. Boss čeka završetak regularnih talasa, reward cleanup, pre-boss Shop i intro kao ranije. Rift Serpent homing i gradski boss obrasci nisu zamenjeni.

Pozadina i dalje koristi postojeći nezavisni `scenery_time`. Nije dodat reset pozadine niti drugi scroll sistem. Automatski intermission/title/reward/Shop koraci nastavljaju skrol; P/ESC i F2/F4 meniji zadržavaju namernu pauzu.

## Kompaktno poređenje Level 55

Normalni slučaj koristi stvarni `continue_campaign()` iz validnog izolovanog `nm_playing` checkpoint-a. Debug slučaj koristi F2, izbor 55 i ENTER. Oprema, početni profil i QA RNG seed su isti. Oba zatim prolaze kroz stvarni `_process()`, Input FIRE/A/D, projektilske kolizije, smrti, pickup-e i automatski prelaz; nisu ručno čišćeni neprijatelji niti pozivan completion.

| Događaj | Normalno | F2 debug |
|---|---:|---:|
| Level 55, prvi talas | 0,000 s / 18 | 0,000 s / 18 |
| Level 55, drugi talas | 5,017 s / 18 | 5,017 s / 18 |
| Vidljivi neprijatelji baš pri kreiranju talasa | 0 | 0 |
| Prirodni završetak 55 u testu | 34,450 s | 34,450 s |
| Intermission + banner | 8,500 s | 8,500 s |
| Level 56 počinje od početka testa | 42,950 s | 42,950 s |
| Level 56, prvi talas | 0,000 s / 20 | 0,000 s / 20 |
| Level 56, drugi talas | 5,017 s / 20 | 5,017 s / 20 |

Prag drugog talasa je i dalje 5,0 s; 5,017 s je opaženi frejm pri koraku 1/60 s zbog postojećeg floating-point poređenja. Nije uvedena nova odgoda. **Ceo zabeleženi trag oba igranja je jednak**, uključujući vrste jedinica i promene faza. Trajanje završetka zavisi od pilotiranja, opreme i pickup-a; 34,45 s nije nova dužina misije.

[Pun normal/debug zapis](../build/debug-parity-qa/level55-comparison.json).

## Ostale stvarne simulacije i regresije

- Svih 71 početaka: poređenje zajedničkog stanja, aktivnog grada/rute, spawna, boss pending-a, brojača, tajmera i opreme, uključujući izlaz iz Skopje pre-level Shop-a.
- Debug 54→55, 55→56, 60→61, 66→67, 70→71; Hrvatska 4→5 i 5→6, Bosna 29→30 i 30→31. Koriste stvarno oružje/input; nisu preskočene smrti neprijatelja, boss HP ili reward faze. Za dodatne continuation slučajeve eksplicitno je uključen postojeći F2 Max Upgrades; God Mode je isključen. Test brod ima invulnerability da se putanje mogu proveriti bez prekidanja zbog smrti.
- **60→61:** po podrazumevanoj ruti Bitola prelazi sa četvrte misije na svoju miniboss misiju; boss se ne ubacuje na 60.
- **66→67:** Prilep regularni talasi → pre-boss reward wait/Shop → Rift Devourer → reward prozor → post-city Shop → city map → Skopje putovanje → jedan pre-level Shop za 67 → talas.
- **70→71:** završetak 70 → intermission/banner → jedan Shop za 71 → Guardian intro → Orichalc Sovereign. Nema regularne wave grupe u 71. Puni boss HP/štitovi sa svim oružjima dodatno su pokriveni postojećim NM regresijama.
- Shop ulazi u zapisanim nastavcima imaju **0 falling rewards**. Postojeći 4-sekundni clear wait i 8-sekundni boss reward prozor nisu menjani.
- Pauza ne menja mission/scenery tajmere niti pozicije; nastavak koristi samo aktivno vreme. Bez pucanja sva 36 neprijatelja ostaju živa, nema trećeg talasa niti preranog completion-a.
- Smrt preko stvarnog `take_damage()` i retry na 51/55/67: Game Over ostaje, restart kreće od nule, a izolovani debug checkpoint ne menja originalni fajl. Za 51 ostaje Retry Shop.
- Level 51 normal/debug survival direktori daju jednako stanje posle 12 aktivnih sekundi. Postojeće BRIMSTONE development/finale/trial/return/retry regresije prolaze, uključujući F6/F7/F8 i sve HQ tranzicije.
- Fleksibilni gradski redosledi, korumpirani lokalni fallback i legacy Bosnia, F4 oprema preko promene regiona, vraćanje snapshot-a i zaštita save/settings/high-score upisa pokriveni su testovima.

[Continuation zapisi](../build/debug-parity-qa/continuations.json), [headless rezultat](../build/debug-parity-qa/headless-report.json), [završne regresije](../build/debug-parity-qa/final-regressions.json).

Pokrenute su **23 Godot regresione grupe: 642.673 provere, 0 neuspeha** u završnim rezultatima. Novi headless parity skup ima 1.118 provera. Šest Python build/save-harness testova takođe prolazi. Raniji neuspeli pokušaji ostaju u QA direktorijumu; `final-regressions.json` povezuje završne rezultate ponovljenih pogođenih grupa.

## Grafička provera i performanse

Godot MCP potvrđuje 4.7.2 i pokreće `tests/debug_campaign_parity_visual.tscn`. U grafičkom delu obe varijante zaista izvršavaju 391 gameplay frejm, sa odvojenim snimcima pre ulaska, tokom ulaska, posle formiranja i pri dolasku drugog talasa. Porede se i živi enemy rečnici u svim snimljenim frejmovima, ne samo brojač talasa.

Prikaz koristi izvorni 720×960 playfield sa očuvanim odnosom stranica. PNG-ovi imaju stvarne dimenzije 1280×720, 1920×1080 i 720×1280. Svaki PNG ima i prateći JSON sa stvarnim jedinicama, pozicijama, HP-om i mission time-om. `project.godot` nije menjan.

| Primer | Normalno | F2 |
|---|---|---|
| 720p, ulazak | [PNG](../build/debug-parity-qa/normal-55-f059-1280x720.png) | [PNG](../build/debug-parity-qa/debug-55-f059-1280x720.png) |
| 1080p, drugi talas | [PNG](../build/debug-parity-qa/normal-55-f389-1920x1080.png) | [PNG](../build/debug-parity-qa/debug-55-f389-1920x1080.png) |
| Portrait, formacija | [PNG](../build/debug-parity-qa/normal-55-f161-720x1280.png) | [PNG](../build/debug-parity-qa/debug-55-f161-720x1280.png) |

Stres dodatno renderuje fiksne QA populacije 10/40/65 kroz stvarni gameplay update tokom 120 frejmova po rezoluciji. To ne menja produkcijsku gustinu. [FPS/p95 i grafički rezultati](../build/debug-parity-qa/visual-report.json).

Završni grafički prolaz: **1.130 provera, 0 neuspeha**, uključujući jednakost živih jedinica u svim snimljenim normal/debug frejmovima.

| Rezolucija | 10 neprijatelja FPS / p95 ms | 40 neprijatelja FPS / p95 ms | 65 neprijatelja FPS / p95 ms |
|---|---|---|---|
| 1280×720 | 60,81 / 16,779 | 60,49 / 16,760 | 60,53 / 16,732 |
| 1920×1080 | 60,52 / 16,818 | 60,50 / 16,779 | 60,72 / 16,759 |
| 720×1280 | 60,58 / 16,737 | 60,46 / 16,751 | 60,65 / 16,789 |

Ograničenja: automatizovani pilot nije subjektivna igračka procena; nije pregledan originalni korisnikov video. Stres je kratak, sa VSync-om, na GTX 1050 Ti/OpenGL compatibility, a ne maksimalni FPS ili dugotrajni test na više računara. Headless Godot prijavljuje čitanje Windows root certificate store-a, bez neuspeha testova. MCP debugger ispisuje postojeća integer-division upozorenja; nema potvrđene nove runtime greške u završenim testovima.

## Izmenjeni fajlovi i bezbednost

- `debug_level_select.gd`: privremeni prerequisites/rute, baseline primary/F4 opcije, stvarno FIRE stanje.
- `main.gd`: zajednički reset pre Skopje Shop gate-a; pamćenje eksplicitnog F4 primary izbora.
- `macedonia_combat.gd`: pravi koordinisani ulazak i izbor slobodnih redova za uzastopne talase.
- Novi `tests/debug_campaign_parity_suite.gd`, `tests/debug_campaign_parity_test.gd`, `tests/debug_campaign_parity_visual.tscn`.
- `tests/combat_improvements_suite.gd`: očekivanje vertikalnog ulaska umesto početnog on-screen položaja.
- `tools/build_playtest.py`, `tests/test_build_playtest.py`: novi regresioni skup u postojećem build harness-u.
- `README.md` i ovaj izveštaj.

Debug zadržava postojeći in-memory snapshot i nezavisni session guard za save/settings/high-score upis. Normalni QA slučaj piše samo u jedinstven profil pod `build/debug-parity-qa/`; debug slučaj se poredi sa bajtovima originalnog izolovanog checkpoint-a. Nije rađen release/export, reset, commit ili push. Pravi save nije prepisivan. Oba Git stash-a su ostala na mestu. SHA256 `project.godot` pre i posle: `242BAC03CD21B61C1F33B9E076A654FD259F3CDE9A2DA418B92B640E990AACE1`.

Pokretanje: `godot --headless --path . --script res://tests/debug_campaign_parity_test.gd`; grafika: `godot --path . res://tests/debug_campaign_parity_visual.tscn`.
