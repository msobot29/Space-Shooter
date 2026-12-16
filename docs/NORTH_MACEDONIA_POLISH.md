# Severna Makedonija — završna obrada gradova i QA

Datum: 2026-11-03. Godot 4.7.2, Compatibility, NVIDIA GTX 1050 Ti.

## Obim i pristup kampanji

Postojeća arhitektura nivoa 52–71 je zadržana. Ohrid, Bitola i Prilep zauzimaju pet nivoa po izabranom redosledu, Skoplje ostaje zaključano do oslobađanja sva tri grada i uvek koristi 67–71. Nijedan novi identifikator sejva, cena, HP, osnovna šteta, valuta ili nagrada nije uvedena. Nivoi imaju normalne arkadne talase; nisu pretvoreni u desetominutne survival misije.

**Dopuna 2026-11-04:** raniji blokator nedefinisanog HQ-a je resen zvanicnom lokacijom VELEBIT RESISTANCE BASE, 44.55 N / 15.15 E. Prvi letovi sada koriste tu zajednicku projekciju. Istorijski rezultati ispod ostaju rezultati obrade gradova od 2026-11-03; aktuelni testovi i prikazi HQ-a su u [VELEBIT_HQ.md](VELEBIT_HQ.md).

## A — Ohrid

Originalni slojevi prikazuju plavozeleno jezero, planinske vence, poluostrva, kuće starog grada, tvrđavu i stilizovanu crkvu Kaneo. Invazijski stubovi ostaju zasebni tamni oblici, bez pretvaranja stvarnih spomenika u atlantske objekte.

Pet etapa: **Lake Approach; Kaneo Headland; Old Town Heights; Fortress Shore; Bronze Horizon**. Menjaju se položaji obale, pristaništa, građevina, osvetljenje i prisustvo invazije. Bronze Warden ima novu široku oklopljenu siluetu, vidljivo jezgro i najave sva tri koridora salve. Postojeći štit, HP i nagrade su očuvani.

[Ohrid — grad](../build/macedonia-polish-qa/city0-stage3-720x960.png) · [Bronze Warden](../build/macedonia-polish-qa/city0-boss-phase2.png)

## B — Bitola

Pelister sa snežnim vrhovima, tople fasade i tende Širokog sokaka, park i sahat-kula, stubovi, terase i mozaici inspirisani Heraklejom. Ispravljeno je preklapanje kuća i antičkih ostataka; kula dobija otvoren prostor.

Pet etapa: **Pelister Approach; Sirok Sokak; Clock Tower Square; Heraclea Terraces; Spiral Over Bitola**. Spiral Oracle ima sopstvenu spiralnu školjku i peraja. Salve se zaista zakrivljuju tokom leta; upozorenje prati istu putanju. Izostavljen srednji krak ostavlja čitljiv otvor, a naprednija faza menja broj krakova.

[Bitola — grad](../build/macedonia-polish-qa/city1-stage4-1280x720.png) · [Spiral Oracle](../build/macedonia-polish-qa/city1-boss-phase2.png)

## C — Prilep

Granite stene sa jasnim plohama, polja Pelagonije, kuće Varoši i odvojeni tornjevi/ramparti na stenama. Ljubičasti procepi su očigledno izmišljena invazija. Kasnije etape imaju mračniju atmosferu i jače prisustvo invazije.

Pet etapa: **Pelagonia Fields; Granite Pass; Varos Heights; Marko's Towers; Rift Above Prilep**. Rift Devourer ima sopstveno zavijeno telo i čeljusti, promene smera na granicama i dve faze. Popravljeno grupisanje ciljanih projektila pri ivici; upozorenja i stvarne salve koriste istu geometriju.

[Prilep — grad](../build/macedonia-polish-qa/city2-stage4-1920x1080.png) · [Rift Devourer](../build/macedonia-polish-qa/city2-boss-phase2.png)

## D — Skoplje

