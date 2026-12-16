# Srpska kampanja — implementacija i QA

Implementirana je igriva srpska kampanja od **72. do 99. nivoa**. Nivo **100** je rezervisan tehnički ulaz. Ovaj izveštaj ažurira stanje kampanje posle ranijeg izveštaja o skaliranju bosova; njegove izmene proporcija su sačuvane.

## Gradovi i nivoi

| Grad | Raspored | Završetak bloka |
|---|---|---|
| Niš / NIS | Sedam nivoa: 72–78, 79–85 ili 86–92, prema izboru | Citadel Breaker |
| Novi Sad | Sedam nivoa: 72–78, 79–85 ili 86–92 | Danube Dreadnought |
| Kragujevac | Sedam nivoa: 72–78, 79–85 ili 86–92 | Iron Forge Titan |
| Beograd / BELGRADE | Uvek 93–99 igrivi; 100 rezervisan | Posle 99 sledi privremena razvojna poruka |

Sva tri prva grada mogu se osloboditi u bilo kom od šest redosleda. Minibos prati identitet grada, a ne broj nivoa. Beograd se ne može izabrati pre sva tri oslobađanja.

Za svaki grad postoji sedam autorskih varijacija pozadine i naslova nivoa. Niš koristi Nišavu, mostove, istorijske kuće i tvrđavske bedeme; Novi Sad širok Dunav, most sa kablovima, terase Petrovaradina i stilizovanu sahat-kulu; Kragujevac šumadijska brda, arsenalske zgrade, industrijske hale i dimnjake; Beograd ušće, mostove, Kalemegdan, staru gradnju i blokove Novog Beograda. Neprijateljske strukture i pritisak paljbe rastu kroz beogradske nivoe.

Pozadine su originalni proceduralni 2.5D prikazi sa tri keširana sloja i neprekidnim scroll vremenom. Varijacije imaju različit raspored, poziciju znamenitosti, naslove i broj invazionih struktura. Prelaz između nivoa postepeno pretapa varijacije bez resetovanja scroll faze; tamniji gornji sloj čuva čitljivost HUD-a. Nisu fotogrametrijski modeli gradova.

## Novi neprijatelji

| Klasa | HP | Širina crteža | Ponašanje |
|---|---:|---:|---|
| Danube Skimmer | 20 | 52 | Brži lateralni talas i kratak konvencionalni rafal |
| Orichalc Phalanx | 44 | 72 | Prednji red, šest lomljivih ploča, sporije paralelne granate |
| Rift Harrier | 22 | 54 | Upozorenje 0,7 s, kratak kontrolisan ponor i povratak |
| Abyssal Herald | 26 | 52 | Kontrolisana lepeza od tri projektila; nema homing spama |

Phalanx je približno **36,7% širi** od proseka tri obične klase. Ploče se odvajaju na HP pragovima, rotiraju, stvaraju varnice i otkrivaju jezgro, uz postojeći sistem efekata. Nije dodat poseban izvor štete ili kill-credit put koji bi duplirao nagrade.

Svaki nivo ima **dva logička talasa**. Zadržan je postojeći density pristup, sa novom eksplicitnom Serbia vrednošću 1,25. Ukupan broj neprijatelja po sedam misija iznosi **40, 44, 50, 54, 60, 64 i 70**. Na ekranu se istovremeno raspoređuje do 12 običnih neprijatelja i četiri tenka; ostali ostaju sačuvani kao ulazne grupe istog talasa. Nijedan ticket nije obrisan da bi se prikrilo preklapanje.

Sve grupe ulaze odozgo kroz iste interpolirane putanje. Tenkovi zauzimaju samo prednje slotove na Y≈700, obične vrste redove na Y≈190/355/520. Harrierov ponor ostaje iznad prostora igrača. Odobreni igrač, njegove granice i položaj **Y=960 u polju 900×1200** ostaju.

## Minibosovi

