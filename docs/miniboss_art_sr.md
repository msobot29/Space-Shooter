# Završni vizuelni paket minibossova — Hrvatska i BiH

Implementirano 14.12.2026. Osam postojećih minibossova; Zagreb (25) i Drowned King (50) nisu menjani. Nazivi minibossova u kodu ostaju nazivi gradova. Gradovi mogu promeniti mesto u kampanji prema postojećoj izabranoj ruti; nivoi u tabeli predstavljaju kanonski F2 debug raspored.

| Grad / postojeće ime | Debug nivo | Izvorni gabarit, pre zajedničkog skaliranja | Zatečeni identitet i očuvani motivi | Novi materijali |
|---|---:|---|---|---|
| ZADAR | 5 | 166 × 166 | Okruglo telo, šest ploča, četiri bočna peraja, dva duga gornja šiljka | Tirkizna školjka, bronzani rubovi, zubi i mandibule |
| RIJEKA | 10 | 166 × 148 | Oklopljeno telo, bočna peraja, dva duga donja dodatka | Ljubičasto-cijan zvono, naborani pipci, hrskavične ploče |
| SPLIT | 15 | 166 × 154 | Oklopljena okrugla silueta, bočni dodaci, donji polukružni greben | Grimizno-narandžasti rak, klješta i izbrazdan karapaks |
| OSIJEK | 20 | 166 × 140 | Široko telo, četiri peraja, dva gornja roga | Smaragdne zmijolike krljušti, tirkizna organska energija |
| MOSTAR | 30 | 120 × 140 | Petougaoni morski guardian, kratka trokraka kruna, lobanja, korali, peraja | Zlatno-bronzani slojevi, svetli koral, rebrasto tkivo |
| NEUM | 35 | 120 × 140 | Ista postojeća porodica guardiana i ista anatomija emitera | Tamnoplava koža, crveni koral, biserne naslage |
| BANJA LUKA | 40 | 120 × 140 | Ista porodica, široka ramena, kruna i jade peraja | Zeleni kalcifikovani koral, stara bronza i zlato |
| TUZLA | 45 | 120 × 140 | Ista porodica, slojevit torzo, lobanja, bočni emiteri | Bakar, so, tamni orihalkum, jantarni akcenti |

## Zatečena borba i vizuelni događaji

`boss_visual_config.gd` nije menjan. Skala ostaje `W * fraction / width`. Hitboxovi Hrvatske ostaju centralni krug poluprečnika 65 i bočni eliptični delovi na (±65, −5), osa 18 × 27; BiH zadržava krug poluprečnika 60 na (0, 10). Štit prati postojeće eliptične ose. U funkcijama kolizije i porekla projektila nema izmena.

Hrvatski minibossovi su prethodno imali rotirajuće geometrijske ploče, svetlo jezgro i dve svetleće elipse štita. BiH je koristila isti oslikani guardian atlas za četiri grada, uz različite nijanse i postojeće oči na (±6, −38). Nisu imali posebno simulirane lomljive ploče ni zasebne damage spriteove. Zatečena eksplozija koristila je radijalni talas, poligonalne krhotine i varnice.

Štit ostaje 70% osnovnog HP-a, raspodeljen u dva vizuelna prstena, bez regeneracije. Nema uvedene nove mehanike oklopa. HP u kanonskoj ruti je 200/270/340/410 i 550/620/690/760. Promena borbene faze ostaje na 47,5% HP-a.

Hrvatski spread ostaje pet projektila na lokalnim (−84,38), (−42,38), (0,38), (42,38), (84,38); BiH ostaje tri na (−42,38), (0,38), (42,38). Transformacija ostaje `boss_attack_origin`. Spoljna hrvatska porekla su već u zatečenom kodu bila 1 jedinicu izvan poluširine 83; nisu pomerena. Nišanjen napad koristi zatečeni `boss_warning_x` i Y lokalnog (0,38), uz tri odnosno dve trake. To je postojeći napad koji se poravnava sa igračem, pa poreklo X nije nužno na anatomskom emiteru.

Redosled spread / radijalni napad / nišanjen napad, brzine i razmaci nisu menjani. Radijalni napad koristi centar tela, postojeći `SPIN_WARNING=1.5`, postojeće otvore i brzine 350/410. Nišanjenje zadržava 0,7 s upozorenja. Hrvatski interval ostaje 1,5/1,2 s; bosanski 2,15/1,75 s.

## Novi asseti i animacija

Osam originalnih raster ilustracija generisano je ugrađenim imagegen alatom, bez tuđih referenci ili preuzetih bossova. Izvori i promptovi su u `assets/minibosses/`. Alfa kanal je sačuvan. Offline Godot alat pravi 512 × 512 teksture sa mipmapama; pri crtanju se vraćaju navedene proporcije, bez promene skale borbe.

