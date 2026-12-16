# Pozadine, Shop, Plasma, Arc i Sentinel

Lokalne izmene, 5. novembar 2026. Godot 4.7.2. Bez commita, pusha, resetovanja ili rada sa stvarnim korisničkim save fajlovima.

## 1. Scrolling i prelazi

Reprodukovan je kodni tok Ohrid 53 → 54. Makedonski renderer koristio je `level_time`: on je mirovao u intermission/title/reward fazama i resetovao se u `start_level()`. Profil pozadine dodatno je unosio pomeraj od 43 piksela po stage-u. Zato problem nije bio aktivirani gameplay pause.

`scenery_time` je sada zaseban vizuelni sat. Uvećava se kroz aktivnu igru, reward collection, intermission, boss intro, čekanje Shop-a, Shop, Podgorica uvod i BRIMSTONE cinematic/completion. Ne resetuje se na početku narednog nivoa. Pauza i otvoreni debug meniji ga zaustavljaju. Ne menja se mission clock, posebno ne Level 51 prag od 600 aktivnih sekundi.

Postojeći hrvatski i bosanski parallax update-i pozivaju se iz zajedničkog `update_scenery()`, uključujući Shop; njihov scroll se ne resetuje. Sarajevo i Podgorica koriste vizuelno vreme i za ranije mission-time animacije. Shop sada prikazuje postojeću gradsku pozadinu ispod modala. Mape, HQ i geografski letovi zadržavaju svoje postojeće predstavljanje.

U Severnoj Makedoniji slojevi zadržavaju 4/14/36 px/s i zajednički period 1440. Uklonjen je stage pomeraj i dodat kratak crossfade između stage profila istog grada, bez skoka scroll faze. Donja ravna ivica planina sada se stapa sa osnovom kroz keširane vertex boje. Geometrija bitoljske ulice i Vardara ima jednake krajeve i tangente na ponavljanju; postojeći gradski landmarks ostaju.

## 2. Shop pravila

**Skopje:** pre svakog nivoa 67, 68, 69, 70 i 71 otvara se jedan postojeći Shop, pre regularnih protivnika ili bossa. Enter počinje baš taj nivo. Shop pred 71 istovremeno ispunjava Guardian pre-boss pravilo, pa nema drugog Shop-a nakon zatvaranja.

Ako prethodne nagrade još padaju, koristi se postojeće `pre_boss_shop_wait` stanje: igrač može da prikupi nagrade, zatim prolaze četiri čiste sekunde. Otvara se pre-level Shop, a njegovo zatvaranje pokreće regularan nivo kada nije Guardian. Nema preuranjenog boss starta.

**Posle minibosseva:** nivoi 5/10/15/20, 30/35/40/45 i 56/61/66 vode u Shop nakon postojećeg reward gate-a. On zadržava osam sekundi i zahteva da svi dropovi nestanu ili budu prikupljeni; nije zamenjen trenutnim Shop otvaranjem. Hrvatska/Bosna koriste postojeći odlazni let ka Shop-u, pa nastavljaju na izbor grada. Makedonski miniboss jednom knjiži oslobođenje, otvara post-city Shop i zatim mapu. Završni bossovi 25/50/71 zadržavaju posebne HQ/finale tokove.

Duplirani completion/Shop zahtevi ne dodeljuju nagrade ili oslobođenje ponovo. Jednokratni pre-level token sprečava ponovno otvaranje istog Shop-a pri startu nivoa. Novi `nm_level_shop` i `nm_city_shop` checkpoint-i razlikuju cilj Shop-a bez dupliranja UI-ja. Kupovine čuvaju odgovarajući checkpoint; Continue iz Shop-a ga ponovo otvara, dok Continue iz već aktivnog nivoa ili boss checkpointa ne traži isti Shop ponovo. Save verzija ostaje 1 i stari checkpoint-i se učitavaju. Privremeni shop mod/token resetuju se pri load-u i novom debug launch-u.

Sačuvani su fleksibilni redosledi gradova i Skopje ostaje zaključan do oslobođenja Ohrida, Bitolja i Prilepa. NM Game Over retry ostaje u odabranom NM nivou; Skopje retry prolazi pre-level Shop, umesto da generički Podgorica helper pošalje igrača na Level 51.

