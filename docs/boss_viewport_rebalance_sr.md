# Prilagođavanje bosova proširenom polju — 7. novembar 2026.

Implementirano je prilagođavanje svih 14 postojećih susreta. Kampanja u lokalnom kodu završava se nivoom 71. Srpski minibosovi nisu implementirani u aktivnom sistemu kampanje; nivo 100 i otkriće belih kugli nisu dodavani niti menjani.

## Izmereno početno stanje

- Dizajn viewporta: 960 × 1280; glavni Node2D koristi jednoliko uvećanje 16/15. Stvarno borbeno polje je **900 × 1200 jedinica**, ne starih 720 × 960. BASE_W/BASE_H ostaju donje granice, a W/H se računaju iz aktivnog viewporta.
- Canvas-items stretch sa očuvanjem odnosa stranica. Početni prozor je portretni, sa 88% upotrebljive visine monitora. Nema Camera2D niti nezavisnog zooma kamere.
- Igrač: trup širok približno 72 jedinice; horizontalne granice centra 28…W−28. Odobreni položaj **PLAYER_Y = 0,8H = 960** je sačuvan.
- Obični neprijatelji i tenkovi već imaju zasebne vizuelne faktore u enemy_visual_config.gd. Primeri širina: hrvatska meduza 46,8, obični rak 45,88, tenkovski rak 60,68, bosanski lancer 47,25, Coral Colossus 61,5, sirena 46,4; makedonski Sentinel približno 67,5. Njihovo crtanje, hitboxovi, gustina i formacije nisu menjani ovim zadatkom.
- Crveni projektili imaju vidljivi radijus 7, a radijalni 9 sa unutrašnjim diskom 4. Postojeći pragovi pogotka igrača ostaju 24 odnosno 26 jedinica. Specijalni napadi nisu dobili veličinu proporcionalnu bosu.
- Pre izmene je Zagrebački Storm koristio 45 kolona iz prostora širine 720. Makedonski ciljani napadi imali su granice 565, 675 i 550. Većina bosova koristila je jedinstven hitbox radijusa 69 uprkos različitim siluetama.

## Pregled i nove mere

Širine su u jedinicama sveta, bez senke, sjaja i energetskog štita. Kod rotirajućih delova navedena je autorska širina/maksimalni raspon; mala postojeća oscilacija ostaje. Pri standardnom polju od 900 jedinica:

| Susret | Stara širina | Nova širina | Stari udeo polja | Novi udeo polja |
|---|---:|---:|---:|---:|
| Hrvatska — Zadar, L5 u test ruti | 166 | 198 | 18,4% | 22% |
| Hrvatska — Rijeka, L10 | 166 | 207 | 18,4% | 23% |
| Hrvatska — Split, L15 | 166 | 216 | 18,4% | 24% |
| Hrvatska — Osijek, L20 | 166 | 198 | 18,4% | 22% |
| Hrvatska — Guardian L25 | 216 | 324 | 24% | 36% |
| Bosna — Mostar, L30 | 120 | 198 | 13,3% | 22% |
| Bosna — Neum, L35 | 120 | 207 | 13,3% | 23% |
| Bosna — Banja Luka, L40 | 120 | 216 | 13,3% | 24% |
| Bosna — Tuzla, L45 | 120 | 216 | 13,3% | 24% |
| Bosna — Drowned King L50 | 174 | 324 | 19,3% | 36% |
| Bronze Warden L56 | 184 | 216 | 20,4% | 24% |
| Spiral Oracle L61 | 202 | 234 | 22,4% | 26% |
| Rift Devourer L66 | 160,3955 | 216 | 17,8% | 24% |
| Orichalc Sovereign L71, faze 2/3 | 310 | 342 | 34,4% | 38% |

Sovereignova prva faza prirodno ima uža ramena: **278 → 306,7 jedinica**, odnosno **30,9% → 34,1%** polja. Isti faktor se koristi u svim fazama, tako da postojeće širenje ramena ostaje vidljivo. Rastojanja i odnosi stranica nisu nezavisno rastezani.