| Minibos | HP / štit | Širina / udeo polja | Napadi |
|---|---:|---:|---|
| Citadel Breaker | 1450 / 1015 | 225 / 25% | Teška prednja lepeza, naizmenični bočni topovi; zatvaranje oklopnih zaklopki tokom upozorenja |
| Danube Dreadnought | 1550 / 1085 | 243 / 27% | Naizmenični levi/desni energetski rafali, lučna horizontalna formacija sa otvorenom sredinom i plavim upozorenjem |
| Iron Forge Titan | 1650 / 1155 | 234 / 26% | Dva teška topa, rotirajuća kupola sa zakrivljenim projektilima, kratak koncentrisan usmeren energetski rafal |

Upozorenja traju jednu sekundu, odnosno 1,2 s za Dreadnoughtov jači napad. Svaki se planira i crta iz istog zapisa salve koji se posle ispaljuje. Obrasci imaju namerne razmake, kontrolisan broj projektila i ne zavise od veličine OS prozora. Dreadnought ne koristi Drowned Kingova tri uzastopna zida.

Titanove metalne ploče fizički se odvajaju sa skaliranih položaja na trupu. Projektili, jezgra, štitovi i hitboxovi koriste postojeći centralni boss sizing sistem. Nove HP vrednosti odnose se samo na nove susrete; postojeći bosovi nisu ponovo balansirani.

Nagrade koriste postojeći put: 2500 osnovnog skora i 300 Scrap za minibosa, sa postojećim multiplikatorima i charge pravilima. Posle minibosa ostaje standardni prozor za nagrade; Shop se otvara tek kada su pickup-i prikupljeni ili napustili ekran. Postoji jedna pre-boss priprema i jedan post-city Shop, bez dupliranja. Srbija ne dodaje nove bele ili životne kugle.

## Mapa i putovanje

Korišćena je postojeća north-up geografska projekcija i prošireni balkanski dataset iz macedonia_map_data.gd. Stariji hrvatsko-bosanski dataset je ograničen na zapad i zato nije upotrebljen za celu Srbiju. Postojeće mape nisu prepravljane.

Tačke u kodu su (dužina, širina): Niš **21,9033 / 43,3247**, Novi Sad **19,8369 / 45,2517**, Kragujevac **20,9167 / 44,0167**, Beograd **20,4651 / 44,8040**. Fiktivni **VELEBIT RESISTANCE BASE, 15,15 / 44,55**, ostaje nepromenjen.

Po završetku nagrada nivoa 71 otvara se srpska mapa, bez novog dijaloga. Prvi let polazi iz Skoplja; naredni iz poslednjeg oslobođenog srpskog grada. Korišćena je postojeća dvanaestosekundna travel arhitektura. Izbor radi tastaturom i klikom na grad ili red u listi. Pauza i F2 blokiraju akcije mape.

## Save, F2 i oružja

Postojeći format save-a ostaje verzija 1 uz dodatna polja `sr_route` i `sr_completed` i validirane `sr_*` checkpoint-e. Starim save-ovima ta polja nisu potrebna. Stari `nm_complete` zapis sa nivoa 71 učitava se na srpsku mapu bez prepisivanja fajla prilikom samog učitavanja.

Provereno je čuvanje i učitavanje igranja 72–99, mape, leta, pre-boss Shop-a, boss uvoda, post-city Shop-a, Game Over oporavka i rezervisanog ulaza 100. Gubitak života zadržava postojeće downgrade pravilo. Svih sedam primary izbora radi na novim neprijateljima i sva tri minibosa; BRIMSTONE ostaje na T, puni se kill kreditima, a R ostaje štit. Nisu promenjeni postojeći intervali, šteta, cene ili inventar oružja.

F2 sada ima petu karticu **SERBIA**, sva četiri grada i slotove 72–100. Nivo 100 je jasno označen **RESERVED**. Koristi se postojeći reverzibilni memorijski sandbox: normalni save se ne prepisuje, povratak vraća prethodnu sesiju, a normalni i debug ulaz dele isti scheduler talasa i isti AI.

