# Jedinstveni specijalni napadi minibossova Hrvatske i BiH

Ovaj dokument opisuje trenutnu verziju obrazaca i zamenjuje opis zajedničke lepeze iz prethodnog attack-polish izveštaja. Izgled i rig minibossova ostali su isti.

## Obrazac po gradu

| Postojeći miniboss | Specijalni napad | Jasni prolazi | Bezbedan prozor za centar broda |
|---|---|---|---:|
| ZADAR | Rascepljeni V: dve rangirane lepeze iz centra | Jedan centralni kanal | 88 |
| RIJEKA | Zavesa zvona: dva horizontalna reda | Jedna ravna kapija | 84 |
| SPLIT | Dvostruka klešta: odvojene leve/desne lepeze iz bočnih emitera | Jedan prolaz između krila | 80 |
| OSIJEK | Rečni češalj: tri talasasta reda | Dva stalna prolaza na 34% i 66% arene | 76 po prolazu |
| MOSTAR | Tri kapije mosta: tri odvojena reda | Kapija se pomera sa 47% na 50%, zatim 53% arene | 60 po koraku |
| NEUM | Ukrštene struje: dve zavese koje se kreću pod suprotnim uglovima od 12° | Jedan zaštićen prolaz pri dolasku do broda | 56 |
| BANJA LUKA | Dijamant Vrbasa: dijamantska formacija klizi nadole | Dva vertikalna izlaza na 33% i 67% arene | 52 po prolazu |
| TUZLA | Trokraki lom: tri odvojene lepeze/kompaktna rafala | Dve kapije između tri krila, na 30% i 70% arene | 48 po prolazu |

Brojevi su jedinice postojeće arene, ne širina celog fizičkog otvora između projektila. Oni opisuju dozvoljeno pomeranje **centra broda**, nakon uračunavanja radijusa kolizije i dodatne sigurnosne margine. Rupe između projektila zato su šire od samog broda. Za kose lepeze širina se dodatno računa prema najbližem prilazu putanje, a ne samo prema preseku na jednoj horizontalnoj liniji.

Hrvatska ima šire i jednostavnije prozore od 76–88 jedinica. BiH ima prozore od 48–60 jedinica, uz pokretnu kapiju, suprotne pravce, dijamant ili tri krila. U referentnoj staroj sceni W=900, Y igrača=960 i Y ispaljivanja=395, prethodni zajednički centralni prozor bio je približno 175 jedinica sa istom sigurnosnom marginom. Novi deklarisani prozori su u tom poređenju približno 50–73% uži; stvarna stara širina zavisila je od razdaljine do bossa. Ivice novih redova su namerno usidrene uz granice kapije, tako da broj/sampling projektila ne otvara slučajno znatno šire rupe.

## DANGER i uklanjanje roze kružnice

Rozi kružni telegraph se više ne crta za ovih osam minibossova. U `main.gd` njegov draw poziv je ostavljen samo u staroj grani za susrete van ovog obuhvata. Plavi prstenovi stvarnog boss štita ostaju: oni prikazuju postojeći shield HP i nisu roze upozorenje.

Tekst je tačno **DANGER**, bez uzvičnika i bez poruke o R Shield-u. Ostaje podebljan, crven, sa tamnim rubom i blagim pulsiranjem. Pojavljuje se tokom postojeće pripreme od 1,5 s i nestaje pri ispaljivanju. Diskretni zelenkasti uglovi u donjem delu arene pokazuju bezbedan prozor za centar broda; kod Mostara tri pomerena para uglova pokazuju redosled kapija. Postojeći eye/core charge i animacija pripreme ostaju.

Svi projektili specijalnih obrazaca imaju pozitivnu Y brzinu. Nema kružnog 360° ispaljivanja. Dijamant Banje Luke jeste oblik formacije projektila, ali se svi njegovi projektili kreću nadole; nije radijalna eksplozija.

## Očuvana borba i izgled

Obrasci se konstruišu deterministički po postojećem nazivu grada, pa fleksibilan gradski redosled i F2 ostaju ispravni. Sačuvan je prethodni stvarni broj projektila, uključujući način na koji stari kod preskače kandidate za prolaze. Sačuvane su brzine 350/410 po fazi, veličina i damage projektila, postojeći tajmer pripreme i učestalost napada. Više redova se stvara u jednom postojećem događaju; različiti početni Y položaji daju uzastopan dolazak, bez dodavanja novog borbenog tajmera ili callback-a.