## 3. Plasma Cannon

Brzina je povećana sa **1353 na 4059 px/s**, tačno **3×**. To je vidljiv putujući projektil, ne hitscan. Zadržani su zelena glava/trail, damage 12, boss damage 12, armor damage 3, ROF modifikator, broj projektila i Extra Bullets kapacitet.

Postojeći swept relative-motion collision već proverava ceo pređeni segment i bira najbliži pogodak pre uklanjanja projektila van ekrana. Zadržan je; nije dodat drugi damage put. Testovi na koracima 30/60/144/240 Hz proveravaju da bolt pogodi bližu metu jednom, ne prolazi kroz nju i pogodi i kada jednim korakom pređe ceo ekran.

## 4. Arc Lightning

Samo Arc sada može da ponavlja hitac dok je FIRE pritisnut. Koristi postojeći `update_player()`, `fire_weapon()`, kapacitet projektila i oba attack timera. Puštanje dugmeta ne ostavlja odložene napade.

Osnovni Arc interval ostaje 0,55 s. ROF unapređenja sada proporcionalno skraćuju taj interval istim faktorom kojim skraćuju standardni fire interval: `0.55 * max(0.12, 0.34 - rate_level * 0.05) / 0.34`. Na maksimalnom ROF-u to je približno 0,226 s, uz uobičajenu frejm kvantizaciju i kapacitet. Nema pucanja svakog frejma niti catch-up salve. Normalni hitovi 8/6/4,5, target selection i chain radius ostaju isti.

Pauza, debug meni i nula života blokiraju zakazivanje. Unrelated primaries zadržavaju fresh-press ponašanje. Testirani su mouse hold kroz postojeći weapon suite, Space i remap na F5 kroz stvarne InputEvent događaje i flush. U headless DisplayServer-u fizičko mapiranje zamenjuje se logičkim ekvivalentom istog bindinga; renderovani MCP test koristi produkcioni physical-key polling.

## 5. Orichalc Sentinel oklop

Raniji HP-derived feedback skidao je ploče u šest malih koraka, dok je mesh vizuelno gubio po dve ploče na 67% i 34%. Feedback je pritom koristio crvene hrvatske fragmente. Sada i damage put i mesh koriste isti `sentinel_plates()` rezultat: **6 → 4 → 2 → 0**. Parovi odgovaraju stvarnim panelima heksagonalnog Sentinela; završni par odlazi na smrti.

Ploče koriste postojeću fiziku fragmenata, rotaciju, gravitaciju i trajanje, ali bronze/zlatnu paletu. Dodati su odgovarajući sparks, vizuelni recoil kroz postojeći armor-shock helper i pulsirajući cyan core. Svi pogodci zadržavaju isti HP/damage; vizuelna faza ne dodaje damage niti zaštitu.

Sentinel na smrti zadržava punu normalnu death eksploziju i core flash, bez dodatnog drugog kompleta već odvojenih ploča. Hrvatski crveni crab i bosanski Coral Colossus zadržavaju svoje postojeće efekte. Pool-ovi ostaju ograničeni na 72 fragmenta, 144 sparks i 16 core flashes. Efekti se gase i nema trajnih ostataka.

## QA i merenja

- **21 Godot regresioni paket: 20.817 provera, 0 neuspeha.** Tu su i Level 51 BRIMSTONE završnica, debug development komande, F2 svih 71 nivoa, geografski HQ povratak, save/load, retry, sva oružja i šest makedonskih redosleda.
- Novi `gameplay_polish_test.gd`: **718 provera**, uključeno u zbir. Pokriva scrolling svih 71 nivoa u sedam world stanja, normalnu pauzu, Ohrid 53 → 54 i tri layer brzine, sve Skopje Shop-ove i njihov reload, post-miniboss nagrade, duplikate, Plasma koliziju, hold/release/remap i Sentinel armor faze.
- **6 Python testova pakovanja prolazi.** Novi suite je uključen u build regresije. `git diff --check` prolazi.
- **Godot MCP:** 718 provera, 0 neuspeha, **24 PNG snimka** na 1280×720, 1920×1080 i 720×1280. Pregledani su pokretni Ohrid title, Shop, putujuća Plasma, Arc chain pri hold-u i oklop 40/65 protivnika.

