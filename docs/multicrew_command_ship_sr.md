# Višečlani komandni brod — dizajn i art konfiguracija

Igračev brod sada predstavlja oklopljeni komandni brod otpora približne vizuelne dužine **27 metara**, sa srebrnim trupom i crvenim panelima. Šest komandnih mesta, široko panoramsko staklo, međupalubni paneli, servisni otvori i odvojeni energetski odeljci daju merilo većeg plovila bez povećanja njegovog gameplay prostora.

## Posada i raspored

Kapetan je **Srbin**, na prednjem centralnom mestu mosta. Pet oficirskih stanica predstavljaju Hrvatsku, Bosnu i Hercegovinu, Crnu Goru, Severnu Makedoniju i Srbiju. Šest zasebnih silueta sedi u dva reda po tri; kapetan ima izdvojenu komandnu poziciju. Nacionalnosti su definisane u vizuelnim metapodacima `player_ship_art.gd`, a ne predstavljene pretpostavkama o izgledu ljudi. Postojeći dijalozi nisu menjani.

Široki most ima armirane pregrade, šest stolica i konzole. Siluete imaju blago pomeranje tela/ruku, a preko njih se crta osvetljenje stakla. U uvećanom art pregledu jasno se čita raspored posade; na postojećoj maloj gameplay veličini figure su nužno sitne. Nisu uvedeni novi NPC-jevi, statovi posade ili putničke mehanike.

Trup sadrži:

- Dva plava glavna motora i male bočne manevarske mlaznike.
- Integrisane leve/desne oružne module sa vizuelnim trzajem pri stvarnom ispaljivanju.
- Dva shield-generator kućišta i centralni cijan reaktor.
- Odvojeni amber/zlatni BRIMSTONE odeljak, sa narandžasto-zlatnim osvetljenjem i vodovima tokom postojeće aktivacije.
- Zatvoren, neutralan srebrno-beli nosač na pramcu za buduće objedinjeno white-orb oružje. To je rezervisan dizajnerski prostor, bez nove funkcionalnosti.

## Gabariti i zajednički renderer

Autorovani hull pravougaonik ostaje **X −36…36, Y −34…25**, odnosno **72 × 59** postojećih jedinica. To je isti maksimalni envelope prethodnog proceduralnog trupa; dužina od 27 m je vizuelna/story skala, ne nova mera u kolizijama.

Banking se izvodi isključivo transformacijom prikaza i dodatno uklapa rotirani trup unutar istog pravougaonika. Centar broda, clamp, hitbox, brzina i svi muzzle položaji ostaju postojeći. Motorni plamen prati postojeću granicu dužine prema `engine_power`; putni/ram boost ne povećava collision footprint. Nema novih trajnih sprite čvorova koji bi ostali nakon uništenja broda.

`draw_player_ship_25d()` u `main.gd` sada prosleđuje crtanje u `player_ship_art.gd`. Zbog toga gameplay, gradski letovi, Crna Gora, Severna Makedonija, Srbija i finalna borba koriste isti model i zadržavaju postojeće spoljašnje transformacije i pozicije. Posebna plava oznaka na HQ povratnoj mapi takođe je zamenjena istim modelom sa dva motora, uklopljenim u stari mali marker. HQ komandni centar dobio je mali ekran statusa broda, a HUD života istu srebrno-crvenu sličicu.

`final_encounter.gd` i `final_encounter_art.gd` su byte-for-byte nepromenjeni. Njihov postojeći poziv zajedničkog renderer-a prikazuje novi brod, dok postojeći white-orb snop, tajmeri, kapetanove/posadine replike, nalet, uništenje, epilog i poslednja žrtva na Level 100 ostaju isti.

## Asseti i animacija

Ugrađeni imagegen je napravio originalni raster `assets/player_ship/command-source.png`. Tačan prompt, alat i izvorna putanja su u `provenance.json`, a SHA256 izvora u `source-hash.json`. Nisu korišćeni tuđi sprite paketi ili filmske reference. Polazni repo renderer bio je plav i proceduralan; nova srebrno-crvena paleta prati zahtev ovog zadatka.

`tools/bake_player_ship.gd` offline priprema trup, izdvojene crvene panele i svetlo mosta. Resize koristi premultiplikovanu alfu i popravku RGB ivica. Visoka rezolucija služi velikom art pregledu, unapred filtrirane 144 × 118 teksture gameplay-u, a 48 × 40 sličica malim HUD/map prikazima. Runtime koristi eksplicitno preloaded `.res` zavisnosti, keširane meshove i jednu zajedničku meku teksturu za svetlo motora. Ne dekodira niti generiše PNG slike tokom frejmova.

Animirani su izduvi oba motora, unutrašnje osvetljenje, sitne kretnje šest silueta, navigaciona svetla, manevarski mlaznici pri bankingu i povrat oružnih cevi nakon stvarnog skoka fire cooldown-a. Vizuelni keš pamti samo prethodni X/časovnik za izračunavanje nagiba i trzaja; ne menja podatke igrača.

## Art direktor — parametri

Otvoriti `assets/player_ship/visual-settings.tres` u Godot Inspector-u, sačuvati izmene i ponovo pokrenuti scenu.

