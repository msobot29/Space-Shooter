# Downgrade primarnih oružja i BRIMSTONE charge — 3. novembar 2026.

## Audit i odluka o hijerarhiji

Zatečeni `take_damage()` je spuštao samo skriveni `damage_level`: Triple (6) → Double (3) → Single (0). Nije gasio Arc, Plasma ili `nm_weapon`, pa su sva četiri napredna primarna oružja mogla da ostanu opremljena posle smrti. Arc i Plasma nisu imali postojeće downgrade veze; Tesla i Prism su story nagrade, takođe bez sopstvenih grade-ova.

Za proširenje je uzet **postojeći F4 redosled izbora**, sada zajednička konstanta `PRIMARY_GRADES`:

**Abyssal Prism → Tesla Resonator → Plasma Cannon → Arc Lightning → Triple Shot → Double Shot → Single Shot.**

To je nova definicija veza iznad Triple, zasnovana na zatečenom UI redosledu, a ne tvrdnja da su te downgrade veze već postojale. To je eksplicitna radna pretpostavka implementacije; korisnik nije posebno potvrdio poslato pitanje o hijerarhiji. Cene nisu korišćene kao rang: Arc košta 3200, Plasma 2500, Double 540, Triple 1580 odnosno postojeću razliku cene. Ni cena ni damage nisu menjani.

Jedan stvarni gubitak života poziva jednu centralnu demociju. Skriveni rezervni `damage_level` se ne spušta dodatno kada je aktivno napredno oružje. Arc → Triple postavlja stvarni Triple, a ne proizvoljni raniji rezervni Single. Ostaju postojeće kazne Speed −1, ROF −1, Extra Bullets −1 uz minimum 0. God Mode, Shield i invulnerability sprečavaju sve te kazne. Dodatni callback nakon nula života više ne smanjuje živote ili opremu.

`nm_weapons_unlocked` se ne dira. Postojeći 8/9 izbor trajno stečenih story oružja ostaje moguć; nije uvedeno novo zaključavanje ponovnog izbora ili novi izvor njihove kupovine. Dakle kazna menja trenutno opremljeno oružje, dok trajno posedovanje i postojeće kontrole ostaju.

## Punjenje i šteta

| Igračev stvarni kill | Charge |
|---|---:|
| Regularni protivnik | +1 |
| Croatian tank kind 1, Coral Colossus kind 4, Orichalc Sentinel kind 7 | +3 |
| Miniboss | +10 |
| Final Guardian na 25, 50 ili 71 | +20 |

Maksimum je **50/50**. T zahteva trajni unlock, level ≥1 i punu skalu; potroši svih 50 i uključi postojeći efekat na **4/8/12 sekundi**. Nema vremenskog cooldown-a, pasivnog punjenja, čuvanja viška ili više uskladištenih aktivacija. Dok je efekat aktivan, nema dobijanja charge-a ni od direktnih ni od splash kill-ova. Pause i debug meniji zamrzavaju obradu.

Kill kredit je u postojećim centralnim putanjama uklanjanja regularnih neprijatelja i bossova, nakon smrtonosnog HP/armor pogotka. Flag na objektu sprečava ponovljeni charge kredit; offscreen retreat/cleanup ne poziva taj put. Živi ili već kreditirani objekat ne daje bodove. Zadržani su Tesla/Prism per-volley hit setovi, existing Arc/Plasma pogodak i ista dodela score/Scrap/drop-ova.

Direktna šteta ostaje **1,75×**, fire eksplozija **75 px** i **30% originalne osnovne štete**. Splash nema direktno poreklo i ne stvara sledeću eksploziju, ali njegova legitimna smrt može da donese jedan kill kredit kada sposobnost nije aktivna. Red eksplozija ostaje ograničen na osam obračuna po frejmu; višak čeka naredni frejm.

HUD ispod Shield-a prikazuje narandžastu charge skalu 0/50–50/50 i **T — BRIMSTONE READY 50/50**. Na aktivaciji charge bar postaje prazan i ostaje na 0/50; preostalo aktivno trajanje je tekst, ne lažno punjenje skale. Nema cooldown teksta. Shield je i dalje R, BRIMSTONE T.

## Level 51 — stvarno dodata završna proba

U auditovanom kodu nije postojao 20-enemy Final Trial: `complete_survival()` je odmah na 600 s trajno otključavao skill. Zato je traženi izuzetak sada implementiran, a ne samo naknadno promenjen postojeći trial timer.

Prvih **600 aktivnih sekundi**, svih pet faza, horde sastav/cap i progress-only HUD ostaju. Ako BRIMSTONE još nije trajno stečen, na 100% se zaustavljaju dotadašnji spawn ticket-i i uklanjaju dotadašnji borbeni objekti, prikazuje **PRESS T TO ACTIVATE BRIMSTONE**, daje privremenih **50/50**, ali `brimstone_unlocked` ostaje false. Nema neprijateljskog napada dok igrač čeka T.