Poslednji kratki renderovani stres test: pokretni Sentinel protivnici, napadi, parallax i armor efekti, po 120 renderovanih frejmova za svaki slučaj. Sva četiri armor-break panela po protivniku pokrenuta su istovremeno pre uzorka; CPU burst je posebno izmeren.

| Prozor | FPS, 40 | FPS, 65 | P95 frejm sa 65, ms | CPU armor burst sa 65, ms |
|---|---:|---:|---:|---:|
| 1280×720 | 55,36 | 57,50 | 24,18 | 6,80 |
| 1920×1080 | 59,29 | 58,16 | 22,33 | 5,72 |
| 720×1280 | 58,59 | 58,16 | 23,71 | 6,17 |

To su debug/editor uzorci, ne release benchmark ili garancija stalnih 60 FPS. Povremeni sporiji frejmovi ostaju, naročito pri početku uzorka i velikim grupama. Test koristi nerealno mnogo oklopljenih jedinica u odnosu na normalan Sentinel cap. Collision testovi na 144/240 Hz su simulirani vremenski koraci; stvarni GUI monitor nije testiran na fizičkih 240 Hz. Puni Windows release distributivni paket nije pravljen.

Plasma sada brže uklanja ciljeve, pa se u determinističkom Level 51 pilot testu promenila raspodela slobodnih spawn slotova između flanki (691/432). Produkcioni director nije menjan. Test više ne nameće raniji uski admission ratio tom novom Plasma modelu; i dalje proverava obe aktivne flanke, sve cap-ove i dodaje nezavisnu proveru da zakazani talasi ostaju ravnomerno podeljeni. Ostali modeli zadržavaju raniji balance prag.

CLI okruženje i dalje prijavljuje postojeću `Failed to read the root certificate store` poruku. Završni testovi izlaze sa kodom 0, bez GDScript parse/runtime grešaka i bez neuspelih provera. Nema poznatog nerešenog funkcionalnog problema u pokrivenom toku.

Artefakti:

- [Regresioni izveštaj](../build/gameplay-polish-qa/regression-report.json)
- [MCP i sirova FPS merenja](../build/gameplay-polish-qa/visual-report.json)
- [Ohrid 54 — kadar A](../build/gameplay-polish-qa/ohrid-title-a-1920x1080.png), [kadar B](../build/gameplay-polish-qa/ohrid-title-b-1920x1080.png)
- [Skopje pre-level Shop](../build/gameplay-polish-qa/skopje-shop-720x1280.png)
- [Plasma u letu](../build/gameplay-polish-qa/plasma-flight-a-720x1280.png)
- [Arc hold](../build/gameplay-polish-qa/arc-hold-1280x720.png)
- [65 Sentinela i armor debris](../build/gameplay-polish-qa/armor-65-1280x720.png)

## Datoteke i očuvanje

Produkcione izmene: `main.gd`, `macedonia_flow.gd`, `macedonia.gd`, `macedonia_scenery.gd`, `debug_level_select.gd`. Build/QA: `tools/build_playtest.py`, `tests/test_build_playtest.py`, postojeći `weapon_system_test.gd`, `macedonia_test.gd`, `macedonia_cities_test.gd`, `survival_director_test.gd`. Novi fajlovi: `tests/gameplay_polish_test.gd`, `tests/gameplay_polish_suite.gd`, `tests/gameplay_polish_visual.tscn`. Dokumentacija: README i ovaj izveštaj.

Testovi koriste sveže izolovane profile pod ignorisanim `build/`; stvarni campaign/control save fajlovi nisu korišćeni. `project.godot` ima isti SHA-256 pre i posle: `242BAC03CD21B61C1F33B9E076A654FD259F3CDE9A2DA418B92B640E990AACE1`. Geografski podaci, HQ koordinate, oba Git stasha, Level 51 finale i ranije nepotvrđene izmene očuvani su. Nema commita, pusha ni resetovanja.
