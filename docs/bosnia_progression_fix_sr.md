# Ispravka napredovanja kroz Bosnu i Hercegovinu

Datum: 7. novembar 2026. Godot: 4.7.2.

## Tačan uzrok

`advance_hq_dialogue()` je nakon hrvatskog HQ debrifinga eksplicitno postavljao Level 26, stanje `shop` i snimao taj checkpoint. Nije otvarao bosansku mapu. Shop je zato iscrtavao poruku o oslobođenju i podrazumevani Mostar, iako nijedna bosanska misija nije počela.

Dodatni problem zajedničkog koda bio je poistovećivanje izabrane rute (`city_route`, koja već sadrži aktivni grad) sa brojem oslobođenih gradova. Staro uslovno određivanje prestonice moglo je da tretira Tuzlu kao poslednji grad umesto Sarajeva. F2 je takođe zadržavao taj zastareli redosled.

## Implementacija

- HQ sada otvara mapu tek posle potvrđenog završetka hrvatskog Guardiana. Dostupni su Mostar, Neum, Banja Luka i Tuzla; Sarajevo ostaje zaključano.
- Novi zajednički modul razdvaja izabranu rutu i `city_blocks_completed`. Izbor grada ne daje oslobođenje.
- Oslobođenje zahteva peti nivo bloka, stvarni poraz njegovog bossa, završenu obradu nagrada i odgovarajući prethodni broj pobeda. Ponovljeni callback ne dodaje pobedu.
- Četiri slobodno izabrana grada dobijaju blokove 26–30, 31–35, 36–40 i 41–45. Sarajevo je uvek 46–50. Boss metapodaci prate aktivni grad; Level 50 ostaje Drowned King sa postojećim borbenim pravilima.
- Shop pri završetku grada može da se otvori samo za stvarno završen blok. Postojeće čekanje nagrada, pre-boss Shop i putanja povratka na mapu ostaju očuvani. Shop ne bira sledeći grad.
- Ulazak na mapu čisti stari brojač talasa. Izbor, postojeći let i uvod zatim pokreću prvi talas, bez lažnog oslobođenja ili completion Shopa.
- F2 inicijalizuje izolovan broj prethodno završenih blokova, aktivni grad i prethodne regionalne orb milestone zastavice. Koristi isti scheduler, borbu i prelaze; povratak vraća prethodno stanje.
- Hrvatski Zagreb koristi isti princip potvrđenih pobeda. Skopje i Beograd već imaju odvojene brojače završenih gradova; njihova produkciona logika nije menjana.

## Save/Continue i ograničenja migracije

Stari važeći save bez novog brojača dobija izveden broj ranije završenih blokova. Poznati neispravni `shop` checkpoint na 26 bez izabranog bosanskog grada vraća se na mapu; isti checkpoint sa izabranim aktivnim gradom vraća se u igranje bez dodavanja pobede. Učitavanje samo po sebi ne prepisuje fajl. Pre svakog novog upisa validira se ceo checkpoint.

Namerno kontradiktoran sačuvani broj pobeda odbija se uz obaveštenje, bez prepisivanja postojećeg fajla. Nezavršene stare kampanje koje su već igrale Sarajevo pre poslednjeg bloka takođe zahtevaju ručni pregled: nije bezbedno preimenovati ostvarene pobede ili obrisati gradove. Takav fajl ostaje sačuvan, a Continue se ne nudi. Potpuno završeni istorijski bosanski redosledi ostaju očuvani za HQ i kasnije regione.

Stvarni lokalni `campaign_save.cfg` proveren je samo za čitanje: verzija 1, Level 1, aktivna Rijeka, izveden broj završenih blokova 0. Dekodiranje je uspešno i SHA-256 fajla ostao je neizmenjen.

## Fokusirani rezultati

| Provera | Rezultat |
| --- | --- |
| Bosanska progresija, svih 24 redosleda, blokovi, Sarajevo, nagrade, Shop, save i F2 | 17.473 provere, 0 neuspeha |
| Renderovana putanja kroz stvarni scheduler i završetke blokova | 498 provera, 0 neuspeha |
| Ista vizuelna scena preko Godot MCP | 498 provera, 0 neuspeha |
| Šest srpskih redosleda i otključavanje Beograda | 150 provera, 0 neuspeha |
| Finalni susret | 424 provere, 0 neuspeha |
| Spawn/LevelIntro regresija | 145 provera, 0 neuspeha |

Bosanski testovi obuhvataju stvarni poraz hrvatskog Guardiana 25 → nagrade → HQ → mapu, Mostar 26 sa prvim talasom, svih pet nivoa svakog bloka, city boss identitet, mapu posle Shopa, Sarajevo 46–50 i sledeći HQ/Montenegro checkpoint. Automatizovani vozač koristi invulnerabilnost i ubrzano izvršava korake istog gameplay koda; ovo nije ljudski gameplay playtest.

MCP projekat je pokrenut, izlaz pregledan i test proces zaustavljen. Nema runtime GDScript grešaka. Godot prijavljuje problem čitanja Windows root certificate store; testovi se završavaju uspešno. Jedno očekivano upozorenje o odbijenom upisu potiče iz namernog testa neispravnog checkpointa.

Vizuelna provera: prozor 1280×720, postojeći gameplay viewport 960×1280 i svet 900×1200. Geometrija sveta, položaj igrača, pozadine, neprijatelji i boss balans nisu menjani. Nije rađen novi FPS benchmark niti iscrpan ljudski prolaz kampanje.

## Snimci i dokazi

- [Bosanska mapa: četiri dostupna grada, Sarajevo zaključano](../build/bosnia-flow-qa/bosnia-map-four-available-sarajevo-locked.png)
- [Mostar Level 26, Wave 1/2, bez Shopa i oslobođenja](../build/bosnia-flow-qa/mostar-level26-wave1.png)
- [Mapa nakon stvarnog završetka Mostara](../build/bosnia-flow-qa/bosnia-map-mostar-liberated.png)
- [Sarajevo otključano nakon četiri završena grada](../build/bosnia-flow-qa/bosnia-map-sarajevo-unlocked.png)
- Logovi i JSON rezultati: `build/bosnia-flow-qa/` (`headless.log`, `report.json`, `render-report.json`, `mcp-report.json`, `mcp-output.json`, regresioni logovi i `real-save-read-only.log`).

## Fajlovi izmenjeni u ovoj ispravci

Produkcija: `main.gd`, novi `city_campaign_progress.gd`, `debug_level_select.gd`.

QA: novi `tests/bosnia_flow_suite.gd`, `tests/bosnia_flow_test.gd`, `tests/bosnia_flow_visual.gd`, `tests/bosnia_flow_visual.tscn`, `tests/bosnia_flow_mcp.tscn`; prilagođene početne fixture vrednosti u `tests/boss_viewport_suite.gd` i `tests/debug_campaign_parity_suite.gd`; postojeći test u `tests/serbia_suite.gd` usklađen sa ranije implementiranim LevelIntro intervalom. Dokumentacija: ovaj izveštaj i link u README.

`project.godot`, srpski produkcioni moduli, makedonski flow i finalni susret imaju isti sadržaj kao na početku ove ispravke. Prethodne lokalne izmene ostaju prisutne. Nije rađen reset, restore, staging, commit ili push; oba stasha ostaju sačuvana.

Preporučena ljudska provera: Continue kroz stvarni HQ dijalog i ručno igranje jednog bosanskog bloka sa Shopom. Retke nezavršene legacy kampanje sa ranije izabranim Sarajevom zahtevaju odluku autora o migraciji, uz očuvan originalni save.
