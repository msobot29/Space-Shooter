# Nivo 100 — The Final Sacrifice

Implementirano 7. novembra 2026. u postojećem lokalnom projektu, Godot 4.7.2. Odobreni završni susret zamenjuje prethodno rezervisani slot 100. Prethodnih 99 nivoa nije prepisivano. Ispravka treće bele kugle dodata je na postojećeg Guardiana na nivou 71.

## Faze i pravila borbe

| Deo | Implementacija |
|---|---|
| Tentacle Siege | Tačno 600 aktivnih sekundi; četiri oklopljena ranjiva završetka pipaka. Uništeni završetak daje normalne nagrade i zamenjuje se posle 4 s, prirodnim ulaskom. Broj uništenih pipaka ne završava fazu. |
| Male formacije | Ciklus od 10, 11, 12, 13, 14 i 15 postojećih srpskih neprijatelja; pet kolona, prirodan ulazak odozgo. Sledeća formacija dolazi 20 aktivnih sekundi posle potpunog čišćenja prethodne. Pipci ne blokiraju ovaj uslov. |
| HQ radio | Preostali neprijatelji/projektili se uklanjaju, pipci se povlače; igrač je zaštićen. Oba odobrena naučnikova teksta preneta su doslovno. |
| Otkrivanje glave | Kontrolisan prelaz od 4 s; lice ostaje iznad glavnog koridora za izbegavanje. |
| Giant Head | Tačno 300 aktivnih sekundi. Primarno oružje ne može prerano potrošiti završni HP/Shield. Glava diše, pomera se i ima animirane oči. |
| Isporuka | Doslovni HQ Pilot/Captain dijalog; brod za 3 s prelazi na bliži bezbedni položaj. Uobičajene horizontalne kontrole ostaju. |
| Shield / Health | Oba bara počinju na 1000. Privremeno belo-zlatno oružje troši po 150 sa OBA bara za svaki potpuno povezan puls. Puls traje 0,6 s, razmak početaka je 2,4 s. Sedam uspešnih pulseva, bez dupliranja štete po frejmu; vrednosti se ograničavaju na nulu. |
| Žrtvovanje | Tek kada su oba bara nula: input borbe se isključuje, projektili se uklanjaju, brod puni snop i izgovara se odobreni Captain/Crew dijalog. Brod ubrzava ka glavi uz kontinuirani snop. Udar uništava brod i leviatana, bez respawna ili Game Overa. |
| Završetak | Udar, udarni talasi, fade, tiha originalna proceduralna muzika, memorijal, THE END / ADRIATIC UPRISING; glavni meni i high scores. |

Tajmeri miruju pri pauzi, F2/F4, dijalogu, cinematic prelazima i Game Overu. Granični frejm se skraćuje do 600/300 s; preostalo vreme ne preskače sledeći dijalog. Ubrzani debug koraci ne pokreću petlju za stotine propuštenih talasa.

Svi neprijateljski projektili ovog susreta, uključujući pratnju, koriste brzinu samo po pozitivnoj Y osi. Nema hominga, krivljenja niti naknadnog ciljanja igrača. Brzine su 215/245/275 jedinica/s. Opasni salvi imaju upozorenje 1,15 s; glava koristi sedam traka sa dve susedne prazne trake. Maksimum je 48 aktivnih posebnih projektila. Prethodna logika napada pratnje ne izvršava se u ovom nivou.

## Grafika, oružje i kontinuitet

Leviatan je originalna proceduralna geometrija sa oklopom, bioluminiscencijom, šest očiju i zasebnim pokretnim pipcima. Nisu korišćeni filmski/anime modeli ili teksture. Glava je široka oko 1300 svetskih jedinica u igralištu širine 900, namerno izlazi van kadra. Hitbox svakog ranjivog završetka pipka ima radijus 32; veliki ukrasni koren nije nepravedan hitbox. Postojeći sistemi krhotina, rotacije oklopa, varnica i reakcija na pogodak ponovo se koriste.

Ovo je funkcionalna originalna **proceduralna zamenska grafika**, sa ograničenim detaljima organske anatomije i animacije. Nije predstavljena kao završna ilustracija velike produkcije. Energetski udar koristi ograničen broj fragmenata i prstenova. Belo-zlatni snop i neprijateljski projektili crtaju se tako da projektili ostaju vidljivi. Barovi su pomereni da ne zaklanjaju R/T status.

