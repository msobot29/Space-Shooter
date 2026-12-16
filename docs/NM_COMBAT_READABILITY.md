# NM čitljivost borbe, debug BRIMSTONE i Plasma

Implementacija i provere: Godot 4.7.2, 5. novembar 2026.

## Uzrok i ispravka formacija

Prethodna mreža je proveravala centre i collision core, a ne celu animiranu siluetu i oscilaciju. Sedam kolona na razmaku 98 i šest redova na razmaku 78 u izvornom prostoru 720×960 nije moglo čitljivo da smesti dve istovremene grupe od po 20. Ray širine 98 sa ±10 horizontalnog kretanja već zauzima 118; prethodni razmak zato dopušta preklapanje.

Stvarne granice originalnih proceduralnih mesh-eva izmerene su preko svih 32 frejmova animacije:

| Jedinica | Renderovana širina × visina, native px | Rezervisana oscilacija |
|---|---:|---:|
| Abyssal Ray | 98 × 83,557 | ±10 × ±6 |
| Orichalc Sentinel | 90 × 76 | ±14 × ±8, uključujući hit recoil |
| Spiral Nautilus | 66 × 87,300 | ±10 × ±6 |
| Rift Serpent | 58 × 84 | ±10 × ±6 |

Novi raspored ima četiri kolone na razmaku 156 i tri zadnja reda na razmaku 164. Tenkovi imaju odvojena četiri prednja mesta na y=670 i horizontalni razmak 164. Zadnji redovi su na y=182/346/510. Frekvencije i oblici postojećih oscilacija, 2,7-sekundni ulazak, HP, armor break i paljba ostaju u istom sistemu.

| Mera sa celom siluetom i kretanjem | Pre, native | Posle, native | Posle na 720p (.75 scale) |
|---|---:|---:|---:|
| Horizontalni razmak, dva Ray-a | do −20 px | najmanje 38 px | najmanje 28,5 px |
| Vertikalni razmak između zadnjih redova, najgori par tipova | do −28,56 px | najmanje 57,44 px | najmanje 43,08 px |
| Razmak zadnjeg reda od tenkovske siluete | zavisi od stare popunjenosti | najmanje 52,44 px | najmanje 39,33 px |
| Tenkovska silueta do nosa broda | prethodna mreža bez ovakve provere | najmanje 90 px | najmanje 67,5 px |

Ovde 720p znači 1280×720 prozor sa očuvanim izvornim 720×960 igralištem. U 1080p i portrait prikazu geometrija ostaje ista, pravilno skalirana. Granice uključuju animaciju i kretanje, a ne fragmente eksplozije ili kozmetičke varnice.

**Nijedan dizajnirani neprijatelj nije obrisan.** Ohrid 56 i dalje ima dva logička talasa po 20, sa spawn događajima na početku i postojećem pragu od pet aktivnih sekundi. Svi ticket-i odmah pripadaju svom originalnom talasu u `enemies[]`. Istovremeno se primaju najviše 12 slabijih i četiri tenka; Ohridov početni prikaz zato ima 14 aktivnih i 26 čekajućih jedinica kada oba talasa postoje.

Kada se zadnji redovi podformacije očiste, ulazi naredna grupa iz istih talasa. Preživeli prednji tenkovi zadržavaju odvojena mesta. Nema zamenskih neprijatelja niti dodatnog `waves_spawned` događaja. Čekajuće jedinice su van arene, ne crtaju se, ne pucaju i ne mogu biti pogođene swept Plasma/Tesla/Prism putanjom. Zadržavaju se radi stvarnih smrti i ispravnog completion uslova. Ova organizacija namerno smanjuje istovremenu gužvu; ukupan broj, tipovi, statovi i campaign progresija ostaju očuvani.

Rift Serpent zadržava 171,6 px/s, 70°/s tokom 1,2 s i cap četiri kugle. Dodat je zajednički razmak od najmanje 0,3 s između planiranih homing lansiranja, uz postojeću najavu. Stres sa 20 Serpenata zaista lansira kugle i proverava cap i razmak; u zapisu su prva lansiranja na 0,317 / 0,650 / 0,983 / 1,317 s. Abyssal Ray i boss obrasci nisu menjani.

