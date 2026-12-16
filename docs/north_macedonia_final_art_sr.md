# Severna Makedonija — finalni art pass, nivoi 52–71

## Obuhvat i očuvani identiteti

Zamenjen je prikaz celog makedonskog borbenog okruženja, četiri postojeća neprijateljska arhetipa, tri mini-bossa i Guardiana. Nisu menjani HP, damage, formacije, broj neprijatelja, brzine, AI, projektili, hitboxovi, napadi, mehanike oklopa, shop, mape, dijalozi, nagrade, save/load ili debug selektori. Odobreni hrvatski, bosanski i crnogorski asseti nisu menjani.

| Grad | Sačuvana lokacija (lon, lat) | Uloga i boss |
|---|---|---|
| OHRID | 20.8018, 41.1170 | Jedan od prva tri bloka; THE BRONZE WARDEN |
| BITOLA | 21.3355, 41.0323 | Jedan od prva tri bloka; THE SPIRAL ORACLE |
| PRILEP | 21.5537, 41.3456 | Jedan od prva tri bloka; THE RIFT DEVOURER |
| SKOPJE | 21.4314, 41.9965 | Nivoi 67–71; THE ORICHALC SOVEREIGN na 71 |

Prva tri grada i dalje mogu da menjaju redosled preko postojeće rute. Njihovi blokovi su 52–56, 57–61 i 62–66, sa bossom u petoj misiji svakog bloka. F2 podrazumevani redosled koristi Ohrid, Bitolu, Prilep i Skoplje. Postojeći nazivi svih 20 podlokacija ostaju u `macedonia_scenery.gd::TITLES`.

## Novi originalni asseti

Sve source ilustracije nastale su ugrađenim image_gen alatom. Promptovi i poreklo su u `assets/north_macedonia/provenance.json`. Hrvatska ilustracija korišćena je samo kao referenca za kvalitet i materijale, bez izmene njenog fajla.

Četiri vertikalne 2.5D podloge imaju 900×1440 runtime rezoluciju: Ohrid sa jezerskom obalom, kamenim starim gradom i Kaneom; Bitola sa razorenom ulicom Širok Sokak, sat-kulom i arheološkim terasama; Prilep sa suvom vegetacijom, granitnim blokovima, Varošem i Markovim kulama; Skoplje sa Vardarom, Kamenim mostom, Kaleom i uništenim urbanim kvartovima. Ruševine, vozila, krateri, popucali putevi i okupacione strukture deo su podloge, pa ne lebde kao odvojena geometrija.

Postoje četiri detaljne osnove po gradovima koje pokrivaju svih pet misija grada. Misije zadržavaju originalne podnaslove, kontinuiran scroll i postojeći crossfade; grading blago raste kroz blok. Geografski motivi su umetničke interpretacije, ne kartografski precizni snimci.

| Postojeći kind | Zadržano gameplay ime | Finalni izgled |
|---|---|---|
| 6 | ABYSSAL RAY | Tamnoljubičasto organsko telo, tirkizne vene i animirana peraja |
| 7 | ORICHALC SENTINEL | Teški bronzano-zlatni tank, šest slojeva oklopa, hladno plavo jezgro i amber emiteri |
| 8 | SPIRAL NAUTILUS | Zadržana spiralna školjka, organski pipci i metalni spiralni grebeni |
| 9 | RIFT SERPENT | Leviathan Worm vizuelni tretman: crveni segmentirani oklop, amber oči i predatorska vilica |

Nautilus nije zamenjen novim arhetipom, a naziv Rift Serpent nije preimenovan u gameplay podacima. Sentinel ostaje približno 36% širi od prosečnog regularnog neprijatelja, prema postojećem vizuelnom sizing-u.

Bronze Warden ima težak morski oklop, klešta i plavo komandno jezgro. Spiral Oracle zadržava spiralnu školjku i šest organskih krakova. Rift Devourer je visok segmentirani predator sa pokretnom vilicom. Orichalc Sovereign ima pet krunskih izdanaka, masivan oklopni plašt i više vidljivih emitera. Artwork ne objašnjava buduća otkrića iz priče.

## Animacija, čitljivost i oklop

