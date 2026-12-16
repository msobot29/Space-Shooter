# Level 51 — development debug

Implementirano lokalno 5. novembra 2026, Godot `4.7.2.stable.official.ed1daf0bf`. Bez commita i pusha.

## Korišćenje

U editor/developer buildu otvori **F2 → Montenegro / Level 51 → START LEVEL**. Time se pokreće postojeći izolovani sandbox. Zatvoren F2 meni omogućava prečice:

| Taster | Rezultat |
|---|---|
| **F6** | Dodaje 60 sekundi na `level_time`, odnosno 10% razvoja. Gornja granica je 600. |
| **F7** | Postavlja `level_time` na tačno 594 sekunde, odnosno 99%. |
| **F8** | Postavlja `level_time` na 600 i poziva postojeći `complete_survival()`. |

F6/F7/F8 nisu bili dodeljeni postojećim akcijama. Postojeći prilagođeni korisnički binding se ipak poštuje: ako je neki od ovih tastera zauzet, bira se prvi slobodan F9/F10/F11/F12/F5/F13–F16 i stvarna prečica se prikazuje u F2 meniju i tooltipu. Datoteka podešavanja se ne menja.

Ispod Levela 51 u F2 meniju dodata su dugmad **BRIMSTONE +10%**, **BRIMSTONE 99%** i **BRIMSTONE 100%**. Pre pokretanja sandbox-a i van survival faze ona su onemogućena. Aktivno dugme koristi istu funkciju kao prečica i zatvara overlay da se vidi rezultat. Tasteri ne deluju dok je F2 otvoren; tada se koriste dugmad ili se meni prvo zatvori.

## Ponašanje i zaštita

- Autorizacija zahteva postojeći developer gate **i aktivnu F2 sandbox sesiju**. Sam `debug_run=true`, editor binary ili obična Level 51 kampanja nisu dovoljni.
- Dopušteno samo za živog igrača, `level == 51`, `state == "playing"`, `brimstone_trial_stage == 0`, bez završene misije, pauze ili F4 menija. Otvaranje F2 zadržava postojeće zamrzavanje gameplay vremena. Ako je igra već pauzirana, ni dugmad ne preskaču napredak.
- Menja se isključivo postojeći `level_time`. `BRIMSTONE.DURATION` ostaje **600 sekundi**; nema dodatnog timera ili odvojenog procenta.
- Preskok čisti zakazane spawn tickete i najave, zadržava žive protivnike i postavlja naredni director interval prema novoj fazi. Ne izvršava petlju propuštenih talasa. Naredna aktivna igra koristi iste normalne kapacitete, burst ograničenja i pravila najave kao ranije.
- F8 i F6 koji dosegne 600 koriste postojeću završnicu: polumesec iza broda → Scientist → Captain → tooltip → eksplicitni T → svih 20 protivnika → neograničen trial efekat do poslednjeg ubistva → completion. N koristi postojeći Podgorica–Velebit HQ let, HQ razgovor i makedonski izbor gradova. Ponovljeni taster i key auto-repeat ne resetuju završnicu.
- U običnim Windows release **i debug export template-ima** nove kontrole su isključene. Izričito odobrenom tester buildu može se u njegovoj zasebnoj konfiguraciji uključiti postojeći `debug/trusted_level_select=true`. Ovaj zadatak ne uključuje tu postavku u produkcionom projektu. Postojeći `trusted_debug` feature gate ostaje; novi export test proverava eksplicitnu setting putanju.
- Postojeći sandbox snapshot izoluje lažni razvoj, trial i story unlockove. Checkpoint, trajni BRIMSTONE unlock, charge, brisanje save-a i čuvanje kontrola zaštićeni su nezavisnim session guardom. RETURN TO CAMPAIGN vraća prethodno stanje. Zatvaranje aplikacije tokom sandbox-a ne snima lažni napredak.

## QA

**19 Godot regresionih paketa: 19.859 provera, 0 neuspeha.** Novi `brimstone_development_test.gd` doprinosi sa 126 provera; prethodnih 18 paketa prolazi sa 19.733. Testovi pakovanja: **6 Python testova, svi prolaze**. `git diff --check` prolazi.

Novi paket proverava +60 sekundi, tačnih 594, prelazak na 600 nakon šest aktivnih sekundi, pauzu unutar tog intervala, F6 clamp na 600, F8, sva tri dugmeta, odbacivanje starih spawn redova bez catch-up navale, F2/F3/F4, sve zabranjene faze, druge nivoe, key repeat i zamenske prečice.

Normalna završnica kroz stvarne input handlere prolazi do svih replika, T, 20 protivnika, pobede, HQ povratka i makedonske mape. Test namerno resetuje `debug_run` flag i pokušava save/unlock/charge/erase/controls upise: sandbox session i dalje blokira sve upise. Izolovani početni campaign i controls fajlovi ostaju identični bajt po bajt, a unlock fajl ne nastaje. Izlazak vraća originalni nivo, vreme, score, Scrap, bindings i story stanje.

**Godot MCP** pokrenuo je `brimstone_development_visual.tscn`: **126 provera, 0 neuspeha**, 24 PNG snimka na 1280×720, 1920×1080 i 720×1280. Pregledani su F2 meni, raspored dugmadi i polumesec; očuvano je postojeće portrait skaliranje.

Provera trenutnih produkcionih skripti u izolovanim PCK paketima sa postojećim Godot 4.7.2 Windows export template-ima:

| Okruženje | Provere | Rezultat |
|---|---:|---|
| Običan release template | 9 | Sve zaključano, 0 neuspeha |
| Običan debug template | 9 | Sve zaključano, 0 neuspeha |
| Release sa eksplicitnim trusted settingom | 10 | F6/F7/F8 i sandbox rade, 0 neuspeha |

Ovih 28 export provera su dodatne; ponovljene renderovane provere nisu sabrane kao novi jedinstveni slučajevi. Nije pravljen novi puni distributivni Windows playtest build. Poseban FPS benchmark nije rađen: nema promena renderera, borbenog balansa ili skill charge pravila. CLI i dalje prijavljuje postojeću Windows certificate-store poruku; završni testovi imaju exit 0 bez GDScript parse/runtime grešaka.

Artefakti su u ignorisanom `build/brimstone-development-qa/`:

- [F2 meni](../build/brimstone-development-qa/menu-1280x720.png)
- [Portrait meni](../build/brimstone-development-qa/menu-720x1280.png)
- [Stvarni polumesec posle F8](../build/brimstone-development-qa/crescent-1920x1080.png)
- [Godot regresije](../build/brimstone-development-qa/regression-report.json)
- [MCP provere](../build/brimstone-development-qa/visual-report.json)
- [Export gate provere](../build/brimstone-development-qa/export-report.json)

## Datoteke i očuvanje rada

Izmenjeno: `debug_level_select.gd`, `main.gd`, `tools/build_playtest.py`, `tests/test_build_playtest.py`, `README.md`. Dodato: `tests/brimstone_development_test.gd`, `tests/brimstone_development_suite.gd`, `tests/brimstone_development_visual.tscn`, ovaj izveštaj. Build provera uključuje novi paket i njegov shared suite.

Stvarni korisnički save fajlovi nisu korišćeni. Testovi rade samo sa svežim profilima u `build/`. Produkcioni `project.godot`, export postavke, geografija, normalno trajanje misije i oba Git stasha ostali su neizmenjeni u ovom zadatku. SHA-256 `project.godot`: `242BAC03CD21B61C1F33B9E076A654FD259F3CDE9A2DA418B92B640E990AACE1`. Prethodne nepotvrđene izmene su očuvane.