| Parametar | Šta podešava |
|---|---|
| `hull_tint` | Globalnu korekciju materijala trupa; bela čuva original |
| `red_panels_tint` | Zasebnu korekciju crvenih panela na velikom/gameplay modelu |
| `engine_color`, `exhaust_intensity` | Boju i jačinu vizuelnog izduva |
| `cockpit_color`, `cockpit_illumination` | Boju i puls svetla iza/na staklu mosta |
| `crew_color`, `crew_head_color` | Kontrast silueta i glava |
| `crew_positions` | Šest lokalnih mesta u istom hull koordinatnom sistemu; indeks 1 je kapetan |
| `crew_motion` | Amplitudu pomeranja posade |
| `navigation_intensity` | Jačinu navigacionih svetala |
| `mechanical_motion` | Amplitudu vizuelnog trzaja oružja |
| `banking_angle` | Najveći vizuelni nagib; uklapanje trupa i dalje čuva envelope |
| `reactor_color` | Boju reaktora i lokalnih generator detalja |
| `brimstone_color`, `brimstone_intensity` | Narandžasto-zlatnu aktivaciju postojećeg BRIMSTONE-a |
| `shadow_strength` | Lokalnu senku ispod trupa |

Glavni art parametri nemaju uticaj na fiziku ili damage. Mala HUD sličica čuva originalne boje crvenih panela; precizna izmena njenih boja radi se ponovnim pečenjem iz izvora. Za promenu anatomije/panela izmeniti izvor, pa pokrenuti Godot sa `--headless --path . --script tools/bake_player_ship.gd`. Narativni raspored država i kapetana ostaje u `CREW` metapodacima i pokriven je QA proverom.

## Validacija i poznata ograničenja

Fokusirani render suite: **49 provera, 0 neuspeha**. Provereni su stari envelope pri više uglova bankinga, šest stanica/pet država/srpski kapetan, odsustvo borbenih side effect-a tokom crtanja, stvarna aktivacija BRIMSTONE-a, trzaj nakon stvarnog ispaljivanja i banking nakon stvarnog pomeranja.

Snimljeni su nivoi 3, 30, 51, 56 i 78, kao i gradski let, HQ, HQ povratak, Montenegro travel, Level 100 battle, kapetanova i posadina poslednja replika i finalni nalet. Povezani Level 100 story izvori nisu menjani. Postojeći test oružja prolazi **816 provera**, a kompletan test završnog susreta **424 provere**, bez neuspeha.

Na GTX 1050 Ti / OpenGL / Godot 4.7.2, kontrolisane scene sa v-sync ostaju približno **60 FPS**. Standalone uzorci daju median oko 16,66 ms, uz p95 oko 16,70–16,76 ms. Ovo je kratko render merenje, a ne stres test najgušćeg mogućeg roja.

265 funkcija `main.gd` identično je početnom stanju. Promenjeno je pet funkcija za crtanje: brod, HUD, HQ povratak, HQ prikaz i vizuelni dispatcher pozadine. U poslednjem je ispravljen postojeći problem gde je nivo 51 ulazio u BiH renderer i pokušavao da otvori nepostojeću teksturu `podgorica`; sada koristi već postojeći BRIMSTONE renderer. Nisu menjani asseti ili animacije pozadine. Šest zaštićenih story/mechanics/config fajlova ima identične SHA256 vrednosti.

`ship_status_test.gd` ima **tri zatečena neuspeha od 523 provere**: očekuje `playing` nakon Continue, a postojeći nivo-intro tok ispravno ostaje u `intermission`, uz uspešno dekodiran save. Isti rezultat reprodukovan je sa prethodnim renderer funkcijama u izolovanom baseline-u; save/load i taj test nisu menjani ovim zadatkom. Dokaz je `baseline-ship-status.log`.

Posada je sloj stilizovanih silueta, ne detaljno animiranih ljudskih likova. Pri gameplay veličini ne mogu se čitati lica ili nacionalnosti; raspored, broj osoba i veliki most komuniciraju višeljudski komandni brod, a uvećani preview prikazuje detalje i roster. Fina tekstura se namerno prefiltrira za stabilnost na maloj veličini.

## Fajlovi i snimci

Izmenjen postojeći produkcijski fajl: `main.gd`. Dodati: `player_ship_art.gd`, `player_ship_visual_settings.gd`, `assets/player_ship/`, `tools/bake_player_ship.gd`, `tests/multicrew_ship_suite.gd`, `tests/multicrew_ship_capture.gd`, `tests/multicrew_ship_visual.tscn` i ovaj dokument, uz Godot UID/import datoteke.

`build/multicrew-ship-qa/command-ship-detail.png` je detaljan pregled. U istom direktorijumu su `gameplay-level*.png`, `gameplay-banking.png`, `gameplay-weapon-recoil.png`, `gameplay-brimstone-active.png`, `croatia-city-travel.png`, `montenegro-travel.png`, `hq-command-center.png`, `hq-return-map.png` i četiri `level100-*.png` kadra. `render-results.json`, `mcp-results.json`, `mcp-debug.json`, `function-parity.json`, `protected-parity.json` i logovi sadrže rezultate i granice provere.

Nije izvršen commit, push, pull ili reset. Zatečene lokalne izmene, korisnički save podaci i Git stash su sačuvani.