Krivudavi Vardar, originalno stilizovan Kameni most, Kale i gradske fasade. Nivoi 70–71 dodaju vatru, osvetljene prozore i odvojenu invazijsku energetsku kapiju.

Pet etapa: **Vardar Approach; Stone Bridge; Kale Heights; City Under Siege; The Sovereign's Gate**. Orichalc Sovereign sada ima veliku krunu, plašt, krila i jezgro. Tri faze koriste granice HP 67% i 34%:

1. Četiri raširena zraka sa velikim središnjim prolazom; cijan jezgro.
2. Dve bočne baterije sa zakrivljenim trostrukim salvama; ljubičasto jezgro.
3. Tri ciljana koridora i četiri bočna dijagonalna projektila; narandžasto jezgro, izmenjen plašt i krila.

Ritam salvi je 2,1 / 1,8 / 1,55 s; najave traju 1 / 1 / 1,1 s. Kretanje zastaje tokom najave, pa upozorenje ostaje usklađeno sa ispaljivanjem. Postojeće HP/štit trake ostaju; dodat je naziv faze bez preklapanja BRIMSTONE indikatora. Smrt koristi postojeći zajednički efekat sa većim, ograničenim završnim praskom. Nema novog belog orba ni dijaloga.

[Skoplje — grad](../build/macedonia-polish-qa/city3-stage2-720x960.png) · [Guardian faza 1](../build/macedonia-polish-qa/city3-boss-phase1.png) · [faza 2](../build/macedonia-polish-qa/city3-boss-phase2.png) · [faza 3](../build/macedonia-polish-qa/city3-boss-phase3.png) · [uništenje](../build/macedonia-polish-qa/city3-boss-destruction.png)

## Neprijatelji, talasi i optimizacija

Sva četiri postojeća tipa ostaju: Abyssal Ray (6), Orichalc Sentinel (7), Spiral Nautilus (8), Rift Serpent (9). Imaju zasebne originalne siluete, boje, animacije i postojeće obrasce kretanja/napada. Sentinel prikazuje gubitak oklopa i koristi zajedničke fragmente, varnice i završne efekte. Pogođeno jezgro koristi eksplicitne poluprečnike 32/36/31/29 px; dekorativni pipci i vrhovi krila nisu solidna meta.

Normalne misije zadržavaju dva talasa od 12/14/16/18/20 jedinica po etapi grada. Popravljena je stvarna greška: drugi talas je ponovo koristio zauzete formacijske pozicije prvog. Sada postoji 42 raspoređena slota i različit početni indeks drugog talasa. Mešavine zavise od grada, a broj teških Sentinel jedinica od napredovanja. Neprijatelji ulaze sa strane, daleko od početne pozicije igrača. Najava napada regularne jedinice traje 0,32 s. Ceo obrazac se odlaže ako bi premašio budžet od 24 neprijateljska projektila; već vidljivi projektili se ne brišu. Boss najave i ispaljivanje dele jednu funkciju geometrije. Sve ovo važi za nove nivoe, bez promene Level 51 horde direktora.

Scena koristi tri unapred generisana `ArrayMesh` sloja sa brzinama 4/14/36 px/s i periodom 1440 px. Postoji 20 keširanih profila; geometrija se priprema pri ulasku u nivo. Neprijateljske siluete takođe koriste keširane mreže i 32 diskretna oblika animacije, dok položaj i sudari ostaju kontinuirani. Nema novih bitmap resursa, spoljnog preuzimanja ni skupog generisanja geometrije svakog frejma.

BRIMSTONE ostaje poslednji sistem od 50 poena, +1/+3/+10/+20 za validna ubistva, bez vremenskog cooldowna. Trajanja 4/8/12 s, 1,75× šteta, 75 px eksplozija i 30% splash ostaju. Shield R, T aktivacija, sedam primarnih oružja, death downgrade i trajni story unlockovi nisu menjani.

## Rezultati automatizovanih testova