T potroši privremeni meter i pokrene tačno **20 postojećih regularnih protivnika** (kinds 0/2/3/5), kroz isti scheduler kratkih burst-ova i postojeće formacije/HP/napade/smrti/nagrade. Efekat ostaje aktivan dok ne poginu svih 20, bez normalnog isteka ili punjenja. Trial protivnici ne odlaze retreat putanjom, da ne bi ostali nedostupni obavezni kill-ovi.

Tek uspeh svih 20 trajno otključava level 1, gasi privremeni efekat i vraća normalan charge na **0/50**. Stari completed-Level-51 save-ovi/permanent unlock-i ostaju važeći i ne primoravaju igrača da ponavlja novu prvu probu. Replay sa već stečenim skill-om i dalje završava survival na 600 s. Nema novih orb nagrada.

Novi `brimstone_trial` checkpoint nastavlja na poruci sa privremenih 50/50. Ako je igrač izgubio sve živote tokom probe, Continue otvara postojeći retry Shop; kupovine čuvaju trial checkpoint, a izlazak vraća celu probu od 20 protivnika bez ponavljanja 600 s. Jednokratni Scrap grant ostaje isti i ne može ponovo da se dobije. Delimično odigrana proba se restartuje kao celina, po checkpoint modelu; ne čuva se raspored pojedinačnih živih protivnika.

## Save/Continue i debug

Save format ostaje verzija 1 sa opcionim `brimstone_charge` integer poljem 0–50 i `brimstone_trial_shop` flagom. Stari save bez charge-a dobija 0 u memoriji. Nevažeći tip/opseg odbija se. Običan život, respawn, novi nivo, boss, retry i učitavanje ne oduzimaju stečen charge. Novi campaign run počinje sa 0, kao ostali resursi novog pokušaja.

Postojeća checkpoint čuvanja sada uključuju charge. Potrošnja T se odmah upisuje kao promena samo tog polja postojećeg validnog checkpoint-a, bez promene njegove rute/boss faze. Povratak iz igre u meni i običan zahtev za zatvaranje prozora čuvaju preostali charge; zatvaranje glavnog menija pre Continue-a ne može prepisati neučitanu vrednost nulom. Nema disk upisa za svaki kill. Prinudno ubijanje procesa bez normalnog zatvaranja može izgubiti charge posle poslednjeg checkpoint-a/flush-a; nije uveden poseban crash-journal.

Sva čuvanja poštuju `debug_run`, `debug_session_active()` i `campaign_loading`. Debug Level Select test opcija za BRIMSTONE daje samo u memoriji unlock +50/50, a RETURN TO CAMPAIGN vraća originalni charge i napredak. Public debug politika nije menjana. Developer save i kontrole nisu otvarani za test upis.

## Izvršeni QA

Godot **4.7.2 stable**, Windows, Compatibility renderer, GTX 1050 Ti. Svi završni suite-ovi imaju 0 failures; brojke predstavljaju provere, ne zasebne test fajlove.

| Suite | Provere |
|---|---:|
| Nova Combat Charge / sedam downgrade oružja | 293 |
| Ship Status | 523 |
| Upgrade Toggle | 572 |
| Weapon System | 816 |
| Destruction sa before/after baseline poređenjem | 7209 |
| Reactive Armor sa baseline poređenjem | 1016 |
| Campaign Save | 67 |
| BRIMSTONE mission i trial | 67 |
| Montenegro Travel | 63 |
| Campaign Geography | 202 |
| Podgorica Intro | 57 |
| Survival Director | 2036 |
| BRIMSTONE Skill | 959 |
| Survival Retry Shop | 117 |
| Macedonia, uključujući svih šest redosleda | 890 |
| Debug Level Select | 1879 |
| **Ukupno, 16 Godot suite-ova** | **16766** |

Posebno: **6 OS-restart provera** (write proces 1, read proces 5) potvrđuju 25/50, skill level 2, Prism/Bitola 52, Scrap 888, neizmenjen checkpoint pri Continue-u i Prism → Tesla posle smrti; **6 Python packaging testova** prolazi. MCP pun vizuelni/stress scenario: **57 provera**, finalni ponovljeni HUD scenario: **39 provera**, oba bez engine/script grešaka. Ove ponovljene GUI provere ne sabiraju se kao 96 jedinstvenih slučajeva. Snimljeno je **26 PNG slika**, uključujući 720p/1080p/portrait, 0/25/49/50, sva tri trajanja, obe nove smrti i trial ready/active/victory.

Tri 600 s simulacije sa snažnim brodom, početnim charge-om 0 i normalnim kill punjenjem:

| Oružje | Aktivacije | Kill-ovi | Spawn ukupno | Peak active / visible | Peak hostile bullets |
|---|---:|---:|---:|---:|---:|
| Triple | 15 | 1042 | 1440 | 65 / 65 | 9 |
| Arc | 14 | 860 | 1274 | 65 / 64 | 10 |
| Plasma | 11 | 663 | 1141 | 65 / 64 | 10 |

