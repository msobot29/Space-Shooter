# Uklanjanje dekorativnog kružnog efekta minibossova

Uklonjen je preostali dekorativni charge efekat iz `miniboss_art.gd`: šest kratkih rotirajućih lukova na poluprečniku 43 oko jezgra. Obrisana je cela grana crtanja, njena `spin`/`rotation_phase` polja i povezivanje sa časovnikom pripreme. Nije zamenjena drugim prstenom, krugom ili aurom.

Iz `miniboss_attacks.gd` uklonjene su i dodatne oznake prolaza. Priprema sada prikazuje crveni **DANGER!** i zadržava postojeći eye glow. Statični detalji oružja, cockpit staklo i njegovo osvetljenje ostaju deo artworka, a ne novi kružni telegraph.

Referentni screenshot sa crvenim pravougaonikom nije bio dostupan u dostavljenom kontekstu. Zato je identifikacija urađena pregledom preostalih draw poziva i stvarnim F2 prikazom. Veliki stari rozi telegraph već je bio isključen iz grane ovih minibossova; ovim korakom uklonjen je i preostali unutrašnji kružni charge ukras. Legitiman plavi shield HP prikaz nije uklonjen.

## Šta je sačuvano

- Boss shield HP, oba stvarna shield prstena, efekat pogotka u štit i sposobnost na R.
- Osam jedinstvenih attack pattern-a i njihovi prolazi. Sve funkcije za konstrukciju i ispaljivanje u `miniboss_attacks.gd` su identične početnom stanju ovog zadatka; promenjeno je samo crtanje upozorenja i njegov tekst.
- Artwork, pilot, peraja, vilica, usta, shaderi, resursi, destrukcija, gradske pozadine i environmental efekti.
- HP, damage, hitboxovi, brzine, kretanje, tajmeri, progression, save/load i dropovi. `main.gd` nije menjan: svih 270 funkcija identično je početnom stanju.

## Provera

Kroz postojeći F2 selector provereni su Zadar, Rijeka, Split, Osijek, Mostar, Neum, Banja Luka i Tuzla. Za svaki su sačuvani kadrovi sa legitimnim štitom, pogotkom u štit, upozorenjem bez štita i funkcionalnim napadom.

Render suite: **73 provere, 0 neuspeha**. U uzorkovanju 128 tačaka na tri susedna radijusa oko prethodnog velikog roze telegrapha pronađeno je **0 roze uzoraka kod svih osam minibossova**, u stanju pripreme bez štita i projektila. To dopunjuje pregled koda i snimaka; nije tvrdnja da se ružičasti projektili samih napada uklanjaju.

Ponovljena provera jedinstvenih napada: **58.788 provera, 0 neuspeha**, uključujući 432 kombinacije posebnih napada i 144 kombinacije preklapanja specijalnog, nišanjenog i običnog rafala. Štit nije potreban za pronađene putanje izbegavanja. F2 render provera potvrđuje i da R aktivira pravi Shield i sprečava gubitak života.

SHA256 provera 191 praćenog izvora/visual/config fajla pokazuje promene samo u `miniboss_art.gd` i `miniboss_attacks.gd`. Izvorne i izvedene teksture, shaderi, konfiguracije, pozadine i `project.godot` su identični. Postojeća okruženjska poruka CLI-ja o sistemskim sertifikatima nije greška projekta. Završni MCP zapis je sačuvan uz QA rezultate.

## Fajlovi i snimci

Izmenjeni su `miniboss_art.gd`, `miniboss_attacks.gd` i postojeći `tests/miniboss_pattern_suite.gd` radi novog tačnog teksta `DANGER!`.

Dodati su `tests/miniboss_effect_removal_suite.gd`, `tests/miniboss_effect_removal_capture.gd`, `tests/miniboss_effect_removal_visual.tscn`, `tools/miniboss_effect_removal_sheet.gd` i ovaj dokument, uz pripadajuće Godot UID fajlove kada ih engine generiše.

Snimci i dokazi: `build/miniboss-effect-removal-qa/`. Kontakt list svih osam je `all-minibosses-no-decoration.png`. Po gradu: `*-warning-no-shield.png`, `*-legitimate-shield.png`, `*-shield-impact.png`, `*-attack.png`. Rezultati: `render-results.json`, `mcp-results.json`, `mcp-debug.json`, `file-parity.json`, `function-parity.json`, `attack-function-parity.json`, `render.log` i `patterns.log`.

Nije izvršen commit, push, pull ili reset. Sačuvane su zatečene lokalne izmene, korisnički save podaci i Git stash.