Three-Orb Weapon je privremena zamena funkcije pucanja samo u završnoj borbi. Ne menja sedam trajnih primarnih oružja, otključavanja, inventar ili BRIMSTONE. Držanje FIRE poštuje kadencu; promašaj/nepovezan puls ne nanosi štetu. R štit i normalni životi ostaju aktivni tokom borbenih faza.

Epilog je doslovno ponuđeni privremeni tekst. Konstanta `EPILOGUE` u `final_encounter.gd` označena je `CREATOR APPROVAL PENDING` i lako se menja. Nije dodata nova mitologija, novi neprijatelj ili nastavak priče.

## Treća bela kugla — šta je nedostajalo

Pre ove izmene, kod je dodeljivao bele kugle na nivoima 25 i 50. Orichalc Sovereign na nivou 71 nije davao treću kuglu, a završetak Severne Makedonije odmah je otvarao srpsku mapu.

Sada Guardian 71 daje tačno jednu kuglu `orb_id = 3` kroz postojeći `drop_white_orb` prikaz. Postojeće bele kugle sa 25/50 ostaju netaknute. Ponavljanje callbacka ili ponovno učitavanje sa već osiguranom nagradom ne daje duplikat. Fizičko sakupljanje trajno osigurava nagradu; izlazak van ekrana i završetak reward prozora imaju oporavak, pa kugla ne može trajno nestati. Posle nagrada sledi 12-sekundni let Skopje → Velebit HQ kroz postojeću geografiju i animaciju putovanja, bez novog priča-dijaloga. Prvi srpski let zatim polazi iz HQ.

Nove oznake `macedonia_white_orb_secured` i `macedonia_white_orb_delivered` čuvaju se odvojeno. Za stara čuvanja koja nemaju ove oznake, a već beleže sva četiri oslobođena makedonska grada, migracija priznaje propuštenu nagradu i isporuku. To je kompatibilna korekcija već završene pobede, bez vraćanja igrača kroz nivo 71. Čuvanja pre te pobede ne dobijaju kuglu unapred. Poreklo treće kugle je time razrešeno tačno prema kreatorovoj ispravci; nema preostalog TODO-a koji bi izmišljao njeno poreklo.

## Čuvanje i F2

Normalan ulazak sa 99, stari `sr_reserved` i običan Continue nezavršene borbe ulaze u pravu fazu `siege`, od 0/600. Nisu dodati velikodušni međufazni checkpointi. Normalni Game Over i Retry ostaju; pobeda se ne upisuje pre završetka stvarnog uništenja i fade sekvence. `final_campaign_completed` i `sr_ending` čuvaju završen status; Continue tada otvara epilog, bez automatskog ponovnog pokretanja 100. Završni bonus i unos istog high scorea zaštićeni su od ponovnog knjiženja.

F2 nivo 100 ima devet razvojnih prečica: siege početak/590 s, HQ, glava početak/290 s, isporuka, Shield/Health, žrtvovanje i kraj. Sve koriste istu produkcionu mašinu stanja. Sandbox vraća originalnu kampanju i ne piše njen save. Public build gate za razvojne alate ostaje.

## Stvarni QA rezultati

| Provera | Rezultat |
|---|---|
| Final encounter suite | **424 provere, 0 neuspeha**; ubrzano simulirano svih 600 + 300 aktivnih sekundi, pauze, talasi, zamena pipaka, vertikalni projektili, prazne trake, R/BRIMSTONE, respawn, oružje, 150/150 šteta, cinematic, retry/save/F2 izolacija, treća kugla i migracija |
| Srbija save / handoff | **162 provere, 0 neuspeha** |
| Svih šest srpskih redosleda | **144 provere, 0 neuspeha**; normalno raspoređivanje 72–99 i prelaz u novi 100 |
| Macedonia regresija | **962 provere, 0 neuspeha**; očekivanja dopunjena odobrenom trećom kuglom i HQ povratkom |
| Postojeći weapon suite | **816 provera, 0 neuspeha** tokom integracije |
| Render/display | **12 provera, 0 neuspeha**: 1280×720, 1920×1080, 720×960; Windowed, Fullscreen i Exclusive Fullscreen; fiksan svet 900×1200 i resizable prozor |
| MCP | Godot **4.7.2.stable.official.ed1daf0bf**, stvarno pokrenuta razvojna capture scena, **4 provere, 0 neuspeha**; bez script/runtime grešaka. Prijavljena su upozorenja iz postojećih modula i testnog nasleđivanja. |

