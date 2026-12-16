# Hrvatska 1–25 — završni ambijenti i vizuelni QA

Implementirano 13. decembra 2026. Svih pet hrvatskih gradova sada koristi originalne detaljne raster ambijente iste umetničke porodice kao odobreni Mostar. Prethodni ravni proceduralni gradovi više nisu glavni prikaz. Nisu menjani neprijateljski dizajn, combat, hitboxovi, HP, damage, brzine, napredovanje ili sadržaj nivoa.

## 1. Novi resursi

| Grad | Sadržaj |
|---|---|
| Zadar | Dalmatinski kamen, gusta stara jezgra, kružna crkva i rimski forum kao gradske reference, urušeni krovovi, oštećeni kej, napušteni čamci i duboko plavo Jadransko more. |
| Rijeka | Industrijski kej, lučke dizalice, kontejneri, otvoreni čelični krovovi skladišta, teretne šine i delimično potopljen teretni brod. |
| Split | Rimski kvart inspirisan Dioklecijanovom palatom, peristil, oktogonalni mauzolej i zvonik, razrušena Riva, kamene ulice, palme i morska voda. |
| Osijek | Muljevitozelena Drava, prirodne niske obale, bastioni inspirisani Tvrđom, kontinentalne kuće i srušen čelični most. |
| Zagreb | Kontinentalni gradski blokovi, tramvajske šine, razoren trg, krateri, oštećena gotička katedrala i crkva sa prepoznatljivim šarenim krovom. Bez izmišljene obale. |

Za svaki grad postoje `assets/croatia/{city}-source.png` (1024×1536), `{city}.png` (pregled pripremljene teksture) i `{city}.res` (shipping resurs 768×1024 sa mipmapama). Originali su napravljeni ugrađenim imagegen alatom. Poreklo i svih pet tačnih promptova nalaze se u `assets/croatia/ART_SOURCE.md` i `generation-prompts.json`. Nije korišćen preuzeti tuđi artwork.

## 2. Ponovna upotreba bosanskog postupka

`tools/bake_croatia_assets.gd` koristi isti offline resize, preklapanje od 128 piksela, periodični terrain crop, ujednačene krajnje scanline, mipmape i kompresovani ImageTexture `.res` postupak. Preklapanje koristi smoothstep težinu. Runtime eksplicitno preloaduje pet resursa; ne generiše slike u frejmu.

`croatia_environment.gd` direktno poziva postojeći `bosnia_art.gd::repeat`, uključujući njegov keširani renderer vatre/dima. Hrvatska koristi postojeći kontinuirani `scenery_time` i postojeće gradske brzine 22/46/44/43/43. Period je širina igrališta × 1024/768, što čuva proporcije arhitekture. Time reset starih proceduralnih satova ne pomera ilustraciju unazad. Cela responzivna širina je pokrivena ambijentom umesto prethodnih dekorativnih bočnih traka. Bosanski resursi, satovi i ponašanje nisu promenjeni.

## 3. Izmenjeni i novi fajlovi

- Jedini izmenjeni postojeći runtime fajl: `main.gd`. Dodat je preload, zamenjeno pet gradskih draw funkcija i dodat hrvatski ogranak u `draw_campaign_background`.
- Novi runtime: `croatia_environment.gd`.
- Novi art: 15 PNG/RES fajlova u `assets/croatia/`, plus provenance i prompt JSON.
- Novi alati: `tools/bake_croatia_assets.gd`, `tools/croatia_comparison_sheet.gd`.
- Novi QA: `tests/croatia_art_capture.gd`, `tests/croatia_art_qa.gd`, `tests/croatia_art_visual.gd`, `tests/croatia_art_visual.tscn`.
- Ovaj izveštaj; lokalni snimci, logovi i početni snapshot u `build/croatia-final-qa/`.

Poređenje sa početnim lokalnim snapshotom potvrđuje **264 neizmenjene funkcije i šest promenjenih draw funkcija** u `main.gd`. `code-scope.json` sadrži spisak. Hash provera potvrđuje neizmenjene `project.godot`, `bosnia_art.gd`, `croatia_marine_art.gd` i `cached_combat_art.gd`. Početne lokalne izmene su sačuvane. Nisu izvršeni commit, push, pull, reset ili izmene stash-eva.