## Tačno stanje nivoa 100

Posle čišćenja nivoa 99 odmah se čuva checkpoint nivoa **100**, pa zatvaranje tokom poslednjeg prozora za pickup-e ne vraća igrača na 99. Postojeći prozor za nagrade ostaje vidljiv i igriv dok preostali pickup-i ne odu. Zatim se prikazuje:

**FINAL MISSION — IN DEVELOPMENT**

Nema finalnog bosa, imena, izgleda, napada, faza, završnog dijaloga, nove bele kugle ili cinematica. Nema poziva nepostojeće boss scene. `start_level`, `launch_boss`, save normalizacija i victory guard štite rezervisani ulaz. On je osma tehnička misija Beograda, bez talasa; ne vraća se na prvu gradsku misiju. Continue ostaje na 100 i igra nije označena kao potpuno završena.

## Izvršena QA

Godot i MCP potvrđuju **4.7.2.stable.official.ed1daf0bf**. Grafički testovi koristili su stvarni **NVIDIA GeForce GTX 1050 Ti**, OpenGL Compatibility.

| Test | Rezultat |
|---|---:|
| Glavna Srbija suite: geometrija, talasi, save, oružja, AI upozorenja, prelazi, šest redosleda | 31.134 provere, 0 neuspeha |
| Dopunska provera svih šest redosleda i dinamičkog identiteta bosa u sva tri bloka | 144 provere, 0 neuspeha |
| Dopunska Save/Continue, legacy handoff, mouse izbor, scroll prelaz i reserved/victory zaštita | 162 provere, 0 neuspeha |
| Niš, Novi Sad i Kragujevac: sedam nivoa i minibos kroz stvarne Plasma pogotke | Po 6 provera, 0 neuspeha |
| Beograd: stvarni Plasma pogoci kroz 93–99 do 100 | 5 provera, 0 neuspeha |
| Grafička provera sva četiri grada i display režima | 12.327 provera, 0 neuspeha |
| Dodatni miniboss render stres | 2.608 provera, 0 neuspeha |
| Postojeća weapon_system_test | 816 provera, 0 neuspeha |
| Postojeća campaign_save_test | 67 provera, 0 neuspeha |
| Postojeća debug_level_select_test, uključujući 100 klikabilnih slotova | 1.908 provera, 0 neuspeha |
| Postojeća debug_campaign_parity_test | 1.118 provera, 0 neuspeha |
| Postojeća macedonia_test | 938 provera, 0 neuspeha |
| Postojeća macedonia_cities_test | 1.129 provera, 0 neuspeha |
| Boss sizing regresija prethodnog zadatka | 26.816 provera, 0 neuspeha |

Brojevi su brojači pojedinačnih test suite-ova i ne predstavljaju zbir jedinstvenih ljudskih scenarija. Šest kompletnih redosleda ubrzava borbu kroz pravi damage/reward API, uz standardne ulaze, talase, Shop-ove i stanje kampanje. Zasebni sedmonivovski gradski prolazi koriste stvarne projektile i kretanje test pilota, uz zaštitu od gubitka života. To nije ljudsko igranje.

Proverene su formacije, svi sačuvani tickets, prvi i drugi talas, prednji tenkovi, zone kretanja, tri obrasca po minibosu, armor debris/varnice, svi primary izbori, BRIMSTONE, R zaštita, death downgrade i Continue posle Game Over-a. Testovi vraćanja nagrada potvrđuju izlazak bez duplog Shop-a. Scroll vreme raste kroz nivoe.

Prozor je sistemski prebacivan u Windowed, Fullscreen i Exclusive Fullscreen, i menjan na 1280×720, 1920×1080 i 720×960. W/H ostaju 900/1200, igrač Y=960, a resizable je uključen. Povlačenje ivice prozora mišem nije ljudski isprobano.

