# BRIMSTONE — vatreni polumesec iz pravca Podgorice

Korekcija završnice Levela 51, 5. novembar 2026. Godot 4.7.2. Lokalno, bez commita i pusha.

## Ponašanje i izgled

Na tačno 600 aktivnih sekundi razvoj dolazi do 100% i postojeći prelaz pokreće jedan polumesec. Početak se beleži iz stvarne pozicije broda: `(player_x, PLAYER_Y + 66)`. Brod u ovoj igri ima fiksnu gameplay Y koordinatu 840, a horizontalna pozicija pripada igraču. Naknadna pomeranja ne pomeraju već ispaljeni talas.

Mali početni luk je iza broda, pri dnu ekrana. Za 0,45 sekundi se glatko širi preko obe ivice igrališta. Zakrivljeni, nagore ispupčeni front zatim prelazi ceo ekran odozdo nagore; putanja ukupno traje 2,5 sekunde. Centar vodi, krila su niže. Četiri sloja crveno-narandžastog tela, zlatna vodeća ivica i 72 proceduralne iskre daju vatreni izgled. Nema kružne eksplozije, pravog horizontalnog fronta ni trenutnog bljeska preko ekrana.

Za crtanje i proveru prolaska koristi se ista parabolična kriva. Postojeći protivnici ostaju zamrznuti i eksplodiraju tek kada kriva dođe do njihovog centra, koristeći postojeće efekte uništenja. Obrada je ograničena na šest protivnika po frejmu. Nema kill/death reward poziva, novih score/Scrap nagrada, dropova ili charge kredita.

Neprijateljski projektili sada ostaju vidljivi i zamrznuti do prolaska krive kroz njih. Igrač je zaštićen nezavisno od toga. Survival redovi se gase pri inicijalizaciji; zamrznuti protivnici van ekrana obrađuju se uz odgovarajuću ivicu igrališta. Nijedan novi protivnik ne može ući iza fronta. Posle prolaska ostaje 0,7 sekundi za završetak efekata, zatim se nastavlja već postojeći razgovor.

Scientist i Captain oblačići, tooltip, eksplicitni T, svih 20 protivnika u jednoj formaciji, neograničeno trajanje trial efekta, trajni unlock, retry Shop, geografski povratak Podgorica → Velebit HQ, šest HQ replika i izbor gradova Severne Makedonije nisu menjani. Postojeća kamera, gameplay canvas 720×960 i njegovo skaliranje/margine ostaju isti. Nije dodata zasebna scena prelaza ili nova gameplay petlja.

## Testovi

- Svih **17 postojećih Godot paketa: 16.196 provera, 0 neuspeha**. Obuhvaćeni su kampanja do 71, save/load, retry Shop, oružja, oklop, uništenje, charge, geografija i makedonski gradovi.
- Prošireni `brimstone_ending_test.gd`: **3.537 provera, 0 neuspeha**. Ukupno headless **19.733 provere**.
- **6 Python testova pakovanja prolazi**. `git diff --check` prolazi.
- Godot MCP pokrenuo je `tests/brimstone_ending_visual.tscn`; renderovani scenario: **3.537 provera, 0 neuspeha**, **66 PNG snimaka**.
- Za svaku rezoluciju provereno je **10, 40 i 65 protivnika**, sa brodom uz levu ivicu, uz desnu ivicu i u sredini. Testovi proveravaju početak iza broda, širinu, neprijatelje/projektile uz ivice i van ekrana, odsustvo prerane smrti, uništavanje u toku prolaska, prazno igralište do 2,5 sekundi i nepromenjene score/Scrap/kills/charge vrednosti.
- Završnica posle talasa proverena je do trial pobede, geografskog povratka, HQ replika i mape. Ponovljena aktivacija ne resetuje talas.

## Izmerene performanse

Poslednji renderovani uzorak, prosečni FPS tokom talasa; intervali snimanja PNG-a isključeni iz sledeće tabele. Test instrumentacija ostaje uključena.

