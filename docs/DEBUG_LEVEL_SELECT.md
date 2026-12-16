# Debug Level Select 2.0

## Dopuna: odobreni nivo 100

Aktuelni meni uključuje Srbiju i svih 100 slotova. Nivo 100 više nije RESERVED: njegov izbor prikazuje devet razvojnih prečica za pravi završni susret (pipci 0/590 s, HQ radio, glava 0/290 s, isporuka, Shield/Health, žrtvovanje, epilog). Prečice koriste isti produkcioni tok i postojeću izolaciju čuvanja; nisu dostupne običnim igračima u javnim izdanjima. RETURN TO CAMPAIGN vraća originalno stanje. [Implementacija, korekcija treće kugle i provereni rezultati](final_encounter_report_sr.md).

Detalji i brojke ispod opisuju raniji razvoj menija za prvih 71 nivo.

F2 otvara i zatvara razvojni meni. ESC ga zatvara bez pokretanja nivoa. Četiri kartice obuhvataju svih 71 nivo; liste gradova mogu da se skroluju. Klik na nivo menja izbor, a **START LEVEL** pokreće test. Strelice menjaju izabrani nivo i automatski skroluju do njega; Enter pokreće nivo i kada native dugme ima fokus. Tab/Space omogućavaju standardnu navigaciju kroz kontrole.

Meni prikazuje region, grad, broj nivoa i oznaku MISSION / MINIBOSS / GUARDIAN / SURVIVAL. F2 je dostupan i iz glavnog menija, mapa, Shop-a i završnih ekrana. Zadržana je postojeća zabrana tokom aktivnog leta i Podgorica uvodnih replika, da se ne prekida postojeći tok; test Level 51 startuje direktno survival preko postojećeg `start_level()`.

## Rute i pokretanje

Gradovi se određuju iz tekućeg `city_route` i `nm_route`. Već odabrani redosled se čuva. Neodabrani budući slotovi popunjavaju se samo u memoriji radi prikaza svih nivoa; detalji ih označavaju kao simulirani nastavak. To ne znači da je igrač već odabrao ili oslobodio te gradove.

- Croatia: pet blokova po pet nivoa, Zagreb poslednji.
- Bosnia and Herzegovina: pet blokova, Sarajevo poslednji za aktuelni format kampanje. Stari validni save-ovi koje postojeći decoder prihvata sa Tuzlom poslednjom zadržavaju svoj stvarni stari redosled i u debug prikazu.
- Montenegro: Podgorica, survival 51, početak na 0 aktivnih sekundi i 0% razvoja.
- North Macedonia: tri fleksibilna bloka 52–66, zaključani Skopje 67–71; miniboss prati grad, Guardian ostaje 71.

Pokretanje koristi postojeću inicijalizaciju nivoa, borbu, Shop i boss tok. Preskakanje preduslova postoji isključivo u sandbox-u. Ne menja geografski HQ niti rešava ranije dokumentovan nedostatak njegovih stvarnih koordinata.

## Opcije i povratak

- **God Mode:** postojeća zaštita od stvarnog gubitka života; O i dalje radi u razvojnom buildu.
- **Max Weapon Upgrades:** Damage 6, Speed 4, ROF 4, Extra Bullets 8 i Shield level 3. Ne stvara novo oružje; postojeći Arc/Plasma/Tesla/Prism izbor ostaje. Kada je isključeno, naredni debug start koristi opremu sa početka sandbox sesije.
- **Unlock BRIMSTONE for Testing:** uključuje skill sa najmanje level 1 i privremenih 50/50 za neposredno testiranje; isključena opcija ga isključuje samo unutar testa. T, R i trajanja ostaju postojeći; novi charge sistem je opisan u COMBAT_CHARGE.md.
- **RETURN TO CAMPAIGN:** vraća stanje pre prvog debug starta, uključujući nivo, vreme, živote, Scrap, opremu, rute, story flagove, raniju pauzu i korisničke promenljive. Izlazak preko postojećeg Main Menu toka tokom sandbox-a takođe vraća originalnu sesiju.

F2/ESC zatvaranje tokom testiranja samo nastavlja taj test. Za izlazak iz sandbox-a koristi se RETURN TO CAMPAIGN. F3/F4 i ostale postojeće razvojne kontrole ostaju dostupne kada je meni zatvoren.

## Save i release zaštita