Gradovi su implementirani i proveravani redom Ohrid → Bitola → Prilep → Skoplje. Svaki je pre nastavka prošao odgovarajući podskup novog testa, postojeći test kampanje i MCP vizuelnu scenu. Završni objedinjeni rezultati:

| Godot paket | Provere | Neuspeh |
|---|---:|---:|
| ship_status | 523 | 0 |
| upgrade_toggle | 572 | 0 |
| weapon_system | 816 | 0 |
| destruction | 7209 | 0 |
| reactive_armor | 1016 | 0 |
| campaign_save | 67 | 0 |
| brimstone | 67 | 0 |
| montenegro_travel | 63 | 0 |
| campaign_geography | 202 | 0 |
| podgorica_intro | 57 | 0 |
| survival_director | 2036 | 0 |
| brimstone_skill | 959 | 0 |
| survival_retry_shop | 117 | 0 |
| macedonia | 890 | 0 |
| debug_level_select | 1879 | 0 |
| combat_charge | 293 | 0 |
| macedonia_cities — nov | 1067 | 0 |
| **Ukupno: 17 paketa** | **17833** | **0** |

Python manifest/build testovi: **6 prošlo**. Završni MCP prikaz: **146 provera, 0 neuspeha, errors=[] / finalErrors=[]**, sva četiri grada na 1280×720, 1920×1080 i 720×960. Prethodne pojedinačne MCP sesije uključivale su i stres-testove; ne sabiramo ponovljene provere kao jedinstvene testove. CLI povremeno ispisuje postojeće Windows `Failed to read the root certificate store`; svi testovi završavaju sa exit 0, bez GDScript grešaka. To nije prećutano kao potpuno prazan stderr.

Novi test prolazi pet etapa svakog početnog grada u sva tri moguća bloka plus pet etapa Skoplja: **50 ubrzanih tokova misija**. Postojeći paket pokriva svih šest redosleda i njihovih **120 prelaza nivoa**, zaključavanje Skoplja, korumpirane sejvove, Continue/retry/smrti i čuvanje rute. F2 paket pokriva svih 71 dugme i izolaciju debug sejva.

Svih sedam oružja testirano je protiv sva četiri regularna tipa i sva četiri bossa punog HP/štita, sa i bez BRIMSTONE: **56 regularnih i 56 boss slučajeva**. Koriste se stvarni hit/reward callbackovi i projektili; za ubrzanje se mete/projektili poravnavaju, a talasi u testu toka uklanjaju velikom test štetom. Testovi potvrđuju faze, jedno nagrađivanje, štitove, zakrivljenje, odlaganje pri budžetu i smrt. Ovo nisu ljudska odigravanja svih 20 punih nivoa. Čitljivost praznina je vizuelno i geometrijski proverena, ali nije dokazana odsutnost svake moguće nepravedne situacije u ljudskoj igri.

## Merene performanse

MCP, GTX 1050 Ti, prozor 720×960, maksimalni Speed/ROF/Extra Bullets, BRIMSTONE aktivan, invulnerabilni test pilot. Svaki uzorak ima 1 s zagrevanja i približno 5 s merenja. Populacija se dopunjuje pre update-a kako ubijanja ne bi ispraznila test. Svaki red je stvarno dostigao navedeni broj vidljivih neprijatelja. CPU kolona meri update plus dopunu, ne GPU render. JSON podaci su u `build/macedonia-polish-qa/performance-city*.json`.

| Grad | Oružje | Vidljivi vrh | Prosek FPS | p95 frejm ms | Najgori ms | p95 update ms |
|---|---|---:|---:|---:|---:|---:|
| Ohrid | Tesla | 40 | 59,66 | 18,12 | 33,51 | 3,43 |
| Ohrid | Prism | 40 | 60,04 | 16,76 | 18,99 | 2,42 |
| Bitola | Tesla | 40 | 59,88 | 17,43 | 21,92 | 3,47 |
| Bitola | Prism | 40 | 60,06 | 16,75 | 18,86 | 2,55 |
| Prilep | Tesla | 40 | 59,14 | 21,65 | 33,32 | 3,50 |
| Prilep | Prism | 40 | 60,06 | 16,76 | 19,65 | 3,10 |
| Skoplje | Tesla | 40 | 59,87 | 17,05 | 25,27 | 3,05 |
| Skoplje | Prism | 40 | 60,05 | 16,78 | 18,88 | 3,20 |
| Skoplje | Tesla | 65 | 59,52 | 17,53 | 33,40 | 4,95 |
| Skoplje | Prism | 65 | 60,08 | 16,80 | 17,16 | 4,22 |