## 4. Sprečavanje plutajućih elemenata

Stare hrvatske petlje za proceduralne zgrade, `CITY_DAMAGE.patch`, čamce, lučke dekoracije, dim i nezavisne svetlosne oznake više se ne crtaju preko novih hrvatskih ambijenata. Ruševine, krateri, građevine i olupine su sastavni deo iste terrain teksture.

Po dva UV izvora po gradu odabrana su na oštećenim krovovima shipping tekstura, izvan gornje blend zone. Vatra i dim koriste isti tile origin, razmeru, pomeranje i wrap kao konkretna zgrada. `scenery_time` menja animacioni frejm plamena, ne lokalni položaj izvora. Postojeći keš i prekidač animiranih efekata ostaju aktivni. Završni `CITY_DAMAGE.draw` služi samo za kontrast/HUD grading; ne dodaje razrušene pravougaonike.

## 5. Lokacije snimaka

U `build/croatia-final-qa/` sačuvana su **93 PNG snimka**:

- `before-{zadar,rijeka,split,osijek,zagreb}.png` i `after-{city}.png`: identične kontrolisane scene sa stvarnim glavnim rendererom, formacijama i projektilima; Zagreb uključuje Guardiana.
- `comparison-{city}.png`: pre levo, posle desno.
- `five-city-comparison.png`: svih pet novih hrvatskih gradova.
- `mostar-croatia-comparison.png` i `reference-mostar.png`: direktno poređenje sa neizmenjenim Mostarom.
- `after-{city}-cycle-00..08.png`: devet faza kompletnog scroll ciklusa po gradu.
- `after-{city}-{windowed,fullscreen}.png` i `display-{city}-{windowed,fullscreen}.png`: kontrolisani viewport i stvarni prozor tokom promene režima.
- `live-{city}-{windowed,fullscreen}.png`: aktivno gameplay ažuriranje preko glavnog `_process`, postojeći neprijatelji, projektili i pickupovi. Zagreb snimci su na kraju osveženi zasebnim Guardian testom bez debug one-shot bonusa; Guardian je živ sa 676/700 shield HP u fullscreen snimku.

Viewport snimak može imati portretnu veličinu i kada je fizički monitor 1920×1080: projekat čuva portretni aspect. `display-*` snimci čuvaju i sadržaj fizičkog root prozora. Bočne crne trake van portretnog igrališta su postojeći aspect režim; unutar igrališta nema nepokrivenih bordura.

## 6. Vizuelni QA i provere

Pregledani su izvori svih pet gradova, grupno poređenje sa Mostarom, reprezentativni native snimci, više faza skrola, live Osijek i live Zagreb/Guardian. Meduze zadržavaju svetle rubove, crveni rakovi i zelene jegulje se odvajaju od prigušenog kamena/vode; projektili i pickupovi ostaju čitljivi. Spriteovi i weapon efekti nisu menjani.

Renderovani su puni postojeći gradski scroll ciklusi uz ubrzani scenery korak 0,1 s, sa zamrznutim formacijama radi izolacije terena:

| Grad / nivo | Renderovani frejmovi | Simulirano vreme |
|---|---:|---:|
| Zadar / 3 | 547 | 54,7 s |
| Rijeka / 8 | 354 | 35,4 s |
| Split / 13 | 397 | 39,7 s |
| Osijek / 18 | 448 | 44,8 s |
| Zagreb / 25 | 420 | 42,0 s |

Ukupno 2.166 frejmova ciklusa. Svaki obuhvata i pun period nove teksture. Windowed je stvarno potvrđen kao mode 0, fullscreen kao mode 3, fizički 720×960 / 1920×1080.