Bosanske i hrvatske mere prate identitet grada, ne samo broj nivoa. Sarajevo kao gradski minibos, ako se pojavi kroz postojeću alternativnu rutu, ima 120 → 198 jedinica, odnosno 22%. Redosled gradova i kompatibilnost sa lokalnim/legacy rutama ostaju postojeći; zato se u test ruti L50 prikazuje Sarajevo. Nije preimenovan niti preuređen korisnikov napredak.

Izmereni AABB makedonskih mreža pre transformacije:

- Warden: 184 × 140.
- Oracle: 202 × 174,9371 u početnoj orijentaciji; rotacija zadržava raspon do 202.
- Devourer: 160,3955 × 186, sa asimetričnim položajem −74,2585…86,137.
- Sovereign faze 2/3: 310 × 241.

Sve postojeće siluete, krune, lopatice, ploče, oči i jezgra ostaju. Zagrebački štit zauzima približno 40%, Drowned Kingov 43,2%, a Sovereignov oko 40,9% širine sa spoljnim prstenom, bez debljine linije. Visoki bosovi koriste ovalan obris štita, pa visina krune ne proizvodi preširok krug.

## Napadi i sudari

- **Sva četiri hrvatska minibosa:** pojedinačne ciljne širine; skalirani izlazi bočnih topova; obris štita i upozorenje za rotaciju prate novo telo. Zadržano 48 uglovnih mesta radijalnog napada i dva namerna otvora. Nisu menjani brzina, HP, šteta ni ritam.
- **Guardian L25:** Storm pokriva obe stvarne ivice W. Gustina ostaje najviše 16 jedinica između susednih projektila, uz jedan namerni otvor. Izbor trake koristi broj traka izveden iz W, i ostaje dostižan osnovnom brzinom broda. Tri pulsa, upozorenje 1,3 s i interval 0,62 s ostaju. Sačuvani su okret i treptanje crvene kugle; nije dodat indikator bezbedne zone. Lokalna početna verzija je imala četiri nacrtana prstena; sada ima **tražena dva**, uz isti boss HP **1000**, isti shield HP **700**, bez regeneracije.
- **Svi bosanski gradski minibosovi:** telo je prilagođeno identitetu grada, lokalni izlazi oružja i obris štita prate novu veličinu; postojeći radijalni obrazac i ciljani napadi ostaju.
- **Drowned King L50:** isti HP **1500**, shield HP **1050**, upozorenje sjajem očiju 1,5 s, **tri** horizontalna talasa u razmaku od **3 s**. Kolone sada tačno dopiru do 0 i W. Namerni otvor zadržava poluširinu 55; pomeranje centra do 85 jedinica ostaje dostižno osnovnom brzinom. Brzine 335/385 ostaju. Visina početka talasa prati novi položaj tela.
- **Bronze Warden:** oklop, jezgro i krajevi oružja koriste isti faktor. Tri ciljane kolone koriste širinu polja, uz margine na obe ivice. Zadržane postojeće faze i prelaz boje jezgra.
- **Spiral Oracle:** početak spirale prati crtani, rotirajući deo; brzina, ugaoni razmak, zakrivljenje i izostavljena centralna putanja ostaju. Simulirani prolazi putanja kroz red igrača imaju otvorene prolaze u obe faze.
- **Rift Devourer:** bočni izlazi, domet bočnog kretanja i ciljane kolone računaju se prema novom telu/W. Stare granice 155/565 i 45/675 zamenjene su simetričnim granicama izvedenim iz polja. Linije upozorenja koriste isti plan salve koji se ispaljuje.
- **Orichalc Sovereign:** sve tri faze ostaju. Centralni barrage koristi skalirani izlaz, twin spiral kreće iz nacrtanih bočnih jezgara, a rift siege koristi široke ciljane kolone i izlaze donjih topova. Izlazi prate postojeću malu rotaciju tela. Trajanje upozorenja, ograničenje broja neprijateljskih projektila i intervali nisu povećani.