Osam creature atlasa sadrže po 32 animaciona frejma; Sentinel ima tri oklopna stanja, ukupno 320 sprite frejmova, uz odvojene rim maske. Regularni tile je 128 px, mini-boss tile 256 px, a Guardian tile 512 px. Blendiranje susednih frejmova daje glatko kretanje peraja, pipaka, segmenata i vilica. Jezgra, oči i emiteri čitaju postojeći warning prozor; hit flash čita promenu stvarnog HP-a bez menjanja HP-a ili tajmera.

Sentinel prikazuje 6/4/2 preostale ploče na originalnim pragovima: preko 67%, preko 34% i poslednja trećina HP-a. Skinuti delovi otkrivaju taman organski sloj. Postojeće odvajanje ploča, trzaj, sparkovi, fragmenti i destruction efekti ostali su isti. Regularni destruction traje 0,65 s, mini-boss 1,1 s, a Guardian 1,45 s; nagrade i callback-ovi nisu menjani.

Voda ima kontrolisane pokretne refleksije, ruševine lokalizovan plamen i dim, a prednji atmosferski sloj slabu maglu, pepeo i prašinu. Izvori su vezani za koordinate naslikanih objekata i pomeraju se istom transformacijom kao teren. Jezerski rt, čamac i dva mosta imaju water exclusion zone. Ovo su suptilni efekti preko naslikane vode, a ne simulacija fluida.

Novi generički krugovi nisu dodavani. Uklonjeni su stari kružni charge prikazi makedonskih regularnih neprijatelja i opšti kružni boss warning. Boss warning sada koristi crveni pulsirajući **DANGER!**, postojeće linije putanja i lokalni eye/core charge. Originalni stvarni shield i njegovi cijan shield prstenovi ostaju.

Dimenzije se oslanjaju na izmerene stare envelope i postojeći `enemy_visual_config.gd` / `boss_visual_config.gd`. Projektili koriste potpuno iste origin offset-e, rotacije, brzine, count i pattern funkcije. Teksture imaju alfa gutter, predobrađene ivice i mipmap-e. Vertikalne granice podloga su korigovane offline, bez per-frame image generisanja.

## Art direktor

Otvorite `assets/north_macedonia/art-settings.tres` u Godot Inspectoru. Dostupni su:

- terrain/body/armor tint, rim boja i intenzitet, eye i damage boje;
- water motion, smoke/fire/ash/fog intenzitet i parallax;
- animation, charge i shadow intenzitet;
- `fire_sources`, `water_regions` i `water_exclusions` po gradu, u normalizovanim koordinatama.

`source/*.png` čuva 12 velikih originalnih ilustracija za retuš. `backgrounds/`, `enemies/` i `bosses/` sadrže ravne editable PNG-ove i kompresovane mipmapped `.res` teksture za igru. Za promenu animacije uređuje se offline baker, ne borbeni kod. Posle promene source-a pokrenuti:

```powershell
godot --headless --path . --script tools/bake_nm_final_art.gd
```

Za samo jedan asset dodati `-- --id=ray`, odnosno drugi postojeći naziv: `ohrid`, `bitola`, `prilep`, `skopje`, `sentinel`, `nautilus`, `worm`, `warden`, `oracle`, `devourer`, `sovereign`. Baker je offline alat; njegova učitavanja source PNG fajlova nisu runtime pipeline za export.

## Fajlovi

Izmenjeno je samo šest postojećih funkcija u četiri fajla:

- `main.gd`: `draw_boss_25d`, da se stari generički inlay ne crta preko novog makedonskog artworka;
- `macedonia.gd`: `warm_art`, `draw_enemy`, `draw_boss`;
- `macedonia_scenery.gd`: samo završna funkcija `draw`; zajednički Geometry i builder-i drugih regiona ostaju isti;
- `macedonia_combat.gd`: samo `draw_warning`; combat/pattern funkcije ostaju identične.

Novi runtime moduli su `nm_final_art.gd`, `nm_final_art_settings.gd` i ceo `assets/north_macedonia/` direktorijum. Novi alati: `tools/bake_nm_final_art.gd`, `tools/nm_final_art_sheet.gd`, `tools/audit_nm_final_art.js`, `tools/nm_baseline_regression.js`. Novi QA: `tests/nm_final_art_suite.gd`, `tests/nm_final_art_capture.gd`, `tests/nm_final_art_visual.tscn`. Godot može dodati njihove `.uid` / `.import` prateće fajlove.