## Zašto je BRIMSTONE nedostajao

F2 je simulirao završenu NM priču i eksperimentalna oružja, ali je nezavisno od toga bezuslovno postavljao `brimstone_unlocked=false` kad opcija za test unlock nije bila uključena. To je bio pogrešan prerequisite, a HUD je ispravno sledio zaključanu ownership zastavicu. Nije bio problem u T input-u ili crtanju bara.

Sada F2 za 52–71 podrazumevano daje **privremeni Level 1 sa 0% charge-a**, odnosno zadržava viši stvarno zarađeni tier. Stvarno zarađena ownership ostaje dostupna i pri debug poseti ranijem regionu. Podrazumevana privremena NM ownership se ne prenosi kao stvarno zarađena veština u originalni profil.

- **BRIMSTONE READY (TEST)**: postojeća eksplicitna test dozvola, početnih 100%.
- **DISABLE BRIMSTONE (TEST)**: jedina eksplicitna opcija koja uklanja ownership za ovaj test; međusobno isključiva sa READY.
- U originalnom, nezasluženom pre-Level-51 profilu i dalje je zaključan. Normalni unlock, save/load i migracija nisu menjani: stari eksplicitno završeni `brimstone_complete` checkpoint/sačuvana ownership prelaze u L1, a sam proizvoljan broj nivoa ne poklanja unlock realnom save-u.

Postojeći in-memory snapshot i oba persistence guard-a ostaju autoritet izolacije. Vraćanje iz debug-a vraća originalni profil. Charge se dobija kroz postojeći jedinstveni kill-credit put, prikazuje se samo 0–100%, T zahteva punjenje, a R ostaje Shield. Trajanja 4/8/12 s, damage/splash, posebni infinite Level 51 trial i odsustvo vremenskog cooldown-a nisu menjani.

Ohrid 56 samostalno počinje na 0%; njegova 40 regularna neprijatelja daju 44 charge kredita sa dva tenka. To je namerno manje od postojeće interne pune vrednosti 50, koja nije menjana. Za neposredan T test postoji READY opcija. Punjenje i T u samom 56 dodatno su provereni stvarnim tokom 55→56, koji nosi ranije pošteno zarađen charge. Ne postoji lažno punjenje po vremenu.

Pravi lokalni campaign save pregledan je samo za čitanje: version 1, Level 1, `brimstone_unlocked=false`. Njegovo zaključano stanje je ispravno i nije prepisano.

## Stvarni Plasma tajmer i DPS

Pre izmene je interval bio `max(0.12, 0.34-rate*0.05)/0.4`, pa je osnovni interval bio **0,85 s**, a ne 0,40 s. Sada je delilac 0,8: interval je tačno prepolovljen. Plasma postaje automatska dok se FIRE drži; Arc i ostala oružja zadržavaju sopstveni cadence/trigger.

| ROF | Stari interval s | Novi interval s | Stara maksimalna kadenca hitaca/s | Nova kadenca hitaca/s | Novi držani FIRE, 10 s na 60 FPS |
|---|---:|---:|---:|---:|---:|
| 0 | 0,850 | 0,425 | 1,176 | 2,353 | 24 |
| 1 | 0,725 | 0,3625 | 1,379 | 2,759 | — |
| 2 | 0,600 | 0,300 | 1,667 | 3,333 | 34 |
| 3 | 0,475 | 0,2375 | 2,105 | 4,211 | — |
| 4 | 0,350 | 0,175 | 2,857 | 5,714 | 58 |

Šteta ostaje **21,6**, boss damage **21,6**, armor damage **3**, brzina **4059 px/s**. Sa BRIMSTONE direktan pogodak ostaje **37,8**, uz postojeći death splash. Nominalni direktni DPS je udvostručen: na ROF 0 sa **25,41 na 50,82**, na ROF 2 sa 36 na 72, na ROF 4 sa 61,71 na 123,43. Nema skrivene nerf izmene štete.

Merenje 10 s koristi [0,10), sa prvim hicem na nuli. Zato početni kratki prozor daje 2,4 / 3,4 / 5,8 opaženih hitaca/s; to nisu nove trajne kadence. Na 30 FPS ROF 4 daje 57 umesto 58 jer poslednji granični hitac pada izvan prozora; 60/144/240 FPS daju 58. Drugi nivoi daju 24 i 34 na svim testiranim FPS vrednostima.