- `croatia_art_qa.gd`: **100.100 provera, PASS** — krajnje scanline, mipmape, uniformna razmera na četiri širine, lokalnost sidara kroz 601 vremenski korak i pravilne hrvatske granice kroz svih 100 nivoa.
- `weapon_system_test.gd`: **816 provera, 0 neuspeha**.
- `bosnia_flow_test.gd`: **17.473 provere, 0 neuspeha, 24 redosleda**; koristi izolovane profile. Očekivano upozorenje o odbijanju nedoslednog checkpointa deo je negativnog testa.
- `bosnia_art_qa.gd`: **PASS** — oklop, stagger/cleanup, tri upozorena Drowned King talasa, pet bosanskih tekstura i postojeće enemy skale.
- MCP: stvarni Godot preview pokrenut, čitan debug output, aktivno gameplay ažuriranje kroz pet gradova, zatim preview zaustavljen. U završnim prolazima nema parse/runtime grešaka. Ostaju postojeća upozorenja za integer division u ranijim modulima i shadowing `rotation` u `main.gd`.
- CLI ispisuje postojeću grešku čitanja Windows certificate store-a; grafički i headless testovi uprkos tome završavaju svojim PASS porukama. PowerShell izlaz zato može biti 1 i kada su assertions uspešni. Sačuvani logovi pokazuju konkretne rezultate.

## 7. Izmerene performanse

Mašina: **NVIDIA GeForce GTX 1050 Ti**, Godot **4.7.2**, Compatibility/OpenGL 3.3, NVIDIA 581.80. Kontrolisani profil meri ažuriranje scenery-ja, ponovno crtanje stvarnog game renderera i čekanje post-draw, sa 20 frejmova zagrevanja i 120 uzoraka po gradu. Uključena je 60 Hz sinhronizacija.

| Grad | Pre medijana / p95 | Posle medijana / p95 |
|---|---:|---:|
| Zadar | 16,655 / 16,732 ms | 16,660 / 16,751 ms |
| Rijeka | 16,660 / 16,729 ms | 16,655 / 16,731 ms |
| Split | 16,666 / 16,724 ms | 16,663 / 16,715 ms |
| Osijek | 16,662 / 16,707 ms | 16,661 / 16,739 ms |
| Zagreb | 16,663 / 16,720 ms | 16,662 / 16,713 ms |

Prvi 60 s MCP prolaz aktivne igre: **3.587 frejmova**, završni **60 FPS**, medijana CPU `_process` 0,542 ms, p95 0,891 ms. Drugi prolaz sa deset PNG snimanja i promenama windowed/fullscreen režima: **3.506 frejmova**, svih deset screenshot uzoraka **60 FPS**, jedan city-switch uzorak **58 FPS**, završni uzorak **56 FPS**; CPU update medijana 0,557 ms, p95 0,936 ms. Istovremeno su radili i regresioni procesi; ovo nije izolovano maksimalno opterećenje GPU-a.

Zaseban živi Guardian prolaz bez debug one-shot bonusa: **697 frejmova** tokom približno 12 s, oba display snimka i završni uzorak **60 FPS**, CPU update medijana 0,219 ms, p95 0,595 ms. Izvori su `before.log`, `after.log`, `mcp-qa.json` i `guardian-live.log`.

Pet terrain tekstura sa mipmapama zahteva najviše oko 20 MiB ako se računa RGBA8 format; izvorni PNG-ovi nisu dodatne runtime teksture. Nema novih shader-a, particle sistema ili generisanja slika po frejmu.

## 8. Preostala ograničenja

Jedna oslikana periodična tekstura po gradu znači da se raspored landmarka ponavlja. Krajnje ivice su matematički ujednačene, ali offline preklapanje može pokazati meko pretapanje sitne arhitekture pri pažljivom uvećanju. Ovo nije beskonačan skup ručno naslikanih gradskih blokova. Voda ima oslikane talase; nema novog fizičkog water shader-a. Perspektiva je umetnička top-down/2.5D kompozicija, ne geodetska rekonstrukcija.

QA obuhvata automatizovane render cikluse i kratke aktivne gameplay prolaze sa zaštitom test igrača, a ne ručno odigranih svih 25 misija ili celu višefaznu Guardian borbu do završetka. Merenja podržavaju 60 FPS u pregledanim scenama na ovoj GTX 1050 Ti, ali ne garantuju apsolutno stabilnih 60 FPS za svaki combat burst, tokom snimanja ili na drugim sistemima.

Normalni startup nije pokretan u QA scenama; campaign/highscore upisi su isključeni, a live scena isključuje i čuvanje video postavki. Regresioni save testovi koriste zasebne profile u `build/`. Postojeći igrački save podaci nisu prepisivani.
