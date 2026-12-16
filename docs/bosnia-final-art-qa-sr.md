# Bosnia 26–50 — implementacija art resursa i QA

Implementirani su novi originalni raster resursi i povezani sa stvarnim rendererom. Ovo je znatno veća promena od recolor passa: pet gradskih ilustracija, novi roster atlas i guardian atlas. Paket je kandidat za produkciju; ograničenja ispod sprečavaju tvrdnju da je svaka animacija i svaki detalj potpuno ručno finalizovan.

## 1. Okruženja

| Grad | Novi art |
|---|---|
| Mostar, 26 | Neretva, kameni luk inspirisan Starim mostom, kamena arhitektura, srušeni krovovi i rasute ruševine |
| Neum, 31 | Tamnoplavi Jadran, nepravilna krečnjačka obala, razorena marina, potopljeni brodovi i razrušeni hoteli |
| Banja Luka, 36 | Vrbas, zidine i bastioni inspirisani Kastelom, pošumljene obale i oštećeno gradsko tkivo |
| Tuzla, 41 | Fabrike, dimnjaci, cevi, šine, razorena skladišta i krateri; sopstvena industrijska paleta |
| Sarajevo, 50 | Miljacka, gusto istorijsko tkivo, Vijećnica inspirisan landmark, dolinske padine i izraženije razaranje |

Pet prepečenih periodičnih tekstura, 768×1024, koriste postojeće gradske scroll promenljive i brzine. Render period je celobrojni deo postojećeg wrap perioda, čime se izbegava skok pri resetovanju i preveliko vertikalno rastezanje zgrada. Odvojeni postojeći near/middle satovi i dalje pokreću dim/vatru i vodene odsjaje. Teren i arhitektura su slikani u jednoj teksturi po gradu; nisu svi objekti zasebne parallax cutout teksture. Kamera, arena i koliziona geometrija nisu menjani. Tamniji grading drži teren ispod akcije.

## 2. Roster i animacije

Stvarni bosanski roster ostaje kind 3 Lancer, kind 4 Coral Colossus i kind 5 Abyssal Siren. Lancer i Siren imaju po tri originalne poze, izabrane iz postojećeg animacionog sata. Trozubac, maska, bronze/jade razdvajanje, organska peraja, lice i odvojeni pipci zamenjuju stare jednostavne poligone. Za pozive iz kasnije kampanje ostaje prethodni prikaz; hrvatski atlasi nisu prepečeni niti izmenjeni ovim zadatkom.

Minibossovi koriste novi detaljni guardian resurs uz prigušene gradske materijalne nijanse. Drowned King ima zasebnu ilustraciju, višu krunu i detaljniju školjku. Postojeći boss transform, collision profil, štit i emitterski offseti ostaju isti. Eye-glow koristi postojeći warning uslov i vreme, sa vizuelnom pozicijom prilagođenom novom licu.

## 3. Coral Colossus

Koralna ramena, izgrebana bronza/orichalcum, zglobovi, odvojeni veliki paneli i cyan jezgro. Atlas ima 3/2/1/0 stanja oklopa; isti `armor_left` bira sliku. Jedan panel je kompozit iz postojećeg punog oklopa preko otvorene šasije. Nula je kratkotrajni/destruction prikaz: originalna mehanika uništava tenk kad nestane poslednja ploča. Postojeći fragmenti i dalje rotiraju/padaju, sada sa teksturom panela; stagger, sparks, puls i završni burst ostaju postojeći sistemi. Vizuelni puls jezgra je sužen da ne proguta mali sprite.

## 4. Čitljivost

Sačuvani scale faktori: Lancer 1,05; Colossus 0,82; Siren 0,80. Atlas je prilagođen native dimenzijama, ne samo velikom source fajlu: grube materijalne mase, osvetljene ivice, svetla maska/oči i jedan neutralan tamni rub. Nema univerzalnog cyan outline-a. Zlatno/koralni oklop i ljubičasta biologija odvajaju roster od tamnog terena. Na pregledanim snimcima projektili ostaju čitljivi preko vode, puteva i arhitekture. Nisu svi sitni gravirani detalji iz source ilustracija vidljivi pri gameplay veličini.

## 5. Fajlovi

- Izmenjeni: `main.gd`, `cached_combat_art.gd`.
- Novi runtime: `bosnia_art.gd`; `assets/bosnia/{mostar,neum,banja_luka,tuzla,sarajevo,enemy-atlas,boss-atlas}.res`.
- Originali i review teksture: `assets/bosnia/*-source.png`, odgovarajući PNG bake izlazi i `ART_SOURCE.md` sa poreklom i prompt specifikacijom.
- Alati/QA: `tools/bake_bosnia_assets.gd`, `tests/bosnia_art_capture.gd`, `tests/bosnia_art_qa.gd`, `tests/bosnia_art_visual.gd`, `tests/bosnia_art_visual.tscn` i pripadajući Godot UID/import fajlovi.
- Ovaj izveštaj. Prethodno lokalno radno stablo sadržalo je mnogo drugih izmena; one nisu deo ovog passa.

