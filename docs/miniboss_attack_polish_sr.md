# Hrvatska i BiH — dorada miniboss napada

Primenjeno samo na postojeće minibossove: Zadar, Rijeka, Split, Osijek, Mostar, Neum, Banja Luka i Tuzla. Kanonski F2 nivoi su 5/10/15/20 i 30/35/40/45. Izbor grada u postojećoj kampanji može menjati redosled; filter koristi miniboss nivoe, bez zavisnosti od vizuelnog renderer-a.

## Napad i upozorenje

Pun kružni napad zamenjen je usmerenim rafalom u dva istovremena reda. Svi projektili imaju pozitivnu Y brzinu i idu prema donjem delu arene. U oba reda ostaje centralni prolaz širok 24 stepena. Spoljni prolazi ostaju dostupni kako se lepeza širi.

Sačuvan je stvarni prethodni broj projektila. Stari napad nije ispaljivao svih 48 kandidata: preskakao je dva prolaza u zavisnosti od položaja igrača. Novi modul izračunava isti broj za isto stanje, pa ga raspoređuje u lepezu. Ne koristi RNG.

Razmaci:

| Formacija | Pre | Posle |
|---|---:|---:|
| Običan spread, lokalni razmak | 42 | 33,6 |
| Nišanjena traka, osnovni razmak | 22 | 17,6 |
| Razmak susednih zraka unutar krila lepeze | 7,5° u starom prstenu | 6° |

Bosanski nišanjeni napad koristi postojeće trake −1 i +1, pa se stvarni razmak između njegova dva projektila smanjuje sa 44 na 35,2. Hrvatski i dalje ima tri nišanjena projektila; običan spread zadržava pet projektila u Hrvatskoj i tri u BiH. Novi redovi lepeze odvojeni su 33,6 jedinica duž pravca leta.

Brzine pripremljenog rafala ostaju 350/410 prema borbenoj fazi. Veličine, kolizija, damage, brzine ostalih projektila, broj hitaca i tajmeri nisu menjani. Priprema i dalje traje 1,5 s, sa postojećim kretanjem i animacijom. Redosled spread / pripremljen rafal / nišanjenje i cooldown ostaju isti. Oba reda se stvaraju jednom, na postojećem događaju ispaljivanja; nema novog tajmera ili dodatnog napada.

U tom istom prozoru pripreme prethodni tekst `360 ATTACK! R SHIELD!` zamenjen je tekstom **DANGER!**: crven, podebljan dodatnim potezom, sa tamnim rubom i blagim pulsiranjem. Nestaje čim se prozor pripreme zatvori i rafal bude ispaljen. Postojeća animacija i prsten pripreme su sačuvani. Nišanjeni napad zadržava svoju postojeću crvenu traku upozorenja od 0,7 s. Shield sposobnost i R binding nisu menjani.

## Očuvan izgled i obuhvat

Nisu menjani peraja, vilica, usta, pilot/kokpit, oklop, svetlo, eksplozije, gradske pozadine ili environmental animacije. SHA256 poređenje svih 190 praćenih visual/config fajlova daje **0 promena**. Tu su i `project.godot`, konfiguracija gabarita i renderer projektila.

Level 25 i Level 50 su izričito izuzeti iz novog modula; njihovi spread razmaci i posebni napadi ostaju postojeći. Kasniji regioni i obični neprijatelji nisu u obuhvatu.

Promenjen je `main.gd`: povezivanje modula, dva obračuna razmaka, usmeravanje pripremljenog rafala i izbor teksta upozorenja. Dodati su `miniboss_attacks.gd`, `tests/miniboss_attack_capture.gd`, `tests/miniboss_attack_suite.gd`, `tests/miniboss_attack_visual.tscn` i ovaj dokument. Godot može dodati njihove `.uid` fajlove. Od postojećih funkcija u `main.gd` promenjene su samo `update_boss`, `fire_radial_barrage` i `_draw`; ostalih 267 je identično početnom stanju zadatka.

## QA

- Svih osam minibossova pokrenuto je kroz postojeći F2 selector, potom kroz postojeći boss intro u izolovanom test profilu. Nema upisa u korisnički save ili video podešavanja.
- Fokusirana provera: **39.559 provera, 0 neuspeha**. Sačuvani su početni zapisi projektila i novog ponašanja za poređenje stvarnog broja hitaca, kao i screenshotovi pripreme pre/posle.
- Za obe borbene faze, širine 720/900/1080 i po tri položaja bossa i igrača proverene su **432 kombinacije**. Svaki projektil ide nadole i zadržava prethodnu brzinu i broj. Analitička provera najbližeg prilaza našla je horizontalnu putanju izbegavanja sa 0,2 s reakcionog vremena, postojećom osnovnom brzinom broda i dodatnom sigurnosnom marginom: najmanje 32 jedinice od projektila naspram postojeće kolizije od 26.
- Provereno je tačno smanjenje običnih i nišanjenih razmaka od 20%, nepromenjeni cooldown u obe faze i odsustvo ranog ispaljivanja tokom pripreme.
- DANGER je aktivan tokom pripreme, a neaktivan u trenutku ispaljivanja. R aktivira pravi Shield i blokira postojeću koliziju projektila u svih osam susreta.
- Filter obuhvata tačno osam dozvoljenih nivoa. Guardian testovi potvrđuju izuzeće 25/50 i nepromenjene njihove razmake. Postojeći `boss_viewport_test.gd` prolazi **26.816 provera, 0 neuspeha**, uključujući finalne Guardiane i kasnije regione.
- MCP scena: `tests/miniboss_attack_visual.tscn`. Dijagnostika je u `build/miniboss-attack-qa/mcp-debug.json`. U završnoj proveri nema novih grešaka skripti ili shadera. CLI i dalje prijavljuje postojeće okruženjsko upozorenje sistemskih sertifikata.

QA je kontrolisana provera obrazaca i geometrije izbegavanja, a ne tvrdnja da igrač ne može primiti štetu u proizvoljnoj kombinaciji kretanja i ranije ispaljenih projektila.

Dokazi: `build/miniboss-attack-qa/before.json`, `after.json`, `mcp-results.json`, `visual-parity.json`, `function-parity.json`, `after.log`, `regression.log`. Po gradu postoje `before-<grad>-warning.png`, `after-<grad>-warning.png`, `after-<grad>-release.png` i `after-<grad>-spread.png`. Na release/spread snimcima DANGER više nije prisutan, dok je centralni prolaz vidljiv.

Postojeće lokalne izmene, save podaci i Git stash nisu menjani. Nije izvršen commit, push, pull ili reset.