## QA i ograničenja

Samostalni vizuelni QA: **140 provera, 0 neuspeha**. F2 je korišćen za svaki nivo 52–71. Snimljeni su svi nivoi, sva četiri bossa, sve njihove faze, priprema i ispaljivanje, Sentinel 6/4/2 oklop, odvajanje i destruction. Provereni su expiry fragmenta/destruction-a, kontinuitet vizuelnog sata kroz intermission, eksplicitna pauza, atlas gutter-i, periodične granice, sačuvane dimenzije i stvarni originalni salvo count/timing. MCP je ponovio 140/140, bez novih GDScript grešaka. Postojeći weapon test prolazi **816/816**.

Na GTX 1050 Ti, u prvom uporednom samostalnom merenju kroz 20 nivoa, prosek je bio 15,436 ms pre i 15,444 ms posle — razlika je u granicama šuma kratkog uzorka. Sintetički test sa 64 aktivna sprite-a dao je medijanu oko 16,66 ms i p95 16,73–16,75 ms u 720×960, 1280×720 i 1920×1080. To nije promena normalnih wave formacija niti dugotrajan benchmark. Testirani su Windowed, resized Windowed i Fullscreen.

Završni MCP debug prolaz imao je medijanu 16,60–16,74 ms i p95 17,98–18,54 ms za isti sintetički stres. To znači približno 60 FPS po medijani, uz pojedine sporije debug kadrove. Oba merenja su odvojeno sačuvana u `performance-summary.json`; ne treba ih predstavljati kao garantovanih konstantnih 60 FPS u svim uslovima. Sačuvana su ukupno 72 PNG QA prikaza.

Važno: stariji `macedonia_test.gd` ima 486 neuspeha od 884 provere, `macedonia_cities_test.gd` 8 od 1080, a `nm_readability_test.gd` 56 od 4757. Sva tri rezultata su **ista na izolovanom snapshot-u pre art pass-a**. Stari testovi sadrže neusklađene checkpoint/intro/ability pretpostavke, a neki kasniji assert-i zavise od neuspelog setup-a. Njihovi logovi uključuju i takve test-script greške. To nije uspešan puni kampanjski regression suite; gameplay/save kod nije menjan da bi se ti testovi prilagodili art zadatku. Baseline reprodukcije i funkcijski audit su sačuvani u QA direktorijumu.

Preostala vizuelna ograničenja: scene su umetničke 2.5D interpretacije sa periodičnim ponavljanjem terena, a animacije su suptilne deformacije finalnog raster artworka. Četiri gradske osnove dele se kroz njihove misije. Veoma sitni detalji regularnih jedinica najjasniji su u source PNG-u; gameplay veličina namerno ostaje odobrena. Nema placeholder sprite-ova ili privremenih geometrijskih bossova u novom runtime prikazu.

## Snimci i reference

Sve je u `build/nm-final-art-qa/`: `before-level52.png`–`before-level71.png`, `after-level52.png`–`after-level71.png`, boss prepare/attack/destruction faze, Sentinel states, stress prikazi i JSON/log rezultati. Glavni pregledi su `final-roster.png`, `environment-comparison.png` i `boss-comparison.png`.

Geografske reference korišćene su za motive, ne za kopiranje fotografija: [Ohrid/Kaneo](https://ohridtravelguide.org/areas/kaneo-district/), [zvanični vodič Bitole](https://www.bitola.gov.mk/wp-content/uploads/2024/11/BITOLA-VO-SRCETO_TuristickiVodic_opt-1_compressed.pdf), [Markovi Kuli — geoheritage](https://markovikuli.mk/en/geo-heritage/), [zvanični simboli Skoplja](https://skopje.gov.mk/en_us/footer/fakti-simboli/).

Nisu rađeni commit, push, pull ili reset. Postojeće lokalne izmene i Git stashevi su sačuvani. Stvarni save/video/control/highscore fajlovi proveravaju se hash poređenjem u `save-parity.json`; QA profili ostaju u build direktorijumu.