| Prozor | 10 protivnika | 40 protivnika | 65 protivnika | P95 frejm sa 65, ms | Najskuplji cleanup sa 65, ms |
|---|---:|---:|---:|---:|---:|
| 1280×720 | 61,8 | 59,6 | 51,5 | 29,47 | 0,991 |
| 1920×1080 | 61,1 | 61,0 | 57,1 | 23,60 | 1,026 |
| 720×1280 | 61,6 | 61,1 | 54,1 | 27,72 | 0,846 |

FPS je kratak lokalni uzorak sa ažuriranjem i renderovanjem; nije garancija stalnih 60 FPS niti benchmark cele kampanje. Stres skup namerno sadrži mnogo više oklopljenih protivnika nego normalan survival cap. Pri 65 protivnika ostaju sporiji frejmovi tokom njihovih postojećih efekata uništenja. Kratak uzorak i test instrumentacija mogu dati proseke malo iznad nominalnih 60 FPS. Dodatni puni test završnice, koji uključuje snimanje PNG-a, meri 50,0 / 54,0 / 54,5 FPS; taj podatak nije pomešan sa tabelom.

## Vizuelna provera i ograničenja

Pregledani su snimci početka, pune širine i sredine prolaska, uključujući brod uz obe ivice, 720p, 1080p i portrait. Na njima je vidljiv početak iza broda i luk iznad njega, sa živim protivnicima ispred krive i njihovim efektima uništenja iza nje. Margine prozora se ne nalaze u PNG-u viewport teksture; gameplay zadržava postojeći portrait raspored.

- [Početak iza broda](../build/brimstone-crescent-qa/crescent-origin-65-1280x720.png)
- [Prolazak kroz formaciju, 1080p](../build/brimstone-crescent-qa/crescent-mid-65-1920x1080.png)
- [Portrait](../build/brimstone-crescent-qa/crescent-mid-65-720x1280.png)
- [Sirovi FPS i renderovani rezultati](../build/brimstone-crescent-qa/visual-report.json)
- [Regresioni rezultati](../build/brimstone-crescent-qa/regression-report.json)

Efekat je proceduralni 2D prikaz sa slojevima boje, bez volumetrijskog dima ili dinamičkog osvetljenja. Kada je brod uz samu ivicu, van ekrana je odsečeno odgovarajuće krilo polumeseca; njegov izvor i dalje prati brod, a puna širina igre ostaje pokrivena. Kod izuzetno guste iste linije protivnika ograničenje od šest smrti po frejmu može prikazati mali zaostatak eksplozija iza krive. Svi protivnici moraju biti uklonjeni pre nastavka razgovora. Nije pravljen release export.

CLI Godot testovi ponavljaju sistemsku poruku `Failed to read the root certificate store`; svi regresioni procesi izlaze sa kodom 0, bez GDScript parse/runtime grešaka i bez neuspelih provera. Mrežne funkcije nisu deo ovog zadatka.

## Datoteke i bezbednost

Izmenjeno u ovoj korekciji:

- `combat_progression.gd`: izvor, kretanje, oblik, zajednički front, sekvencijalno uklanjanje projektila.
- `main.gd`: jedna privremena koordinata izvora talasa; save format nije menjan.
- `tests/brimstone_ending_suite.gd`: devet kombinacija broja protivnika/rezolucije, pozicije broda, snimci i FPS merenja.
- `README.md`, `docs/BRIMSTONE_ENDING.md`, ovaj izveštaj: dokumentacija korekcije.

Svi test profili i snimci su u ignorisanom `build/brimstone-crescent-qa/`; korisnički save fajlovi nisu korišćeni. `project.godot` pre i posle ima isti SHA-256: `242BAC03CD21B61C1F33B9E076A654FD259F3CDE9A2DA418B92B640E990AACE1`. Oba stasha, geografski podaci, podešavanja i ostale prethodne lokalne izmene ostali su očuvani. Nije izvršen commit ni push.