Performanse su merene na stvarnom **NVIDIA GeForce GTX 1050 Ti**, Compatibility/OpenGL. Dvanaest uzoraka po 180 frejmova u siege/head/beam/impact scenama: **60,58–60,89 FPS**, p95 **16,73–16,88 ms**, najsporiji frejm **18,92 ms**. Ovo su kratki, VSync-ograničeni render uzorci sa determinističkim ulazom i zaštitom igrača, ne dokaz 15-minutnog ljudskog igranja ili garancija za svaki računar.

CLI prijavljuje `Failed to read the root certificate store`; testovi završavaju uspešno. Kratko pokretanje glavne scene završilo je bez script grešaka uz upozorenje o dve ObjectDB instance pri izlasku; to nije proglašeno rešenim. Logovi i JSON rezultati su u `build/finale-qa/`, srpski flow/orders rezultati i u `build/serbia-qa/`. Raniji testovi sa privremenim integracionim greškama ispravljeni su i relevantne završne provere ponovljene.

## Snimci

Ukupno 39 PNG snimaka u `build/finale-qa/`: 12 scena u tri rezolucije, F2 i dva snimka treće kugle. Reprezentativni primeri:

- [Pipci](../build/finale-qa/tentacle-siege-1280x720.png)
- [Ogromna glava i projektili](../build/finale-qa/giant-head-survival-1920x1080.png)
- [Belo-zlatni snop i oba bara](../build/finale-qa/three-orb-beam-shield-health-1280x720.png)
- [Oproštaj kapetana](../build/finale-qa/sacrifice-captain-1280x720.png)
- [Nalet broda](../build/finale-qa/sacrifice-ram-1280x720.png)
- [Udar](../build/finale-qa/leviathan-impact-1280x720.png)
- [Epilog](../build/finale-qa/epilogue-1280x720.png)
- [THE END](../build/finale-qa/the-end-1280x720.png)
- [Treća bela kugla posle Guardiana 71](../build/finale-qa/level71-third-white-orb.png)
- [Povratak u Velebit](../build/finale-qa/third-orb-return-to-velebit.png)

## Fajlovi i preostali rad

Novi produkcioni fajlovi: `final_encounter.gd`, `final_encounter_art.gd`, `white_orb_progress.gd`.

Integracije: `main.gd`, `serbia.gd`, `serbia_flow.gd`, `macedonia.gd`, `macedonia_flow.gd`, `debug_level_select.gd`, `README.md`.

QA: `tests/final_encounter_test.gd`, `tests/final_encounter_suite.gd`, `tests/final_encounter_visual.gd`, `tests/final_encounter_visual.tscn`, `tests/final_encounter_mcp.tscn`; dopunjeni `tests/serbia_suite.gd` i `tests/macedonia_test.gd`; ovaj izveštaj i razvojna F2 dokumentacija.

Ostaje ljudsko testiranje pune petnaestominutne borbe: zamor i težina, stvarna mogućnost izbegavanja tokom sedam povezanih pulseva, audio utisak, ukus i detaljnost originalnog stvorenja, jačina svetlosnog udara i konačno odobrenje epiloga. Ručno prevlačenje ivice prozora nije predstavljeno kao obavljen ljudski test; automatizovane promene veličine i modova prolaze. Nisu uvedeni novi napadi, orbovi ili priča mimo odobrenog koncepta.

`project.godot` je identičan početnoj kopiji ovog zadatka (SHA-256 `3F69006C12870DAAAA64746C4D2DF90967061A70AF4F17F0C924AA78DE411DB2`). Ranije lokalne izmene ostaju. Oba postojeća Git stasha su prisutna. Nije izvršen reset, commit ili push.