Boss hitbox sada koristi kontinuirani swept test na elipsama: štit prati nacrtani spoljašnji obris, a nezaštićen trup koristi zasebne oblike za jezgro i bočni oklop. Makedonski oblici prate rotaciju; u prvoj fazi Sovereigna bočni oblik prati uža ramena. Arc Lightning meri domet do stvarnog preseka sa štitom/trupom i završava efekat na toj ivici, uz nepromenjen ARC_FORWARD_RANGE. Tesla koristi vidljivi radijus svog rastućeg prstena pri pogotku bosa. Ostale dimenzije i brzine oružja ostaju.

Postojeći boss HP, šteta, fire-rate, nagrade i pravila faza nisu menjani. Sistem odvajanja oklopa običnih tenkova nije menjan. Warden u postojećem kodu nema zaseban sistem odvajanja boss ploča; nije izmišljen novi sistem niti nova faza. Postojeći delovi, jezgra i smrtni efekti su sačuvani; završni prečnik eksplozije vezan je za širinu tela i ograničen, da ne zakloni celo polje.

## Izvršene provere

Godot **4.7.2.stable.official.ed1daf0bf**, OpenGL Compatibility, **NVIDIA GeForce GTX 1050 Ti**.

| Provera | Rezultat |
|---|---:|
| Novi boss test: geometrija, zidovi, faze, oružja i životni ciklus | 26.816 provera, 0 neuspeha |
| Postojeći debug_campaign_parity_test | 1.118 provera, 0 neuspeha |
| Postojeći weapon_system_test | 816 provera, 0 neuspeha |
| Grafička provera rezolucija i režima prozora | 54 provere, 0 neuspeha |
| git diff --check | Bez grešaka belina; postojeća LF/CRLF obaveštenja |

Novi test prolazi svih 14 susreta preko zajedničkog kampanjskog boss-intro ulaza, meri proporcije na W=720/900/1080, proverava ponovljen spawn bez nagomilavanja skale, granice štita i swept pogotke. Za L25, L50, L56, L61, L66 i L71 dodatno prolazi stvarni F2 ulaz, redovne talase, dijalog/Shop i prirodan dolazak bosa. AI nije zamenjen pojednostavljenom debug varijantom.

Testirani su svi primarni izbori u regionima gde su otključani, uključujući Plasma, Arc, Tesla i Prism, stvarni BRIMSTONE snapshot i pojačan pogodak, gubitak života uz nastavak bosa, aktivacija R štita i blokada projektila. Igrač ostaje na Y=960 i tokom testova oružja. Nagrade, uklanjanje projektila i efekata i prirodan izlazak iz boss_rewards su provereni za šest fokusnih susreta. Postojeći parity test proverava nastavak kampanje, debug izolaciju i redosled gradova.

Grafički test je stvarno prebacivao svoj prozor između Windowed, Fullscreen i Exclusive Fullscreen, i menjao dimenzije na 1280×720, 1920×1080, 720×960 i 640×800. U svakom slučaju W/H ostaju 900/1200, a Y igrača 960. Resizable zastavica ostaje uključena. Povlačenje ivice mišem nije ljudski isprobano; sistemski resize događaji jesu izvršeni testom.

MCP: get_godot_version i get_project_info uspešno potvrđuju projekat i verziju. run_project je pokrenuo tests/boss_viewport_visual.tscn; scena je završila testove i sama se ugasila. Naknadni get_debug_output je zato vratio „No active Godot process“. Potvrda rezultata dolazi i iz sačuvanih JSON izveštaja i zasebnog CLI izvršavanja.

Okruženje pri pokretanju prijavljuje „Failed to read the root certificate store“. To ostaje upozorenje/greška okruženja, nije sakriveno kao uspešna provera sertifikata. Nema novih GDScript parse/runtime grešaka u završnim testovima. Rani capture je naišao na nedostupne user:// log/preference putanje; naredna CLI izvršavanja koriste apsolutne log putanje u build, a novi fixture blokira zapis video preferenci.

## Stvarne performanse

Početni stres-test sa tri gusta zida u letu pokazao je oko **47–49 FPS** za Zagreb. Projektili su tada ponovo teselirali dva kruga po projektilu u svakom frejmu. Nova keširana mreža zadržava iste radijuse i boje.

