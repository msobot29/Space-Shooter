# Level 51 — završnica BRIMSTONE

Izmenjeno 5. novembra 2026, lokalno, bez commita i pusha. Engine potvrđen preko Godot MCP: `4.7.2.stable.official.ed1daf0bf`.

## Stvarno ponašanje

Na tačno 600 aktivnih sekundi razvoj doseže 100%. Pause i debug meniji zaustavljaju vreme; ekran statusa ga ne zaustavlja. Nema vidljivog odbrojavanja.

Postojeći `complete_survival()` sada pokreće jednu vatrenu zavesu koja putuje sleva nadesno tokom 3,6 sekundi, uz 0,7 sekundi za završetak efekata. Protivnici ostaju zamrznuti dok ih front talasa ne dosegne. Uključeni su i protivnici van ekrana. Postojeće efekte uništenja pokrećemo za najviše šest protivnika po frejmu, bez pozivanja funkcija za kill, score, Scrap, charge ili drop nagrade. Projektili i zakazane survival grupe se uklanjaju; igrač je zaštićen.

Zatim postojeći renderer razgovornih oblačića prikazuje Scientist: “The weapon is ready!”, pa Captain: “We're coming to pick it up!”, svaku punih 4,5 sekundi. Tek zatim se prikazuje `PRESS T TO ACTIVATE BRIMSTONE`. Oružje nije trajno otključano u ovom trenutku.

T aktivira privremeni Level 1 efekat na izabranom primarnom oružju i u istom pozivu stvara svih 20 protivnika: pet kolona, četiri reda, iznad broda. Koriste se postojeći hrvatski i bosanski tipovi 0/2/3/5 i njihove normalne animacije, kretanje, reakcije na pogodak i sistem štete. Trial ne koristi survival burst scheduler. Efekat ne ističe dok svi ne poginu. R ostaje Shield.

Direktna i splash ubistva prolaze istom postojećom putanjom za obračun. Marker na protivniku sprečava dvostruko brojanje. Dvadeseto ubistvo završava borbu pre obrade preostalih neprijateljskih projektila u tom frejmu. Prikazuje se `OPERATION BRIMSTONE COMPLETE`, trajni Level 1 se prvi put snima jednom, a privremeni efekat i njegov charge se uklanjaju. Već otključana sposobnost i viši sačuvani nivoi ne dodeljuju se ponovo i ne snižavaju se.

Aktivni replay Levela 51 takođe prolazi novu završnicu. Učitavanje ranije završenog checkpointa ostaje direktno na completion ekranu. Postojeći Game Over → Retry Shop → nova cela proba od 20 protivnika ostaje; nema ponovnog survival čekanja nakon smrti u probi. Charge kapacitet ostaje internih 50 poena. HUD prikazuje procenat ili `T — BRIMSTONE READY`, bez sirovih vrednosti i bez cooldown tajmera. Standardna trajanja ostaju 4/8/12 sekundi, uz punjenje ubistvima.

N na completion ekranu koristi postojeći šestosekundni geografski povratak Podgorica → Velebit Resistance Base, 44,55° N / 15,15° E. Projekcija, ubrzanje, kamera, trag, usporavanje i HQ dijalog nisu duplicirani niti menjani. Svih šest traženih HQ replika već je postojalo. Level ostaje 51 do završetka razgovora; zatim se jednom otključavaju Tesla Resonator i Abyssal Prism i prikazuje izbor gradova Severne Makedonije. Enter zadržava postojeći replay izbor.

## QA prvobitne zavr?nice, pre korekcije polumeseca

- Svih 17 postojećih Godot paketa: **16.196 provera, 0 neuspeha**. Pokriveni su oružje, uništenje, oklop, save/load, retry Shop, survival, geografija, razvoj kampanje do Levela 71, četiri makedonska grada i debug izbor nivoa.
- Novi `brimstone_ending_test.gd`: **1.734 provere, 0 neuspeha**. Proverava tačan vremenski prag, jedinstven talas, granicu šest uništenja po frejmu, odsustvo nagrada, obe replike, čekanje na T, simultanu formaciju, neograničeno trajanje, tri istovremene splash smrti i ponovljen death credit, završetak tek nakon dvadesetog ubistva, charge HUD, povratak, HQ i otključavanje.
- Ukupno headless: **17.930 provera, 0 neuspeha**. Python pakovanje: **6 testova, svi prolaze**. `git diff --check` prolazi.
- Godot MCP pokrenuo je `brimstone_ending_visual.tscn`. Renderovani scenario ponavlja 1.734 provere bez neuspeha i generiše **42 PNG snimka** na prozorima 1280×720, 1920×1080 i 720×1280. Zadržano je postojeće skaliranje gameplay canvasa 720×960 sa marginama. Vizuelno pregledani talas, Scientist, tooltip, formacija, completion i READY HUD.

Poslednji renderovani uzorak talasa sa 65 protivnika:

| Prozor | Prosečan FPS | P95 frejm, ms | Najskuplji cleanup poziv, ms |
|---|---:|---:|---:|
| 1280×720 | 57,03 | 20,77 | 0,816 |
| 1920×1080 | 58,92 | 17,06 | 0,912 |
| 720×1280 | 59,22 | 17,73 | 0,954 |

FPS meri stvarne intervale renderovanih frejmova tokom kratkog talasa; uključuje i jedno snimanje PNG-a po rezoluciji. To nije dugotrajan benchmark cele kampanje niti garancija za drugi hardver. Poslednja dodatna provera tri splash smrti izvršena je headless; slike prikazuju istu produkcionu završnicu.

Godot pri CLI testovima prijavljuje sistemsku poruku `Failed to read the root certificate store`. Nema GDScript parse/runtime grešaka niti neuspelih testova; mrežne/TLS funkcije nisu deo ove provere. Release export nije pravljen. Zatvaranje igre pre nastanka trial checkpointa koristi postojeći survival restart model; nakon tooltipa Continue vraća celu probu, ne parcijalno stanje protivnika.

Svi test profili i izveštaji su u ignorisanom `build/brimstone-ending-qa/` i postojećim test direktorijumima. Korisničke kampanje nisu korišćene. SHA-256 za `project.godot` pre i posle ostao je `242BAC03CD21B61C1F33B9E076A654FD259F3CDE9A2DA418B92B640E990AACE1`. Oba Git stasha su očuvana.

## Izmenjene datoteke u ovom zadatku

- `main.gd`, `combat_progression.gd`: faze završnice, atomarna trial formacija, zaštita završnog pogotka, percentage HUD.
- `tests/brimstone_test.gd`, `tests/brimstone_skill_test.gd`, `tests/combat_charge_test.gd`, `tests/podgorica_intro_test.gd`, `tests/survival_retry_shop_test.gd`, `tests/survival_director_test.gd`: prilagođena očekivanja za novi prelaz.
- Nove: `tests/brimstone_ending_test.gd`, `tests/brimstone_ending_suite.gd`, `tests/brimstone_ending_visual.tscn`.
- `tools/build_playtest.py`: novi regresioni paket u postojećoj build proveri.
- `README.md`, ovaj izveštaj: aktuelno ponašanje i rezultati.

Prethodne lokalne izmene u ostalim datotekama su ostavljene zatečene. Geografski moduli, `macedonia.gd`, `macedonia_flow.gd` i `project.godot` nisu menjani u ovom zadatku.