Svi su završili na 600 aktivnih sekundi sa živim brodom i bez duplog unlock-a. To su test replay-i sa prethodno stečenim skill-om; zasebni testovi pokrivaju novu prvu probu.

### FPS i ograničenja

GUI stress: 1 s zagrevanja +5 s merenja po slučaju, svi tipovi 0–9, najviše dva oklopljena, stalno dopunjavanje živih protivnika, max ROF/Extra/Speed, BRIMSTONE level 3, nepovrediv test pilot. Brojevi su stvarno vidljivi, ne teorijska veličina wave-a. Fixture namerno kombinuje regione i stalno vraća broj protivnika; to nije izmena stvarnog direktora ili tvrdnja o odigranom ljudskom run-u. CPU kolona meri update i dopunjavanje, bez celog GPU frejma.

| Oružje / broj | Peak visible | Prosečan FPS | p95 frame ms | Najduži frame ms | p95 update ms |
|---|---:|---:|---:|---:|---:|
| Tesla / 40 | 40 | 55.96 | 22.797 | 33.580 | 2.364 |
| Tesla / 50 | 50 | 46.38 | 27.015 | 29.621 | 2.911 |
| Tesla / 60 | 60 | 40.76 | 29.897 | 33.939 | 3.220 |
| Tesla / 65 | 65 | 39.10 | 32.003 | 37.960 | 3.510 |
| Triple / 65 | 65 | 46.90 | 25.009 | 30.680 | 3.071 |
| Prism / 65 | 65 | 52.95 | 22.124 | 33.336 | 2.410 |

**Stabilnih 60 FPS pri 65 u ovom mešovitom stress-u nije potvrđeno.** Nisu snižavani realni horde cap-ovi, damage, HP ili broj neprijatelja da bi se sakrio rezultat. Rendering/efekti takvog scenarija ostaju za dodatnu optimizaciju; nema potvrđenog before/after FPS dokaza da je problem nov u charge obračunu. Zadržan je i ekstremni profil sa neograničenim oklopljenim sastavom u `performance-unrestricted-heavy.json`.

Zaseban istovremeni kill/splash test za 40/50/60/65 protivnika prolazi sa tačnim kill/score/charge brojevima i 5/7/8/9 obračunskih frejmova bez rekurzije; zbirno CPU vreme tih obračuna bilo je **1,707–5,033 ms** u završnom run-u. To nisu render FPS podaci. Raw zapisi: `build/combat-charge-qa/stress.json`, `performance.json`, `*-final.log` i MCP JSON.

Boss-only nivo sa praznim meterom nema izvor punjenja do kill-a bossa: donosi 20, odnosno 10 za minibossa, pa sam po sebi ne omogućava novu aktivaciju od nule. Nije dodato pasivno punjenje. Charge zato treba sačuvati iz prethodnih nivoa.

CLI testovi zadržavaju postojeću Windows poruku `Failed to read the root certificate store`, uz exit 0 i bez GDScript grešaka. Novi distributivni export nije pravljen; dependency kopiranje i allowlist prošireni su i testirani. Nema dugotrajnog ljudskog balance playtest-a cele kampanje.

## Fajlovi, snimci i bezbednost

Gameplay/UI: `main.gd`, novi `combat_progression.gd`, `debug_level_select.gd` (test opcija +50/50). Packaging: `tools/build_playtest.py`, `tests/test_build_playtest.py`. Nova suite: `tests/combat_charge_test.gd`. Ažurirane regresije: `brimstone_test`, `brimstone_skill_test`, `macedonia_test`, `survival_director_test`, `weapon_system_test`, `upgrade_toggle_test`, `survival_retry_shop_test`, `podgorica_intro_test`. Dokumenti: README, ovaj dokument, NORTH_MACEDONIA i DEBUG_LEVEL_SELECT. Audit, profili i fixture-i su pod ignorisanim `build/combat-charge-qa/`.

Snimci: [0/50](../build/combat-charge-qa/charge-0-720x960.png), [50/50 READY](../build/combat-charge-qa/charge-50-720x960.png), [12 s aktivno, prazan charge bar](../build/combat-charge-qa/active-level3.png), [trial ready](../build/combat-charge-qa/trial-ready.png), [trial active](../build/combat-charge-qa/trial-active.png), [trial uspeh](../build/combat-charge-qa/trial-victory.png), [65 protivnika](../build/combat-charge-qa/stress-65-weapon5.png).

Grana ostaje `main`, HEAD `efa2d97`. Hash-evi stvarnog campaign save-a, kontrola, `project.godot` i geografskih podataka jednaki su početnim. `debug_level_select.gd` ima namernu jednolinijsku dopunu test punjenja; ostatak njegovog sandbox mehanizma ostaje. Oba stasha su sačuvana. Ranije nepotvrđene promene nisu resetovane. **Nema commita ni pusha.**