Rani F2 capture otkrio je četvoroelementnu listu natpisa posle dodavanja pete kartice; ispravljeno je i ponovljeno. Stari makedonski testovi imali su očekivanja kraja kampanje na 71 i ranijih boss mera; očekivanja sada prate prelaz na Srbiju i već odobrene adaptivne mere. Detached fixture pozivi više ne traže nepostojeći viewport. Završni izvršeni testovi nemaju GDScript parse/runtime greške. Okruženje i dalje prijavljuje **Failed to read the root certificate store** pri startu; to nije predstavljeno kao uspešna provera sertifikata.

## Performanse

Po 180 renderovanih frejmova u 12 gradskih i devet miniboss uzoraka:

- Gradske borbe: **60,60–60,92 FPS**; najviši p95 **16,86 ms**.
- Minibosovi: **60,60–60,93 FPS**; najviši p95 **16,83 ms**.
- Najduži pojedinačni frejm: **20,71 ms** u gradskim uzorcima, **19,83 ms** kod minibosova.

Merenja uključuju 960×1280 borbeni SubViewport i presentation viewport u 720p/1080p/portretnoj veličini, stvarno renderovanje, projectile/armor efekte i BRIMSTONE. Boss stres ubrizgava sva tri postojeća obrasca istovremeno radi opterećenja; to nije novi kampanjski AI. Keširani scenery/enemy/boss mesh-evi i postojeći keš projektila drže per-frame geometriju ograničenom. Ovo su kratki lokalni uzorci, bez obećanja da će svaki frejm svake duge sesije biti ispod 16,67 ms.

## Snimci i fajlovi

Sačuvano je **115 PNG snimaka** u `build/serbia-qa/`. Tu su:

- `nis-stage1-1280x720.png`, `novi-sad-stage1-1280x720.png`, `kragujevac-stage1-1280x720.png`, `belgrade-stage7-1280x720.png`.
- Sedam varijacija svakog grada u 720p; reprezentativne prva/sedma u 1080p i portretu.
- `*-miniboss.png`, `*-attack0/1/2-warning.png`, `*-attack0/1/2.png`.
- `kragujevac-stage7-1280x720-armor-break.png` i `phalanx-armor-break-1280x720.png`.
- `serbia-map-belgrade-locked.png`, `serbia-map-belgrade-unlocked.png`, `f2-serbia-reserved.png`, `level100-reserved.png`.
- `headless-report.json`, `orders-report.json`, `flow-report.json`, `city0/1/2/3-report.json`, `visual-report.json`, `boss-performance.json` i logovi izvršavanja. Raniji razvojni logovi mogu sadržati već ispravljene neuspehe; završni rezultati su navedeni iznad.

Novi produkcioni fajlovi: **serbia.gd, serbia_flow.gd, serbia_combat.gd, serbia_art.gd, serbia_scenery.gd**.

Prošireni produkcioni fajlovi: **main.gd, macedonia_flow.gd, debug_level_select.gd, campaign_density.gd, boss_visual_config.gd, combat_progression.gd**. README dobija sažetak i komande. `project.godot` nije menjan ovim zadatkom.

Testovi: dodati **tests/serbia_test.gd, tests/serbia_suite.gd, tests/serbia_visual.gd, tests/serbia_visual.tscn**; ažurirani **tests/debug_level_select_test.gd, tests/macedonia_test.gd, tests/macedonia_cities_test.gd** za novi broj slotova i handoff.

Postojeće lokalne izmene i oba stash unosa ostaju. Nije bilo commit/push/reset operacija. Raniji nivoi, viewport, položaj igrača, oružja i priča o belim kuglama ostaju sačuvani.

## Preostalo

Implementacioni opseg 72–99 je završen. Potrebni su ljudska procena čitljivosti i težine sva tri minibosa, duža kampanjska sesija sa različitim nadogradnjama i duži GTX 1050 Ti test radi retkih zastajkivanja. Završni boss i završetak nivoa 100 namerno ostaju isključivo autoru igre. Ljudsko playtestovanje nije sprovedeno niti se automatizovani prolazi predstavljaju kao takvo.