## 6. Screenshotovi

`build/bosnia-final-qa/` sadrži 68 PNG fajlova:

- `before-{city}.png` / `after-{city}.png`: kontrolisane kontakt-scene pet gradova, native render skala.
- `comparison-{city}.png`: poređenje; pre levo, posle desno.
- `before-enemy-armor-sheet.png`, `after-enemy-armor-sheet.png`, `comparison-enemy-armor-sheet.png`: ordinary poze, uvećani prikazi i četiri armor stanja, uključujući native gornji red.
- `{before,after}-gameplay-{city}-native.png`: stvarni glavni `_draw()` sa postojećim spawn-wave podacima postavljenim u formaciju i projektilima. Sarajevo uključuje Drowned King warning.
- `{before,after}-gameplay-{city}-{720,1080}p-{windowed,fullscreen}.png`: izvozi native playfield-a sa očuvanim proporcijama i bočnim praznim prostorom.

Ovo su determinističke render fixture scene, nisu snimci celih ručno odigranih misija. DisplayServer je zaista prebacivan u windowed/fullscreen; log potvrđuje mode 0/3. Monitor fullscreen ostaje 1920×1080, tako da 720p fullscreen PNG predstavlja QA resize, ne fizički display mode 1280×720.

## 7. Godot i MCP QA

- Godot 4.7.2, Compatibility/OpenGL, GTX 1050 Ti.
- `bosnia_flow_test.gd`: **17.473 provere, 0 neuspeha, 24 redosleda**. Dinamički izbor grada, napredovanje, miniboss identiteti, reward tok i F2/save putanje provereni u izolovanim test profilima.
- `bosnia_art_qa.gd`: PASS. Provereni postojeći oklopni koraci bez promene HP pre završnog loma, fragmenti, stagger, death cleanup, upozorenje i tačno tri horizontalna talasa, native scale faktori i identične početne/završne scanline svih pet tekstura.
- MCP: pokrenuta `tests/bosnia_art_visual.tscn`, dobijen stvarni debug output, fixture prijavljuje **60 FPS**, bez runtime/parse grešaka. Ostaju postojeća upozorenja za integer division, jedan neiskorišćen water `y` i shadowing `rotation`; novi fade/unused warning-i su otklonjeni. MCP preview je zaustavljen.
- Poređenje `main.gd` sa početnim snapshotom: **260 funkcija neizmenjeno; promenjeno samo 10 funkcija za crtanje** plus novi art preload. Nisu menjani combat updateri, kolizije, damage, AI, talasi, boss attacks, shop, save sistemi ili kontrole.
- Offline bake upozorenja o `Image.load_from_file` odnose se na alat, ne na runtime. Runtime sve teksture eksplicitno preloaduje kao `.res` radi izvoza. CLI javlja postojeće upozorenje sistemskog certificate store-a.

## 8. Performanse

Pre/posle, 20 frejmova zagrevanja + 80 merenih frejmova po gradu, ponovno crtanje i pomeranje postojećeg background-a. Baseline medijane približno 16,66 ms; nove medijane približno 16,66 ms, p95 približno 16,7–16,8 ms. Izvor: `before.log` i `final-capture.log`. MCP zaseban fixture takođe 60 FPS.

Ovo je merenje uz 60 Hz sinhronizaciju; pokazuje očuvanu kadencu reprezentativnih render scena, ne maksimalni GPU throughput niti najgori BRIMSTONE/particle burst. Nije izvršen dugotrajan stress benchmark svih borbi. Nema runtime generisanja tekstura, novih per-enemy čvorova ili bloom prolaza. Pet terrain tekstura plus mali atlasi sa mipmapama zauzimaju približno 23 MiB nekompresovanih RGBA teksturnih podataka, bez source PNG fajlova koji nisu potrebni rendereru.

## 9. Ograničenja i završni status

Nove ilustracije su stvarni ugrađeni art resursi, ali animacioni paket nije kompletan ručno iscrtan film: Lancer/Siren imaju tri poze, Colossus četiri damage stanja; nema novih zasebnih attack/hit/death sprite sekvenci. Te događaje i dalje prikazuju postojeći efekti. Minibossovi dele novi guardian osnovni dizajn, nisu četiri nezavisne ilustracije. Boss matte je ručno definisana poligonalna kontura; pri velikom uvećanju koralne ivice još zaslužuju preciznije ručno maskiranje. Baked overlap može pokazati meko ponavljanje arhitekture; nije potpuno ručno oslikan beskonačan grad. Vatra i dim ostaju postojeći proceduralni efekti. Neum brodovi su naslikani u terrain sloju, nemaju zasebnu novu sprite animaciju. Ovo su preostale produkcione art granice, ne obećanje da su svi elementi potpuno finalizovani.

Nema commit-a, push-a, pull-a, reset-a ili operacija nad stash-evima. `project.godot` nije menjan ovim passom. Testovi koriste izolovane profile i preview ne poziva normalni startup niti upisuje player save.