Sandbox čuva duboku kopiju promenljivih igre u memoriji. Kampanjski checkpoint, brisanje save-a, trajno BRIMSTONE otključavanje, rezultat i čuvanje kontrola zaštićeni su nezavisnim `debug_session_active()` uslovom. Time ni helper koji resetuje raniji `debug_run` flag ne može da upiše test napredak. Povratak iz sandbox-a ponovo omogućava normalno čuvanje. Zatvaranje aplikacije tokom testa ne upisuje sandbox napredak.

Meni i O/F4 blokirani su u običnim release **i debug export template-ima**. Editor binary ih omogućava. Za izričito odobren tester build, samo u izdvojenoj export konfiguraciji može da se postavi `debug/trusted_level_select=true`; ova putanja je potvrđena zasebnim release template testom. Podržan je i standardni `trusted_debug` feature tag; njegova aktivacija kroz pravi export pipeline nije posebno proverena. Nema komandnog argumenta koji običnom igraču uključuje meni. Produkcioni `project.godot` nije menjan.

## QA — 3. novembar 2026.

Godot 4.7.2, Windows. Nova suite `tests/debug_level_select_test.gd`: **1.879 provera, 0 neuspeha**. Obuhvata klikabilnost svih 71 nivoa, start svakog nivoa, sve minibossove/Guardiane, svih šest NM redosleda, svih 24 Croatia i svih 24 Bosnia redosleda, legacy mapiranje, opcije, pause/damage gate, Game Over → retry Shop → survival, zabranu upisa/brisanja save-a i povratak normalnog čuvanja.

| Suite | Provere, svi bez neuspeha |
|---|---:|
| Debug Level Select | 1879 |
| Ship Status | 523 |
| Upgrade Toggle | 572 |
| Weapon System | 816 |
| Destruction, before/after baseline | 7209 |
| Reactive Armor, before/after baseline | 1016 |
| Campaign Save | 67 |
| BRIMSTONE | 64 |
| Montenegro Travel | 63 |
| Campaign Geography | 202 |
| Podgorica Intro | 57 |
| Survival Director | 2036 |
| BRIMSTONE Skill | 966 |
| Survival Retry Shop | 116 |
| Macedonia | 890 |
| **Ukupno Godot provera u 15 suite-ova** | **16476** |

Posebno: **6 Python testova** za packaging; **51 MCP GUI provera**, bez engine grešaka u završnom prolazu; **16 export-template provera** (5 public release, 5 public debug template, 6 trusted release). Export probe paketi koriste postojeće 4.7.2 template-e i PCK sa aktuelnim skriptama, izolovanu glavnu scenu i bez otvaranja stvarnog save-a. Ovo nije novi distributivni playtest export.

MCP uključuje četiri kartice na 1280×720, 1920×1080 i 720×960, stvarnu GUI event putanju za klikove, F2/ESC, strelice/Enter pri fokusu dugmeta, opcije, Start i povratak. Sačuvano je 14 PNG snimaka. Postojeći stretch/aspect režim zadržava uspravno igralište; viewport snimci predstavljaju njegov sadržaj, bez desktop letterbox prostora. Nije sproveden zaseban FPS benchmark za ovaj meni.

Snimci: [North Macedonia — level 71](../build/debug-select-qa/macedonia-guardian-scrolled.png), [Croatia — level 25](../build/debug-select-qa/croatia-guardian-scrolled.png), [720p](../build/debug-select-qa/region-0-1280x720.png), [1080p](../build/debug-select-qa/region-1-1920x1080.png), [portrait](../build/debug-select-qa/region-3-720x960.png). Logovi, fixture scene, export probe i početni hash-evi: `build/debug-select-qa/`.

U CLI okruženju ostaje postojeća Windows poruka `Failed to read the root certificate store`; testovi imaju exit 0. Početni editor import dodatno nije mogao da snimi globalni editor settings fajl izvan workspace-a; zbog toga nije ponavljano menjanje tih postavki. Završni MCP nema prijavljene script/engine greške.

Izmenjeni/dodati fajlovi ovog zadatka: `main.gd`, `debug_level_select.gd`, `tests/debug_level_select_test.gd`, `tools/build_playtest.py`, `tests/test_build_playtest.py`, ovaj dokument i README link. Ranije nepotvrđene promene ostaju. Stvarni save, kontrole, `project.godot`, geografski podaci, `brimstone.gd` i oba stasha proveravaju se hash-evima/spiskom. Nema commita ili pusha.