Završni render test posle optimizacije, po 180 frejmova po redu:

| Prikaz | L25 FPS / p95 ms | L50 FPS / p95 ms | L71 FPS / p95 ms |
|---|---:|---:|---:|
| 1280×720 | 60,52 / 18,29 | 60,77 / 16,75 | 60,61 / 16,73 |
| 1920×1080 | 60,56 / 16,74 | 60,78 / 16,74 | 60,85 / 16,72 |
| 720×960 | 60,54 / 16,74 | 60,74 / 16,76 | 60,67 / 16,73 |

Najduži pojedinačni frejm u završnom izveštaju: **25,24 ms**. Zato rezultat nije tvrdnja o savršeno stabilnom svakom frejmu. Ovo su kratki automatizovani stres uzorci sa stvarnim renderovanjem, BRIMSTONE efektima i aktivnim neprijateljskim projektilima, uz zaštitu test igrača. Merenje uključuje 960×1280 borbeni render target i izlazni presentation viewport. U stresu su tri zavese namerno ubrizgane u let radi opterećenja; to nije novi obrazac kampanjskog AI niti zapis ljudskog igranja.

## Fajlovi i dokazi

Produkcioni fajlovi ovog zadatka:

- main.gd — zajednička boss geometrija, štitovi, izlazi, Storm/talasi, collision, Arc/Tesla i ograničeni efekti.
- macedonia_combat.gd — položaji oružja, granice ciljanih salvi i kretanja, upozorenja.
- boss_visual_config.gd — nove mere po identitetu bosa i rotacija.
- boss_projectile_visuals.gd — keširana geometrija postojećih projektila.

Dodati test fajlovi: tests/boss_viewport_test.gd, tests/boss_viewport_suite.gd, tests/boss_viewport_capture.gd, tests/boss_viewport_capture_suite.gd, tests/boss_viewport_visual.gd i tests/boss_viewport_visual.tscn. Ovaj izveštaj: docs/boss_viewport_rebalance_sr.md.

Dokazi su u **build/boss-viewport-qa/**:

- before-level{5,10,15,20,25,30,35,40,45,50,56,61,66,71}.png — snimljeni pre izmene produkcionog koda.
- after-level{...}.png — isti viewport 960×1280 i isto polje 900×1200 posle izmene. Bosovi su u nekim snimcima spušteni da novi štit ne prekriva HUD; početni blink igrača može se razlikovati.
- level{25,50,56,61,66,71}-phaseN-{1280x720,1920x1080,720x960}-{warning,attack}.png — 66 snimaka upozorenja/napada; obe faze minibosova i sve tri faze Sovereigna. Ukupno 94 PNG dokaza sa parovima pre/posle.
- geometry-report.json, render-report.json, capture-report.json i završni geometry.log, weapons.log, parity.log, capture.log. Render log iz zasebnog CLI stres testa je render.log; poslednji render-report.json je osvežen MCP izvršavanjem.
- Postojeći parity test piše i build/debug-parity-qa/headless-report.json.

Nisu izvršeni commit, push, reset niti stash izmene. Oba postojeća stash unosa su prisutna. project.godot, odobreni položaj igrača, normalni neprijatelji, formacije, prodavnice, putovanja, priča i rezervisani završni sadržaj nisu menjani ovim zadatkom. Postojeće lokalne izmene su ostavljene na mestu.

## Preostalo ljudsko igranje

Potrebna je procena čitljivosti i subjektivne težine punih borbi, naročito preklopljenih spirala, tri talasa Drowned Kinga i prelaza sve tri Sovereign faze, sa različitim nivoima brzine i nadogradnji. Numerički test prolaza i dostižnosti otvora nije dokaz ljudske reakcije. Potrebna je i duža sesija na GTX 1050 Ti radi retkih zastajkivanja i provera stvarnog povlačenja ivice prozora mišem. Nije sprovedeno ljudsko playtestovanje i srpski nezavršeni sadržaj nije označen kao završen.
