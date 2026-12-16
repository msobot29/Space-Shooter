# Podgorica — finalni art, Level 51

## Uzrok i popravka

`brimstone.gd::draw_background` je još crtao stare poligonalne planine, pravougaone kuće, reku i linijski most. Pored toga, Level 51 jeste pripadao `in_bosnia()` grani, ali finalni bosanski rendereri imali su opseg 26–50. Neprijatelji 51. nivoa zato su završavali u starim rezervnim rendererima. Problem je postojao i posle normalnog dolaska i posle F2 izbora.

Level 51 sada rano bira `podgorica_art.gd` za celo igralište i svih šest postojećih neprijateljskih tipova. Normalni dolazak i povratni let koriste isti renderer preko `brimstone.gd` omotača. Ostali regioni zadržavaju svoje postojeće grane.

## Završeni asseti

- Originalna raster ilustracija 1024×1536: razoreni savremeni grad, kanjon Morače, Millennium Bridge, oštećeni putevi, vozila i lokalni požari, sumrak i okupacione strukture. Nije gameplay screenshot. Izvorni prompt i poreklo su u `assets/podgorica/provenance.json`.
- Most ima prepoznatljivi kosi pilon i asimetrične zatege; geografski orijentir proveren prema [projektantu mosta](https://www.ponting.si/en/projects/millennium-bridge-40.html). Ilustracija je umetnička interpretacija, a ne geodetska rekonstrukcija grada.
- Offline pripremljena vertikalno ponovljiva tekstura, mipmape i maska vode. Strujanje je ograničeno na masku: ne prelazi preko kopna i mosta.
- Meduza, rak i jegulja koriste detaljne odobrene hrvatske slike Rijeka/Split/Osijek, prilagođene isključivo Levelu 51. Kokpit/pilot slojevi nisu kopirani. Svaki atlas ima 16 poza; rak ima devet oklopnih stanja. Stari atlasi korišćeni su samo za merenje postojećeg vidljivog otiska i očuvanje poravnanja, ne kao završna slika.
- Lancer, Coral Colossus i Siren koriste odobreni bosanski raster atlas. Postojeće odvajanje oklopa i efekti uništenja ostaju aktivni. Odvojene Colossus ploče sada takođe koriste finalni materijal u Levelu 51.

## Opsada i podešavanje

Otvoriti `assets/podgorica/visual-settings.tres` u Inspectoru. `podgorica_art_settings.gd` definiše izložene vrednosti:

| Parametar | Namena |
|---|---|
| `dusk_tint`, `siege_tint`, `siege_grading` | Početno i završno toniranje, jačina promene |
| `smoke_intensity`, `fire_intensity` | Dim i lokalni požari |
| `current_intensity` | Kretanje površine Morače |
| `ember_intensity`, `ash_intensity`, `haze_intensity` | Žar, pepeo i atmosferska izmaglica |
| `fire_anchors` | Normalizovane koordinate stvarnih požarišta u teksturi |
| `fire_thresholds` | Procenat istraživanja za postepeno uključivanje požarišta |

0–25%: dva lokalna izvora vatre i dim. 25–50%: dodatna požarišta i gušći dim. 50–75%: jača vatra, žar i izmaglica. 75–100%: završno požarište i toplije narandžasto osvetljenje. Prelazi su postepeni, bez skokova na granici kvartala. Atmosfera se crta iza broda, neprijatelja i projektila; broj efekata je ograničen. Procenat se samo čita iz postojećeg istraživanja.

Za zamenu ilustracije sačuvati novu sliku kao `assets/podgorica/podgorica-source.png`, zadržati kompoziciju požarišta ili podesiti sidra, pa pokrenuti:

```text
godot --headless --path . --script tools/bake_podgorica_art.gd
```

Za ponovnu pripremu hrvatskih stvorenja posle izmene izvornih slika:

```text
godot --headless --path . --script tools/bake_podgorica_creatures.gd
```

Teksture se pripremaju offline i ponovo koriste. Runtime ne generiše slike po frejmu. Jedna mala deljena gradijentna tekstura priprema se jednom za dim i svetlost. Zamena ilustracije zahteva ponovnu vizuelnu proveru maske i spoja.

## Provere i dokazi

Rezultati su u `build/podgorica-final-art-qa/`:

- `standalone-results.json`: 65 provera, 0 neuspeha; isti rezultat kroz Godot MCP (`mcp-debug.json`). Nema novih GDScript parser/runtime grešaka. Postojeća upozorenja integer division/shadowing su van ovog art passa; samostalni Godot prijavljuje i postojeći problem Windows root certificate store-a.
- Test normalnog ulaza prolazi stvarne završne bosanske HQ dijaloge, dolazni let i Podgorica uvod. Test F2 koristi stvarni debug izbor i Enter. Završni zajednički kadar terena i svih šest tipova neprijatelja prošao je tačno poređenje piksela; različiti HUD/debug indikatori izuzeti su iz te provere.
- Simulirana cela misija od 600 sekundi preko postojećeg update-a: bez ranijeg završetka, vrh 65 neprijatelja, originalni crescent sweep, 20 test meta, T aktivacija, trajno otključavanje i povratak u Velebit HQ. Test koristi izolovane profile i invulnerabilnost za posmatranje; nije ručno desetominutno igranje.
- Oklop: rak 9→8, Colossus 3→2→1, odvajanje i uklanjanje fragmenata. Proveren vertikalni spoj teksture i sva četiri vizuelna kvartala.
- Postojeći Brimstone ending test: 3.546 provera, 0 neuspeha. Weapon system test: 816 provera, 0 neuspeha.
- GTX 1050 Ti, stvarni update/render 65 neprijatelja: medijana 16,666 ms / p95 16,752 ms pri 720×960; 16,662 / 16,720 ms pri 1280×720; 16,662 / 16,741 ms pri 1920×1080. Oko 60 FPS u kratkim uzorcima od 120 frejmova po rezoluciji, ne garancija dugotrajnog najgoreg opterećenja.
- `function-parity.json`: nepromenjenih 270 funkcija u `main.gd`, šest u `brimstone.gd`, devet u `cached_combat_art.gd`; promenjene su samo funkcije crtanja i izbor teksture oklopa. Konstante misije i talasa su identične.
- `protected-parity.json`, `save-parity.json`, `stashes-before.txt`/`stashes-after.txt`: zaštićeni regionalni moduli, podešavanja projekta, brod, kontrole, highscore, video podešavanja, korisnički campaign save i stash-evi sačuvani. Bez commit-a, push-a, pull-a ili reset-a.

### Slike

- `comparison.png`: pre/posle, normalni ulaz, F2 i 65 neprijatelja.
- `siege-progression.png`: isti kadar pri 0/25/50/95%.
- `after-normal-10-percent.png`, `after-debug-10-percent.png`: pojedinačni gameplay kadrovi.
- `after-normal-live-25-percent.png` i 50/75/95: kadrovi tokom stvarne simulacije misije.
- `after-normal-crescent-origin.png`, `after-normal-crescent-mid.png`, `after-normal-final-twenty.png`, `after-normal-completed.png`, `after-normal-hq-return.png`: originalna završnica.
- `after-crab-plate-detachment.png`, `after-colossus-two-plates.png`, `after-colossus-one-plate.png`: oklop.
- `after-density-720x960.png`, `after-density-1280x720.png`, `after-density-1920x1080.png`: gustina i rezolucije.

## Datoteke ovog zadatka

Izmenjeno: `main.gd`, `brimstone.gd`, `cached_combat_art.gd`.

Dodato: `podgorica_art.gd`, `podgorica_art_settings.gd`; sadržaj `assets/podgorica/` (izvor, pripremljeni PNG/RES teren i maska, tri atlasa, rasporedi, konfiguracija i poreklo); `tools/bake_podgorica_art.gd`, `tools/bake_podgorica_creatures.gd`, `tools/audit_podgorica_art.js`, `tools/podgorica_art_sheet.gd`; `tests/podgorica_final_art_suite.gd`, `tests/podgorica_final_art_capture.gd`, `tests/podgorica_final_art_visual.tscn`; ovaj vodič. Dokazi/logovi su u ignorisanom `build/podgorica-final-art-qa/` direktorijumu. Ostale lokalne izmene prethodnih zadataka nisu deo ovog passa.

Ograničenja: teren je 2.5D ilustracija sa kontrolisanim animiranim slojevima, ne 3D grad ili fizička simulacija vode. Detaljne hrvatske slike prilagođene su regularnoj veličini neprijatelja i zato je deo sitnih detalja prirodno manje vidljiv. HP, damage, kolizije, brzine, talasi, dijalozi, napadi i trajanje misije nisu menjani.