Guardian je posebno meren u sve tri faze sa Tesla + BRIMSTONE: prosek 60,04–60,05 FPS, p95 16,84–16,89 ms, maksimum 19,54 ms. Fixture održava HP u odgovarajućoj fazi radi merenja; to nije prirodna borba do smrti.

Ovo su kratki sintetički testovi, ne garancija zaključanih 60 FPS. Postoje povremeni frejmovi oko 33,5 ms. 720p/1080p su vizuelno provereni; dugotrajan FPS na tim rezolucijama nije posebno izmeren. Nije izgrađen novi release paket niti sprovedeno potpuno ljudsko balansiranje kampanje.

## Izvori i vizuelna ograničenja

Sva nova grafika je originalna proceduralna geometrija iz koda. Reference služe za prepoznavanje oblika, ne za kopiranje fotografija ili mape: [UNESCO Ohrid](https://whc.unesco.org/en/list/99/), [Muzej Ohrida — tvrđava](https://muzejohrid.mk/tsar-samuels-fortress/), [zvanični vodič Bitole](https://tourismmacedonia.gov.mk/wp-content/uploads/2018/09/4.-Bitola-A-WALK-THROUGH-THE-CITY-OF-CONSULS.pdf), [Pelagonijski region](https://pelagonijaregion.mk/en/region/tourism-and-culture/), [zvanični turistički pregled istorijskih lokaliteta](https://northmacedonia-timeless.com/mac/aktivnosti/atrakcii/istoriski/), [Grad Skoplje — simboli](https://skopje.gov.mk/mk/footer/fakti-simboli/), [Uprava kulturnog nasleđa — Kale](https://uzkn.gov.mk/mk/wp-content/uploads/2023/02/Skopje-Fortress.pdf).

Ambijenti su stilizovani arkadni preseci, ne ulični planovi ni fotorealistični/1:1 modeli spomenika. Postojeći potvrđeni WGS84 markeri, projekcija i stvarne međugradske rute nisu menjani. Nema novih geografskih placeholder markera. Svi gradovi i bossovi imaju sopstvenu kodom nacrtanu grafiku; za finalni art direction ostaje mogućnost kasnije umetničke obrade.

## Fajlovi i zaštita

Novo: `macedonia_scenery.gd`, `tests/macedonia_cities_test.gd`, ovaj izveštaj.

Izmenjeno: `macedonia.gd`, `macedonia_combat.gd`, `main.gd`, `macedonia_flow.gd` (jedna linija pozadine pri povratku iz Podgorice; sada koristi Podgoricu umesto novog Ohrida), `tools/build_playtest.py`, `tests/test_build_playtest.py`, `README.md`, `docs/NORTH_MACEDONIA.md`. Build manifest sada uključuje novi modul i test. Privremene MCP scene, logovi, JSON i 86 PNG snimaka nalaze se u ignorisanom `build/macedonia-polish-qa/`; nisu shipping resursi.

SHA-256 pre/posle potvrđuje neizmenjene developer campaign save, kontrole, `project.godot`, geografiju, `brimstone.gd` i `combat_progression.gd`. Oba Git stash-a su ostala ista; grana main, HEAD efa2d97. Prethodne lokalne izmene nisu obrisane. Nije izvršen commit, pull, reset ni push. `git diff --check` prolazi; postojeća LF/CRLF upozorenja su samo Git dijagnostika.