Stari input blok je u izolovanom istorijskom QA replay-u pri držanju FIRE davao samo **jedan** hitac za 10 s, na sva tri ROF nivoa, jer nije bio automatski. [Stari/novi replay](../build/nm-readability-qa/plasma-before-after.json), [trenutni puni FPS/ROF podaci](../build/nm-readability-qa/headless-report.json). Istorijski fixture je samo u ignorisanom `build/` direktorijumu i ne koristi se u igri.

Tokom neprekinutog držanja zadržava se samo normalni sub-frame overshoot tajmera; dugačak frejm, otpuštanje i cap zastoj ne stvaraju catch-up volley. Najviše jedan novi hitac nastaje u update-u. Postojeći 5+Extra Bullets cap i swept najbliži pogodak ostaju. Izmereni maksimum pri brzoj prirodnoj paljbi je dva živa Plasma projektila. Weapon status readout sada prikazuje stvarnu Plasma kadencu.

## Stvarne provere

- 24 Godot regresione grupe: **185.205 provera, 0 neuspeha** u završnim rezultatima; obuhvaćeni su 71-level campaign, save/load, fleksibilne rute, Skopje Shop, miniboss/Guardian, Level 51 finale i retry.
- Novi headless skup: **4.052 provere, 0 neuspeha**. Provereni su animirani mesh bounds, sve aktivne motion envelope, jedinstveni slotovi, tank frontline, sve četiri NM wave grupe, ukupan broj i smrt svakog queued neprijatelja tačno jednom, bez dodatnih talasa.
- Normalna i F2 inicijalizacija posle dva talasa daju iste enemy rečnike i ponašanje. Grafički je dodat i normalni Continue iz izolovanog earned-BRIMSTONE checkpoint-a.
- Stvarni input/projektili prolaze **55→56→Bronze Warden→reward cleanup→Shop→city map→travel→57**, uz charge iz kill-ova i T aktivaciju. Bez God Mode damage bypass-a; brod u autopilot testu ima zaštitu da bi se progression mogao proveriti.
- Početnih 0%, legitimate credit, READY, T, nezavisni R, 4-sekundni L1 kraj bez cooldown-a, eksplicitni disable, vraćanje originalnog zaključanog profila, earned tier 3 save/load i smrt su provereni. Postojeće provere L2/L3 i infinite trial-a prolaze.
- Plasma držanje/remap FIRE testirano je deset sekundi na ROF 0/2/4 pri 30/60/144/240 FPS. Provereni su release, cap i dugački frejm bez burst-a. Postojeće swept collision/damage/BRIMSTONE provere i ostala primarna oružja prolaze.
- Godot MCP potvrđuje 4.7.2 i izvršava grafičku QA scenu. PNG-ovi su stvarno otvoreni i pregledani za sve četiri grada, charge bar, T aktivaciju, dva različita Plasma hica i tenkove ispred ostatka formacije.
- Šest Python build/save-harness testova prolazi; `git diff --check` nema whitespace greške.

[Završni regresioni rezultati](../build/nm-readability-qa/final-regressions.json). Raniji neuspešni pokušaji ostaju u lokalnom QA direktorijumu. Stara provera jedinstvenosti 40 istovremenih on-screen slotova prilagođena je eksplicitnom čekanju bez slota; nova provera i dalje zahteva jedinstvene aktivne slotove i sve smrti/ukupne brojeve.

## Snimci i performanse

Sve varijante su u `build/nm-readability-qa/`, u stvarnim 1280×720, 1920×1080 i 720×1280 rezolucijama. Prateći JSON fajlovi sadrže stvarne pozicije, čekanje, wave brojač, charge i projektile.

