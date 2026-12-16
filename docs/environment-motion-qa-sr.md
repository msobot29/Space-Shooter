# Environment Animation Pass — implementacija i QA

Implementiran je prvi zajednički sistem suptilnog kretanja okruženja. Postojeći terrain artwork i gameplay ostaju sačuvani. Nema commit-a ili push-a.

## Izmenjeni fajlovi

- `bosnia_art.gd`: u zajedničkom raster tile rendereru dodati maskirani tok vode, obalni talasi i novi lokalni dim/plamen; zamenjene stare neuslovljene centralne vodene linije.
- `destroyed_city.gd`: postojeći `burn()` delegira zajedničkom helperu sa istim izvorom; stari burn cache ostaje dostupan radi kompatibilnosti, ali se ne crta duplirano.
- `macedonia_scenery.gd`: oštećene zgrade pri keširanju beleže izvore; animacija koristi isti middle sloj. Stare near vodene linije Ohrida zamenjene su lokalnom lake maskom.
- `serbia_scenery.gd`: posebni keš izvora, regionalni efekti na oštećenim zgradama, rečni tragovi ispod mostova. Kragujevac nema dodatu izmišljenu vodu.
- `brimstone.gd`: postojeća Podgorica vodena linija zamenjena suptilnijim maskiranim tokom; lokalni požari koriste zajednički renderer preko postojećih damage poziva.

Novi: `environment_motion.gd`, `environment_motion_settings.gd`, `environment_motion_layouts.gd`, `assets/environment/motion-settings.tres`, `tests/environment_motion_qa.gd`, `tests/environment_motion_capture.gd`, `tests/environment_motion_live.gd`, `tests/environment_motion_live.tscn`, `tools/environment_motion_sheet.gd`, ovaj izveštaj i `docs/environment-motion-art-guide-sr.md`.

`main.gd` i `croatia_environment.gd` su identični početnom snapshotu ovog passa. U postojećim fajlovima menjane su samo environment draw/burn funkcije i keširanje vizuelnih podataka. Nisu menjani hitboxovi, damage, enemy ponašanje, wave/spawn, movement, progression, shop, save/load ili debug sistemi. Svi početni lokalni radovi i stash-evi su očuvani.

## Kako efekti rade

Voda koristi jeftine providne linije sa glatkim pojavljivanjem/nestajanjem. Lokalni drift je nezavisan od brzine pomeranja mape, ali koristi isti terrain origin i wrap, pa linije ostaju na vodi. Ručno pregledane raster maske izbegavaju mostove i olupine. Morska pena su kratki talasi samo na odabranim obalnim segmentima; kontinentalne reke imaju više toka, bez dodatne morske pene. Tuzli i Zagrebu nije dodata izmišljena centralna voda.

Dim koristi jednu deljenu meku radial GradientTexture2D teksturu 64×64, pripremljenu jednom. Po izvoru su početno četiri pseudo-čestice, sa tri varijante ritma/bočnog drifta i mekim alpha envelope-om na kraju loop-a. Plamen čine tri kratka poteza, mali lokalni odsjaj i blag flicker. Žar je početno jedna mala čestica uz izvor. Nema gustog globalnog pepela ni novog fog/shader prolaza preko gameplay-a.

Početni limiti izvora po tile-u su 2/2/3/2/4 za Hrvatsku/Bosnu/Podgoricu/Makedoniju/Srbiju. Srbija ima teži dim i vatru; Makedonija hladniju boju i niže intenzitete. Efekti pripadaju istom tile-u ili proceduralnoj zgradi, sa istim scroll-om, razmerom i transition alpha. Postojeći performance prekidač za animiranu destrukciju i novi regionalni/globalni prekidači su podržani. Efekti se crtaju u pozadini, pre playera, enemy-a, projektila i pickupova.

Za kasniji art pass: otvoriti `assets/environment/motion-settings.tres` u Inspector-u. Tu su boje, alpha, jačina, broj izvora, brzine i regionalni multiplikatori. UV položaji obale/vode izdvojeni su u `environment_motion_layouts.gd`. Detaljna tabela i uputstvo su u `environment-motion-art-guide-sr.md`.

## Provere

