# Developer God Mode — Screen Wipe

Implementirano 7. novembra 2026, Godot 4.7.2.

## Korišćenje i autorizacija

**O** uključuje/isključuje postojeći God Mode. **G** pokreće jedan cyan/white screen wipe, samo uz developer autorizaciju i aktivan God Mode. **F2** ostaje Debug Level Select. G nije bio zauzet u kodu ni u pročitanim trenutnim korisničkim prečicama; postojeći FIRE je korisnički podešen na B.

Koristi se ista autorizacija kao za postojeći F2: editor ili eksplicitno odobren `trusted_debug`/`debug/trusted_level_select`. Običan release ili samo debug export template ne daju pristup. Pravi release izvršni fajl testiran je zasebno: `editor=false`, `debug=false`, screen wipe blokiran čak i sa ručno postavljenim `god_mode=true`.

Jedan pritisak pokreće jedan talas. Keyboard echo i pokušaji ponovne aktivacije tokom talasa se odbijaju. G ne radi tokom pauze, uvoda, Shopa, dijaloga, Game Over-a ili zatvorenih borbenih faza. U običnoj igri postojeće korisničke prečice se ne prepisuju. Eventualna stara korisnička G komanda potisnuta je samo tokom autorizovanog God Mode-a.

## Talas i eliminacije

Originalni efekat traje 0,60 s: polazi ispred broda, širi se do granica stvarnog polja i putuje naviše. Ima belu centralnu liniju i cyan/plave slojeve, bez shader-a, dodatnih čestica ili node-a po neprijatelju. Razlikuje se od narandžastog BRIMSTONE crescent-a. Diskretan hint `G — SCREEN WIPE` stoji ispod zone broda, izvan gornjeg HUD-a.

Na aktivaciji se pamte reference trenutno aktivnih, pristiglih/admitted neprijatelja. Nepristigle podgrupe (`nm_waiting` ili budući `delay`) i naknadno stvoreni neprijatelji nisu deo tog pritiska. Oni i dalje moraju normalno da pristignu. Već uništene reference se preskaču.

Front talasa koristi postojeći `apply_enemy_weapon_damage()` i njegove armor/death/kill-credit callbackove. Najviše tri obična neprijatelja obrađuju se po koraku, što raspoređuje lomljenje ploča, zvukove, nagrade i efekte. U izuzetno velikoj aktivnoj grupi obrada može potrajati nešto duže od same animacije; sledeći pritisak čeka završetak obrade. Postojeće lagane smrti i ograničenja broja efekata ostaju očuvani.

Aktivni miniboss/Guardian prolazi postojeći God Mode damage put: Shield HP, broj štitova i HP se pravilno prazne, a zatim slede normalna smrt, orb nagrade, reward cleanup, Shop i napredovanje. Boss nastao tek posle početka talasa nije automatski pogođen. Hostile projektili se čiste pri aktivaciji i tokom talasa.

G nigde ne povećava broj nivoa, broj talasa, brojač oslobođenih gradova ili misijski tajmer. Postojeći scheduler prepoznaje stvarne smrti i nastavlja Wave 1 → Wave 2 → naredni nivo/boss. Shop, mapa, putovanje i priča ostaju obavezni.

## Posebne misije

- **Level 25/50/71:** postojeći callbackovi zadržavaju prvi, drugi i treći beli orb. Testirano je i odsustvo ponovljene boss nagrade.
- **Level 51:** G ubija aktivne survival neprijatelje, bez promene development tajmera. U stanju čekanja obaveznog T aktiviranja G je blokiran. Kada je stvarni trial aktivan, njegovih 20 neprijatelja mogu se očistiti kroz iste kill-credit callbackove i prirodan mission completion.
- **Level 100 siege:** aktivne tentacle sekcije i normalni neprijatelji mogu se uništiti. Tentacle replacement koristi postojeći četvorosekundni mehanizam. Tajmer od 600 aktivnih sekundi se ne preskače.
- **Level 100 head survival:** čisti projektile i eventualne aktivne neprijatelje, bez preskakanja 300 sekundi.
- **Level 100 delivery/cinematics:** G je blokiran. Tek u već otključanoj završnoj `battle` fazi prazni oba bara i poziva postojeći `transition("charge")`. Dijalogu Captain/Crew, jurišu, žrtvovanju i završetku i dalje upravlja originalni state machine. Nema upisa pobede pri samom pritisku G. F2 phase shortcuts ostaju preporučeni način brzog testiranja scena.

## Save i scoreboard zaštita

Uključivanje O sada prvo poziva postojeći reverzibilni F2 snapshot i označava celu sesiju kao debug. G ima i dodatnu zaštitu za God Mode uključen preko F2. Postojeći `debug_run`/`debug_session_active` guardovi blokiraju normalne kampanjske upise, orb persistence i High Scores.

Scrap, score, orbovi i BRIMSTONE charge i dalje se dodeljuju jednom kroz stvarnu borbu, ali samo unutar privremene sesije. Isključivanje O ne uklanja debug oznaku. Povratak kroz postojeći debug Return/Main Menu put vraća prethodni snapshot; prethodni campaign save nije zamenjen ubrzanim napretkom. Zato je za normalno trajno igranje potrebno izaći iz debug sesije. Ovo nije novi trajni campaign checkpoint sistem.