| Sadržaj | Primer |
|---|---|
| Ohrid 56 Wave 2, BRIMSTONE 0% i prednji tenkovi | [720p PNG](../build/nm-readability-qa/level56-wave2-1280x720.png) |
| Normalni Continue za isti talas | [720p PNG](../build/nm-readability-qa/normal56-wave2-1280x720.png) |
| Pošteno napunjen BRIMSTONE 40% | [1080p PNG](../build/nm-readability-qa/ohrid56-brimstone-charge-1920x1080.png) |
| BRIMSTONE aktiviran sa T u Level 56 | [720p PNG](../build/nm-readability-qa/ohrid56-brimstone-active-1280x720.png) |
| Dva odvojena brza Plasma projektila | [Portrait PNG](../build/nm-readability-qa/plasma-distinct-shots-720x1280.png) |
| Bitola 61 | [720p PNG](../build/nm-readability-qa/level61-wave2-1280x720.png) |
| Prilep 66 | [1080p PNG](../build/nm-readability-qa/level66-wave2-1920x1080.png) |
| Skopje 70, četiri prednja tenka | [Portrait PNG](../build/nm-readability-qa/level70-wave2-720x1280.png) |
| F2 READY / DISABLE opcije | [720p PNG](../build/nm-readability-qa/f2-default-options-1280x720.png) |

Stres koristi fiksne QA populacije 10/40/65 živih neprijatelja, held Plasma FIRE i homing kroz stvarni gameplay update tokom 120 frejmova po rezoluciji. Ovaj veštački gust stres ne povećava campaign spawn gustinu. [Izvorni FPS/p95 podaci i grafičke provere](../build/nm-readability-qa/visual-report.json).

Završni grafički prolaz: **8.117 provera, 0 neuspeha**. Normalni Continue i F2 daju iste žive wave2 jedinice u sve tri rezolucije.

| Rezolucija | 10 neprijatelja FPS / p95 ms | 40 neprijatelja FPS / p95 ms | 65 neprijatelja FPS / p95 ms |
|---|---|---|---|
| 1280×720 | 61,59 / 17,495 | 61,04 / 17,582 | 60,91 / 17,581 |
| 1920×1080 | 61,31 / 17,417 | 60,88 / 17,656 | 60,94 / 17,534 |
| 720×1280 | 61,56 / 17,389 | 60,91 / 17,440 | 60,89 / 17,565 |

Ograničenja: nema ručne procene osećaja težine niti dugotrajnog benchmark-a na više računara. Istovremeni pritisak je namerno drugačiji zbog čitljivih podformacija. FPS je kratak VSync test na GTX 1050 Ti/OpenGL compatibility, ne maksimalni throughput. Headless Godot i dalje prijavljuje čitanje Windows root certificate store-a; testovi ne koriste mrežu i prolaze. Pojedina postojeća debugger integer-division upozorenja nisu vezana za novu borbu.

## Izmenjeni fajlovi i zaštita projekta

- `main.gd`: Plasma hold/cadence/readout; admission update; zaštita queued jedinica od projektila/crtanja.
- `macedonia_combat.gd`: silhouette-sized slotovi i isti-wave admission, Tesla queue guard, razmak homing lansiranja.
- `macedonia.gd`: čekajuće jedinice ne ulaze u movement animator dok ne budu primljene.
- `debug_level_select.gd`: podrazumevana NM prerequisite ownership, eksplicitni READY/DISABLE i očuvanje stvarno earned tier-a.
- Novi `tests/nm_readability_suite.gd`, `tests/nm_readability_test.gd`, `tests/nm_readability_visual.tscn`.
- Usklađeni `tests/weapon_system_test.gd`, `tests/combat_improvements_suite.gd`, `tests/macedonia_cities_test.gd`.
- `tools/build_playtest.py`, `tests/test_build_playtest.py`, `README.md`, ovaj izveštaj.

Pravi `.cfg` save/settings/high-score fajlovi su hash-ovani pre i posle testiranja: **nepromenjeni**. Izolovani QA profili ostaju pod `build/nm-readability-qa/`. Oba Git stash-a ostaju sa istim imenima i redosledom. `project.godot` pre/posle SHA256: `242BAC03CD21B61C1F33B9E076A654FD259F3CDE9A2DA418B92B640E990AACE1`. Nema reset-a, commit-a, push-a niti release/export build-a. Raniji lokalni rad, mape, Velebit, dijalozi i boss dizajni nisu menjani.

Pokretanje: `godot --headless --path . --script res://tests/nm_readability_test.gd`; grafika: `godot --path . res://tests/nm_readability_visual.tscn`.
