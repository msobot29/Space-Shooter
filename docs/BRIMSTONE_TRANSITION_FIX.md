# Level 51 — ispravka završetka i završne probe

Godot 4.7.2, lokalna izmena od 5. novembra 2026. Bez commita i pusha.

## Potvrđen uzrok restartovanja

Problem je bio u zajedničkom post-level input handleru, a ne u čuvanju sandbox-a. U stanju `brimstone_complete`, Enter/KP Enter je pozivao `retry_podgorica()`, koji je preko `start_podgorica()` ponovo pokretao Level 51 sa vremenom 0. Povratak u HQ bio je dostupan isključivo preko N; automatski nastavak nije postojao. Isto pogrešno grananje važilo je i za normalnu kampanju.

Posebna reprodukcija sa stvarnim F2 sandbox launch-om i Enter događajem daje:

- Pre ispravke: `state=playing level=51 time=0.0`.
- Posle ispravke: `state=nm_return level=51 time=600.0`.

Dokazi: `build/brimstone-transition-qa/reproduce-before.log` i `reproduce-after.log`.

Pronađen je i odvojen problem izolovane vremenske linije: novo F2 pokretanje Levela 51 zadržavalo je makedonske story flagove prethodnog testiranja/napredne kampanje. To je moglo da preskoči HQ debriefing preko `nm_story_done`. Novi sandbox Level 51 sada resetuje samo svoju makedonsku vremensku liniju. Povratak iz sandbox-a i dalje vraća originalni napredni grad, oružje i flagove.

## Novo ponašanje

Normalni razvoj i polumesec ostaju na istom pragu od 600 aktivnih sekundi. I dalje se koristi isti postojeći cinematic, bez dodatnog timera razvoja ili dodatnih combat talasa.

Nakon završetka polumeseca slede tri puna oblačića, svaki postojećih 4,5 sekundi:

1. Resistance Scientist: **The weapon is ready!**
2. Captain: **We're coming to pick it up!**
3. Captain: **Time to mop up the rest of them!**

Tek zatim se pojavljuje **PRESS T TO ACTIVATE BRIMSTONE**. Bez T nema protivnika ni automatske aktivacije. T stvara svih **20 protivnika u jednom pozivu**, u pet kolona i četiri reda iznad ekrana. Imaju nulti delay i istovremeno započinju koordinisan ulazak od 1,8 sekundi kroz postojeći sistem kretanja. Donji red ulazi prvi, dok gornji prati istu putanju; nema druge grupe, drugog talasa ili zamena. Zadržani su hrvatski i bosanski normalni tipovi 0/2/3/5, obrada pogodaka, uništenje i splash. Tokom ulaska brodovi prolaze iza HUD trake, pa status ostaje čitljiv.

BRIMSTONE ne ističe tokom probe. Dvadeseto stvarno ubistvo zaustavlja borbu, čisti preostale projektile i prikazuje **OPERATION BRIMSTONE COMPLETE**. Normalna kampanja jednom trajno snima Level 1; debug pokušaj to radi samo u memoriji. Privremeni efekat se uklanja, charge se vraća na standardno punjenje ubistvima, bez cooldown-a. Trajanja 4/8/12 sekundi i percentage HUD nisu menjani.

Completion poruka traje tri aktivne sekunde, zatim automatski pokreće postojeći geografski let Podgorica → Velebit Resistance Base, Hrvatska. **Enter/KP Enter ili N** nastavljaju ranije istim putem. Nijedan od njih više ne poziva retry. Nema prosleđivanja overshoot vremena u let, ponovljenog completion snimanja ili ponovnog starta nivoa.

F2 open/launch, development komande i retry helper ne mogu ponovo pokrenuti već započetu završnicu ili uspešnu misiju. Ponovljeni return pozivi ne resetuju putanju ili HQ razgovor. Uklonjena je i zastarela R prečica koja je sa početne makedonske mape vraćala uspešan Level 51. Namerno novo testiranje preko F2 moguće je izvan zaključane završnice ili nakon eksplicitnog RETURN TO CAMPAIGN.

Po dolasku se koristi istih šest HQ replika o dve bele kugle; Tesla Resonator i Abyssal Prism se otključavaju nakon poslednje replike, zatim sledi izbor gradova Severne Makedonije. Geografija, koordinate HQ i kamera nisu menjani.

## Game Over i save/load

Neuspešna proba sada prati traženi tok **Game Over → Retry Shop → Level 51 od 0% razvoja**. Više se ne vraća neposredno na privremeni trial na 100%. Scrap grant, kupovine, tri početna života i kazne pri smrti koriste postojeće sisteme. Ponovljeni Shop/retry callback ne preskače Shop, ne startuje misiju još jednom i ne dodeljuje novi grant.