Stvarni lokalni `campaign_save.cfg` ostao je SHA-256 `B4B4E0080AD1264D73B6E5E8BDBB7683CE1EF33EB9F093FCA50926D41AB94A22`. Oba Git stasha ostaju prisutna. `project.godot` i `final_encounter.gd` identični su početnim kopijama ove izmene. Bez reset/restore/staging/commit/push operacija.

## QA rezultati

| Provera | Rezultat |
| --- | --- |
| Screen wipe: kontrole, echo, pauza, dva talasa, završetak nivoa, tank, bossovi, orbovi, mape, save izolacija, Game Over, Levels 51/100 | 84 provere, 0 neuspeha |
| Bosnia normalna progresija i sva 24 redosleda | 17.473 provere, 0 neuspeha |
| Srbija: svih šest redosleda | 150 provera, 0 neuspeha |
| Final encounter regresija, uključujući stvarne tajmere/state machine | 424 provere, 0 neuspeha |
| Render i promena veličine prozora: 720p, 1080p, portrait | 6 provera, 0 neuspeha |
| Godot MCP vizuelni prolaz istih prikaza | 6 provera, 0 neuspeha |
| Pravi public release: developer zaključavanje | PASS |

Screen wipe test zaista prolazi Mostarov blok 26–30 koristeći G, postojeće talase, pre-boss Shop, bossa, reward cleanup i povratak na mapu. Makedonski i srpski miniboss callbackovi provereni su i do otključavanja Skoplja/Beograda. Game Over nakon isključenja O zadržava debug zabranu rezultata i omogućava postojeći povratak u originalni run.

Godot MCP projekat pokrenut je, izlaz pregledan i zatim zaustavljen. Nema runtime script grešaka u završnim prolazima. Ostaju prethodna upozorenja o integer division/shadowing-u i Windows certificate-store poruka. Početne greške QA fixture-a/pakovanja ispravljene su; zaostali sopstveni testni procesi zatvoreni su, bez zatvaranja korisnikovih Godot instanci.

## Izmerene performanse

GTX 1050 Ti, OpenGL Compatibility, editor izvršni fajl bez priključenog debuggera. Izolovana stvarna srpska mešovita formacija, 90 renderovanih frejmova po prikazu od početka talasa; najviše tri smrti po koraku. PNG kodiranje je isključeno iz merenih vremena.

| Prikaz | Prosečni FPS | Najniži opaženi FPS | p95 frejm | Najveći frejm | Najveći CPU gameplay korak |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1280×720 | 61,4 | 59,4 | 16,79 ms | 16,85 ms | 2,74 ms |
| 1920×1080 | 61,6 | 59,2 | 16,79 ms | 16,90 ms | 1,59 ms |
| 720×960 | 61,7 | 59,5 | 16,76 ms | 16,80 ms | 1,57 ms |

Ovo je kratak deterministički test, ne release benchmark cele kampanje. Raniji renderovani prolaz imao je maksimum 20,91 ms. MCP sa debuggerom imao je maksimum 35,89 ms na 1080p, iako je prosečno bio oko 60 FPS. Zato se ne tvrdi da su svi mogući FPS zastoji otklonjeni. Headless funkcionalni prolaz od 1.400 CPU uzoraka imao je p95 0,378 ms i maksimum 1,976 ms, ali se ne koristi kao rendering/FPS rezultat.

## Snimci i fajlovi

- [Cyan/white talas, 720p](../build/screen-wipe-qa/wave-1280x720.png)
- [Talas, 1080p](../build/screen-wipe-qa/wave-1920x1080.png)
- [Portretni prikaz i developer hint](../build/screen-wipe-qa/wave-720x960.png)
- [Mešovita formacija pre aktivacije](../build/screen-wipe-qa/dense-1280x720.png)
- Rezultati i logovi: `build/screen-wipe-qa/`, posebno `report.json`, `headless.log`, `render-report.json`, `mcp-render-report.json`, `public-lock.log`, `bosnia-regression.log`, `serbia-regression.log`, `final-regression.log`.

Produkcioni fajlovi: novi `debug_screen_wipe.gd` (i Godot UID), `main.gd`, `debug_level_select.gd`.

QA: novi `tests/screen_wipe_suite.gd`, `tests/screen_wipe_test.gd`, `tests/screen_wipe_visual.gd`, `tests/screen_wipe_visual.tscn`, `tests/screen_wipe_mcp.tscn`, `tests/screen_wipe_public.gd`, `tests/screen_wipe_public.tscn`, `tools/pack_screen_wipe_qa.gd`; dokumentacija i README link.

Nije odigrano svih 100 nivoa ručno niti ceo 15-minutni finalni susret ljudskim playtestom. Za konačnu potvrdu ostaje duži ručni prolaz, naročito ekstremno velike aktivne grupe i kompletan završni cinematic u običnom prozoru. Nepristigle podgrupe namerno zahtevaju novi pritisak kada pristignu.
