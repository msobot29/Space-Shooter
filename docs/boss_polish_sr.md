# Boss visual polish i uklanjanje artefakata

Primenjeno na osam prethodno dorađenih minibossova Hrvatske i BiH. Finalni Guardiani 25/50 nisu dobili novi rig ili pilota. Gradske raster pozadine i njihovi izvori nisu menjani.

## Uzrok i popravka

Pronađena su tri odvojena problema u prikazu:

1. **Slobodne dijagonalne crtice u BiH:** `draw_campaign_background()` je posle crtanja rasterskog grada ulazio u stari prolaz za proširene bočne zone. Taj prolaz samostalno crta sedam linija i tačaka po strani, nevezanih za stvarnu vodu. U QA snimcima Neuma one ostaju čak i kada je vodeni overlay isključen. BiH sada koristi direktan raster renderer kroz ceo raspoloživi viewport, bez tog zastarelog prolaza. Izmenjena je isključivo funkcija za crtanje pozadine.
2. **Svetle ivice na bossu:** prethodni body/fins slojevi imali su tvrdu podelu alfa maske na X=70/441 od 512 piksela. Rubni shader je tu unutrašnju granicu tretirao kao spoljašnju ivicu i dodavao svetlo; odvojeno filtriranje maski moglo je otvoriti i tanak spoj. Renderer sada koristi jednu neprekinutu sprite teksturu, dok su peraja i vilica zasebne zone deformacije u shaderu. Time unutrašnji maskirani spojevi više ne učestvuju u prikazu.
3. **Sampling i tanki vodeni odsjaji:** offline resize sada radi sa premultiplikovanom alfom, zatim vraća straight alpha i popravlja RGB ispod transparentnih ivica pre mipmapa. Shader odbacuje skoro providne piksele, ograničava UV i koristi kontrolisano mešanje rubnog svetla umesto jakog sabiranja koje posvetljuje rub. Sprite i kapsula eksplicitno koriste linearno filtriranje sa mipmapama i isključen repeat. Tanke površinske linije vode u Hrvatskoj/BiH zamenjene su mekim tirkiznim odsjajima iz keširane radijalne teksture. Njihov ceo otisak proverava se prema obali i izuzecima za mostove.

QA potvrđuje uklanjanje navedenih slučajeva na snimljenim scenama. Nije dobijen konkretan korisnički kadar prvobitnog problema, pa nije moguće tvrditi da je svaki opisani beli piksel imao isti uzrok. Svetli zubi, odsjaji metala, unutrašnjost projektila i borbeni štit ostaju namerni detalji.

## Živo telo i pilot

Peraja imaju odvojene, fazno pomerene cikluse; centralno telo lagano diše. Lokalizovana zona vilice pomera donju anatomiju i širi mandibule. Mesto vilice je zasebno podešeno za meduzu iz Rijeke, raka iz Splita i gornje glave bosanskih guardiana. Amplitude su ograničene unutar postojećeg sprite pravougaonika. Animacije koriste postojeći `level_time`; ne dodaju napade, odlaganja niti pomeranje hitboxa.

U centru tela je novi originalni raster kokpit: bronzana/orihalkumska kapsula sa tirkiznim staklom, vidljivim atlantskim komandantom, licem, ramenima i rukama na komandama. Ugrađeni imagegen je napravio `assets/minibosses/pilot-source.png`; prompt i poreklo su u `pilot-provenance.json`. Igra koristi mipmapovani `pilot.res`, a zaseban shader daje ograničeno svetlo stakla i blagi puls. Pilot je vizuelni sloj, bez collision objekta i bez zasebnog HP-a.

Projektili koji se preklapaju sa telom ponovo se prikazuju iznad boss artworka koristeći postojeće položaje, radijuse i keširane projectile meshove. To čuva čitljivost izlaznog radijalnog napada i centralne komore. Originalni projektili se ne pomeraju niti menjaju. Specijalni arc efekti zadržavaju postojeći renderer.

## Parametri za art pass

Otvoriti `assets/minibosses/<grad>.tres` u Godot Inspectoru. Nova polja iz `miniboss_art_settings.gd`:

| Parametar | Namena |
|---|---|
| `animation_intensity` | Zajednička amplituda deformacije; 0 zamrzava telo, peraja i vilicu |
| `idle_strength` | Jačina disanja centralnog tela |
| `fin_speed`, `fin_strength` | Brzina i amplituda rada peraja |
| `jaw_speed`, `jaw_strength` | Brzina i amplituda otvaranja vilice |
| `jaw_center`, `jaw_extent` | Lokalna zona usta u UV koordinatama 0–1 |
| `pilot_size`, `pilot_offset` | Veličina i položaj komore u postojećim lokalnim art jedinicama |
| `pilot_glow` | Intenzitet osvetljenja stakla kapsule |

Prethodna polja palete, rim svetla, senke, eksplozije i čestica ostaju dostupna. Voda i dalje koristi `assets/environment/motion-settings.tres`. Promene resursa sačuvati i ponovo pokrenuti scenu. Za ponovno pečenje PNG/.res asseta koristiti `tools/bake_miniboss_assets.gd`.

## Validacija i snimci

`tests/boss_polish_capture.gd` pokreće svih osam gradova kroz postojeći F2 selector. Pre/posle snimci koriste isti položaj bossa i kontrolisane vizuelne časovnike. Snimljene su tri idle faze, priprema napada i preklapanje projektila. Kretanje je provereno razlikom stvarno renderovanih piksela zasebno u zoni peraja i vilice. To potvrđuje promenu slike, a kvalitet kretanja je dodatno pregledan na uporednim prikazima; nije test ručno nacrtane skeletne animacije.

- Boss polish QA: **80 provera, 0 grešaka**.
- Postojeći `boss_viewport_test.gd`: **26.816 provera, 0 grešaka**.
- `environment_motion_qa.gd`: **25.916 provera**, bez greške; obale, mostovi, budžeti efekata i nepromenjena borbena RNG sekvenca.
- Poređenje funkcija: **269 funkcija u main.gd identično**, promenjena je samo `draw_campaign_background`. Konfiguracija boss gabarita i `project.godot` imaju iste SHA256 vrednosti kao na početku ovog zadatka.
- GTX 1050 Ti / Godot 4.7.2 / OpenGL / 960×1280: standalone kontrolisane scene daju median **16,647–16,675 ms**, približno **60 FPS**. Uzorak je kratak i sa v-sync; ne predstavlja stres test cele kampanje. `standalone-results.json` sadrži rezultate pre MCP dijagnostike.
- MCP scena: `tests/boss_polish_visual.tscn`; zapis dijagnostike je `build/boss-polish-qa/mcp-debug.json`. Postojeća upozorenja iz nepovezanih skripti ne menjaju rezultat. Sandbox CLI povremeno prijavljuje zabranu upisa shader cache-a i čitanja sistemskih sertifikata; nema greške kompilacije novih skripti ili shadera u završnoj proveri.

Snimci su u `build/boss-polish-qa/`: `before-<grad>-idle0.png`, A/B `no-water-overlay` i `no-rim`, zatim `after-<grad>-idle0/1/2.png`, `charge.png`, `projectiles.png`. Kontakt listovi su `croatia-polish.png` i `bosnia-polish.png`; kolona PILOT DETAIL je uvećan izvor kapsule, a ostale kolone su iz stvarnog renderer snimka. Alat: `tools/boss_polish_sheet.gd`.

## Izmenjeni fajlovi i granice zadatka

Izmenjeni izvori: `main.gd` (samo crtanje pozadine), `miniboss_art.gd`, `miniboss_art_settings.gd`, `assets/minibosses/readability.gdshader`, `environment_motion.gd`, `tools/bake_miniboss_assets.gd`, `tests/environment_motion_qa.gd`. Podešene su UV zone vilice u šest gradskih `.tres` profila. Ponovo su ispečeni izvedeni miniboss PNG/.res fajlovi; originalnih osam source ilustracija je sačuvano.

Dodati: pilot source/PNG/.res, `pilot-glass.gdshader`, `pilot-provenance.json`, tri `tests/boss_polish_*` QA fajla, `tools/boss_polish_sheet.gd`, ovaj dokument i QA dokazi u `build/boss-polish-qa/`. Godot može generisati pripadajuće `.uid` i `.import` fajlove.

HP, damage, fire rate, napadi, porekla projektila, brzine projektila, AI, hitboxovi, progression, wave logika i save/load nisu menjani. Nije izvršen commit, push, pull, reset niti izmena Git stash-a.