Novi neuspeh snima postojeći `survival_retry_shop` checkpoint. Stariji `brimstone_trial` checkpoint sa `brimstone_trial_shop=true` i dalje se učitava, ali ulazi u Shop sa 0% i bez privremenog prototype charge-a. Save format ostaje verzija 1. Sačuvan aktivan trial bez smrti zadržava postojeći model nastavka cele probe od tooltipa. Sačuvan uspešan Level 51 učitava completion ekran i nastavlja u HQ; ne startuje survival.

## QA rezultati

- **20 Godot regresionih paketa: 20.042 provere, 0 neuspeha.** Obuhvaćeni su svih 71 nivo, gradovi, oružja, oklop, destruction, razvoj/charge, save/load, retry Shop, F2 i geografija.
- Novi `brimstone_transition_test.gd`: **166 provera**, uključeno u prethodni zbir. Pokriva normalnu kampanju, F2 iz naprednog makedonskog grada, automatski/Enter/N nastavak, sva tri development preskoka, blokiranje ponovljenih komandi, tačan redosled tri replike, ulazak 20 brodova, pauzu, splash i istovremene smrti, poslednje ubistvo, HQ i makedonsku mapu. Novi i legacy failed-trial save prolaze kroz Shop do 0%.
- Debug test čuva početne campaign/unlock bajtove pre F2, prolazi celu priču i proverava da ostaju identični. RETURN TO CAMPAIGN vraća originalni Level 52, vreme 41,5 s, Bitolu i BRIMSTONE Level 3. Normalni completion/unlock proveravaju se odvojeno u izolovanom profilu.
- **6 Python testova pakovanja prolazi.** Build regresiona lista uključuje novi transition test. `git diff --check` prolazi.
- **Godot MCP:** završni razvojni vizuelni scenario ima **133 provere, 0 neuspeha** i **39 PNG snimaka** na 1280×720, 1920×1080 i 720×1280. Tri rezolucije koriste automatski, Enter i N nastavak. Vizuelno pregledani treći oblačić, ulazak formacije, čitljiv HUD i completion ekran. Screenshotovi uključuju i povratak, HQ i makedonsku mapu.

Artefakti:

- [Regresioni izveštaj](../build/brimstone-transition-qa/regression-report.json)
- [Novi transition test](../tests/brimstone_transition_test.gd)
- [MCP izveštaj](../build/brimstone-development-qa/visual-report.json)
- [Treća replika](../build/brimstone-development-qa/mop-up-1920x1080.png)
- [Ulazak iznad arene, portrait](../build/brimstone-development-qa/trial-entry-720x1280.png)
- [Cela formacija](../build/brimstone-development-qa/trial-720x1280.png)
- [Completion](../build/brimstone-development-qa/complete-1280x720.png)
- [Povratak u Velebit](../build/brimstone-development-qa/return-1280x720.png)
- [HQ](../build/brimstone-development-qa/hq-1280x720.png)
- [Severna Makedonija](../build/brimstone-development-qa/map-1280x720.png)

Nema poznatog nerešenog funkcionalnog problema u testiranom toku. Nije pravljen novi puni Windows release distributivni paket niti poseban FPS benchmark. CLI okruženje ponavlja postojeću `Failed to read the root certificate store` poruku; završni testovi izlaze sa kodom 0, bez GDScript parse/runtime grešaka. Ulazak se tokom prvog dela animacije vidi iza neprozirne HUD trake; time se izbegava prekrivanje statusa, a svi brodovi dolaze iznad ekrana umesto pojavljivanja u formaciji.

## Izmenjene datoteke

- `main.gd`: uspešan nastavak, automatski return, retry/legacy save grane, trial entrance kretanje i HUD sloj.
- `combat_progression.gd`: treća replika, koordinisani spawn/entrance podaci i completion trajanje.
- `debug_level_select.gd`: zaključavanje story faze i izolovani Level 51 timeline.
- `macedonia_flow.gd`: uklanjanje zastarele post-success R replay grane i poruke; postojeći let i debrief ostaju isti.
- `tests/brimstone_transition_test.gd` — nov; prilagođeni `brimstone_ending_suite.gd`, `brimstone_development_suite.gd`, `brimstone_test.gd`, `combat_charge_test.gd`, `macedonia_test.gd`.
- `tools/build_playtest.py`, `tests/test_build_playtest.py`, `README.md`, `docs/BRIMSTONE_ENDING.md`, ovaj izveštaj.

Svi test profili i logovi ostaju u ignorisanom `build/`. Stvarni korisnički save fajlovi nisu korišćeni. `project.godot` ima isti SHA-256 kao pre rada: `242BAC03CD21B61C1F33B9E076A654FD259F3CDE9A2DA418B92B640E990AACE1`. Oba Git stasha i zatečene nepotvrđene izmene su očuvani. Nema commita ni pusha.