Obični spread i nišanjeni napad zadržavaju razmake iz prethodnog polisha. HP, brzina bossa, hitboxovi, AI kretanje, fazni prag, progression, wave logika, save/load, nagrade i dropovi nisu menjani. R Shield i dalje radi, ali testovi prolaza ne računaju njegovu zaštitu.

Finalni Guardiani 25/50 i kasniji regioni su izuzeti. SHA256 provera **190 visual/config fajlova** daje **0 promena**: spriteovi, fin/jaw rig, pilot, materijali, svetlo, destrukcija, gradski rasteri, voda/dim/vatra i `project.godot` nisu izmenjeni. U `main.gd` promenjena je samo `_draw` grana upozorenja; ostalih **269 funkcija** je identično početnom stanju ovog zadatka.

## Validacija

- Svih osam gradova otvoreno je kroz postojeći F2 selector, zatim postojeći boss intro u izolovanom profilu. Sačuvana su četiri kadra po minibossu: priprema, ispaljivanje, rana formacija i prilazak.
- Numerički suite: **58.788 provera, 0 neuspeha**. Završni render/MCP suite uključuje i 32 snimka: **58.820 provera, 0 neuspeha**.
- Proverena su osam različitih geometrijskih potpisa, tačan tekst DANGER, pozitivan Y smer svake kugle, nepromenjen broj/brzina, validni početni položaji, vreme pripreme, prestanak upozorenja i R Shield.
- Provera izbegavanja pokriva **432 kombinacije**: osam minibossova, dve faze, tri širine 720/900/1080, tri položaja bossa i tri početna položaja igrača. Visina arene i red igrača skaliraju sa širinom; proverava se i niži red igrača na najmanjoj rezoluciji.
- Dodatne **144 kombinacije** prate stvarni redosled specijalni → nišanjeni → običan spread, uz stvarno kretanje bossa i vreme pojavljivanja svakog projektila. Postoji horizontalna putanja izbegavanja i pri preklapanju tih rafala u testiranim kombinacijama. Nišanjenje se u ovom kontrolisanom testu vezuje za referentni početni položaj igrača; to nije dokaz da je svaka proizvoljna igračeva odluka bezbedna.
- Reachability provera koristi postojeću osnovnu brzinu broda, 0,2 s reakcije i radijus 32 umesto stvarne radijalne kolizije 26. Prati dostupne horizontalne intervale kroz vreme u koracima 1/120 s, pa podržava pomeranje između Mostarovih kapija umesto samo jednog pravolinijskog skretanja.
- Postojeći `boss_viewport_test.gd`: **26.816 provera, 0 neuspeha**, uključujući finalne Guardiane, kasnije regione, gabarite i životni ciklus. Završni MCP zapis nema novih grešaka novih skripti/shadera. CLI i dalje prikazuje postojeće upozorenje okruženja za sistemske sertifikate.

Kontakt listovi pregledani su radi čitljivosti i razlike između obrazaca. Testovi su kontrolisana geometrijska i runtime provera; nisu tvrdnja da se šteta ne može primiti lošim izborom putanje ili da je završen ručni prelazak cele kampanje.

## Fajlovi i preview

Izmenjeni: `miniboss_attacks.gd`, `main.gd` i `tests/miniboss_attack_suite.gd` (stara provera dobija podršku za putanju kroz pomerajuće kapije).

Dodati: `tests/miniboss_pattern_paths.gd`, `tests/miniboss_pattern_suite.gd`, `tests/miniboss_pattern_capture.gd`, `tests/miniboss_pattern_visual.tscn`, `tools/miniboss_pattern_sheet.gd` i ovaj vodič. Godot može dodati pripadajuće `.uid` fajlove.

Dokazi su u `build/miniboss-pattern-qa/`: `numeric-results.json`, `render-results.json`, `mcp-results.json`, `mcp-debug.json`, `visual-parity.json`, `function-parity.json`, `numeric.log`, `render.log`, `regression.log`. Kontakt listovi: `croatia-patterns.png` i `bosnia-patterns.png`. Pojedinačni kadrovi: `<grad>-danger.png`, `<grad>-release.png`, `<grad>-pattern.png`, `<grad>-approach.png`.

Sačuvane su zatečene lokalne izmene, korisnički save podaci i Git stash. Nije izvršen commit, push, pull ili reset.