- `environment_motion_qa.gd`: **25.952 provere, PASS** u završnoj verziji sa dodatnim zabranama preko zadarskih čamaca i površinom Splita pomerenom iza molova. Globalni/regionalni/component prekidači, source budžeti, vodene zabrane kroz 240 faza, metadata zgrada za svih 20 makedonskih misija i četiri srpska grada. Dodatno potvrđeno da efekti ne troše gameplay RNG.
- `weapon_system_test.gd`: **816 provera, 0 neuspeha**.
- `bosnia_art_qa.gd`: **PASS** — postojeći oklop/stagger/cleanup, upozoreni boss talasi, teksture i enemy skale.
- Render capture: nivoi **3, 13, 18, 28, 38, 51, 53, 68, 74, 88**, po tri faze pre/posle. Pregledani Hrvatska i Bosna, Podgorica i srpski industrijski ambijent. Postojeći neprijatelji i projektili ostaju vidljivi na prigušenom terenu.
- MCP: aktivni glavni `_process` i stvarni draw na nivoima **3, 13, 28, 38, 51, 53, 68, 74, 88**, po pet sekundi, sa test imunitetom i isključenim save upisima. Prolaz završen i MCP proces zaustavljen.
- Završne provere prolaze bez parse/runtime grešaka. Prvobitna nova upozorenja o nazivu parametra i privremene parser/test greške ispravljene su tokom implementacije. Ostaju ranija integer-division/shadowing upozorenja u drugim modulima i postojeća CLI greška čitanja Windows certificate store-a. Zbog poslednje PowerShell proces može vratiti kod 1 i uz uspešne test poruke; konkretni PASS rezultati su u logovima.

## Performanse

Godot 4.7.2, Compatibility/OpenGL 3.3, **GTX 1050 Ti**. Pre/posle render test: medijane oko **16,65–16,67 ms**, bez vidljive trajne regresije. PNG snimanja tokom tog testa snižavaju Engine FPS brojač i nisu reprezentativan kontinuirani gameplay benchmark.

Zato je urađen poseban aktivni MCP prolaz. Za svaki nivo mereno je približno 90 frejmova sa novim efektima isključenim i 90 uključenim, posle kratkog zagrevanja; PNG snimanje je van tih intervala. Medijana sa efektima je **16,67 ms u svih devet scena**. P95 je **16,67 ms**, osim Splita **16,79 ms**; Split bez efekata imao je p95 **16,93 ms**. P95 CPU `_process` sa efektima iznosi **0,786–1,405 ms**. Izvor: `build/environment-motion-qa/mcp-live.json`.

Ovo podržava održanu kadencu oko 60 FPS u pregledanim scenama. VSync i kratki intervali ne mere maksimalni GPU throughput ili najgori višeminutni combat burst. Nema novih shader-a, GPU particles sistema, scene čvorova po čestici, gameplay RNG-a ili generisanja velikih tekstura po frejmu.

## Preview i ograničenja

`build/environment-motion-qa/` sadrži:

- `before-{city}-{020,060,099}.png` i `after-{city}-{020,060,099}.png`: 60 kontrolisanih render snimaka.
- `live-{level}.png`: devet snimaka aktivne igre.
- `regional-preview.png`: pregled pet regiona, pre gore / posle dole.
- `before.log`, `after.log`, `final-check.log`, regresione logove i `mcp-live.json`.
- Početne kopije pet menjanih runtime fajlova, kao i neizmenjenih `main.gd`/`croatia_environment.gd`, radi lokalnog poređenja.

Ovo je osnovni sistem za dalje umetničko podešavanje: površinske linije i dim su namerno diskretni, nisu fluid simulation ili ručno animirani spriteovi. Obalna pena pokriva odabrane segmente, ne celu geografsku obalu. Fotografija jednog frejma slabije pokazuje razliku od pokreta; tri vremenske faze i live preview služe za pregled ritma. Nije urađen dugotrajan stress test svih 100 nivoa ili fullscreen benchmark celog gameplay-a u ovom animation passu. Postojeći terrain i njegove art granice ostaju isti.

Normalni startup nije korišćen u QA scenama. Campaign/highscore/video upisi su zaobiđeni; igrački save podaci nisu prepisivani. Nema commit-a, push-a, pull-a, reset-a ili izmena stash-eva.