Za svaki grad postoje `*-source.png`, `*-sprite.png/.res`, `*-body.png/.res`, `*-fins.png/.res`, `*-shard.res` i gradski `.tres`. Telo i spoljni dodaci su nedestruktivni maskirani slojevi. Shader daje ograničeno organsko pomeranje, usmereno rubno svetlo, kontrolisano svetlo energije, kratak udarni odsjaj i postepene površinske pukotine vezane za HP. Postojeći cooldown, upozorenje i spin pokreću punjenje emitera, oči i kružne energetske akcente. Vizuelni udar traje 0,13 s i koristi postojeći `level_time`; ne dodaje borbeni timer.

Smrt koristi teksturisane fragmente istog oklopa, varnice i postojeći energetski talas. Broj fragmenata je ograničen profilom, podrazumevano 12. Oni se gase unutar postojeće liste efekata, koja ih uklanja posle originalnih 1,1 s. Nagrade, +300 scrap, orb, callbackovi i završetak nivoa ostaju postojeći.

## Kratko uputstvo za art direktora

U Godot Inspectoru otvoriti `assets/minibosses/<grad>.tres`. Parametri se primenjuju samo na prikaz:

- `main_color`: globalna korekcija osnovne palete; bela čuva originalne boje.
- `secondary_color`: boja očiju, emitera i energetskih detalja.
- `rim_color`, `rim_intensity`: boja i jačina rubnog svetla.
- `glow_intensity`: količina energetskog osvetljenja.
- `armor_color`: korekcija toplih metalnih materijala i fragmenata.
- `shadow_strength`: jačina lokalne senke ispod siluete.
- `animation_intensity`: amplituda organskog pomeranja; 0 ga isključuje.
- `explosion_color`: boja talasa i varnica pri uništenju.
- `particle_density`: broj kratkotrajnih fragmenata i varnica, 0–20.

Promene sačuvati i ponovo pokrenuti scenu. Za veće anatomske izmene izmeniti odgovarajući originalni PNG, pa pokrenuti `tools/bake_miniboss_assets.gd` kroz Godot sa `--headless --path . --script`. Manifest eksplicitno uključuje `.res` zavisnosti za export. Nema generisanja slike, promene veličine tekstura niti čitanja source PNG-a u svakom frejmu.

## Provera, snimci i ograničenja

`tests/miniboss_art_capture.gd` ulazi kroz postojeći F2 selector za svih osam gradova, zatim koristi stvarni `main.gd` renderer i stvarne gradske pozadine. Snimci stanja pripreme i oštećenja koriste kontrolisano postavljanje postojećih vizuelnih promenljivih. Ovo nisu dokazi neprekidnog ručnog prelaska cele kampanje.

Snimci su u `build/miniboss-final-qa/`: `before-<grad>-gameplay.png`, `after-<grad>-gameplay.png`, `*-charge.png`, `*-damage66.png`, `*-damage33.png`, `*-shield-impact.png`, `*-destruction.png`. Pojedinačni providni pregledi su `assets/minibosses/<grad>-sprite.png`. Posebni kontakt listovi su `croatia-comparison.png` i `bosnia-comparison.png`; alat je `tools/miniboss_comparison_sheet.gd`.

Rezultati merenja i provera nalaze se u `before-results.json`, `after-results.json`, `gameplay-invariants.json`, `gameplay.log` i MCP zapisu. Pre merenja je 20 frejmova zagrevanja; meri se narednih 80, sa v-sync ograničenjem. Rezultati važe za kontrolisane miniboss scene na 960 × 1280, a ne za najteži mogući roj neprijatelja. Uporediti median i p95 u JSON datotekama.

Ograničenja: detaljne teksture su generisane raster ilustracije; ne predstavljaju ručno oslikan svaki animacioni kadar. Pokreti su suptilna deformacija i slojeviti svetlosni efekti, bez punog skeletnog riga i ručno animiranih pojedinačnih klješta. Materijali se mogu korigovati parametrima, ali precizno prebojavanje svakog korala zahteva izmenu izvora. Shaderove pukotine su vizuelne, nemaju zasebno odvajanje oklopa jer takva mehanika nije postojala. Sitne gravure se prirodno gube na najmanjoj veličini prozora. Lokalni CLI prikazuje upozorenje sertifikata i povremeno zabranu pisanja shader cache-a u korisnički folder; to nije nedostajuća tekstura ili GDScript greška.

## Obuhvat fajlova

Jedini postojeći izmenjeni izvor ovog zadatka je `main.gd`: povezivanje prikaza, udarca, označavanja i crtanja smrti. Dodati su `miniboss_art.gd`, `miniboss_art_manifest.gd`, `miniboss_art_settings.gd`, direktorijum `assets/minibosses/`, dva alata u `tools/`, tri QA fajla u `tests/` i ovaj vodič. Godot generiše njihove `.uid` i PNG `.import` datoteke. Zatečene izmene u projektu, `project.godot`, save podaci, backgrounds, obični neprijatelji i Git stash nisu menjani ovim zadatkom. Nije izvršen commit, push, pull ili reset.
