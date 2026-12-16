# Bosnia — ispravka plutajućih dekoracija

## Tačan uzrok

Problem je nastao u prethodnoj integraciji novih tekstura u `bosnia_art.gd`. Posle `repeat()` crtanja detaljnog grada, petlja `for n in range(7)` pozivala je `DAMAGE.burn()` na proizvoljnim pozicijama: X = 16%/84% širine, Y iz nezavisnog near scroll-a. Ti narandžasto-smeđi trouglasti elementi su plamenovi iz `destroyed_city.gd::prepare_burn()`, uz njihove dimne plume, a ne novi enemy spriteovi ili teksturni debris.

U Mostaru se tekstura pomera preko `bg_scroll_far` brzinom 22, dok je plamen koristio `bg_scroll_near`, brzinu 90. Dodatno je lokalni `near_period` bio 1360, dok update Mostar near sloja wrapuje na 1560. Plamen stoga nije mogao ostati vezan za isti krov. Ostali gradovi takođe su koristili nezavisne near satove i proizvoljne pozicije preko nove ilustracije.

Pregledani su i pozivi `CITY_DAMAGE.patch/draw`, položaji, transformi i redosled crtanja. Bosanski gradski wrapperi već ne crtaju stare proceduralne zgrade/patch dekoracije; `CITY_DAMAGE.draw` je ovde samo grading. Nema zasebnog Z-index problema: sve su neposredne CanvasItem draw komande ispod gameplay-a. Problem je položaj/sat izvora vatre.

## Ispravka

- Uklonjen je neusidreni sedmočlani near fire overlay za svih pet bosanskih gradova.
- Dodata su po dva ručno pregledana UV sidra na oštećenim krovovima/ruševinama svake shipping teksture, van gornje blend zone.
- Vatra i dim se crtaju uz svaku instancu terrain tile-a: isti origin, širina, visina, scroll offset i wrap. Samo izgled plamena/dima animira se preko `scenery_time`; baza efekta ne menja lokalni položaj.
- Zadržan je postojeći keširani fire/smoke renderer i njegov performance/accessibility prekidač. Efekti su manji i diskretni, bez novih tekstura, čvorova ili shader-a.
- Nove detaljne pozadine, grading, vodeni odsjaji, scroll updateri, brzine i ostale kampanje nisu menjani. Crtanje enemy/boss spriteova u istom fajlu ostalo je neizmenjeno.

## Vizuelna provera

Reprodukcija: stvarni `main.gd::_draw()` u izolovanom fixture-u, **Mostar 28, Wave 2/2**, postojeći spawn-wave podaci, bez normalnog startup-a i upisa u save. Pre ispravke jasno su vidljivi generički plamenovi preko kupole, fasada i ulica. Posle ispravke izvori su na odabranim otvorenim krovovima i putuju zajedno s njima.

Za svaki grad je renderovan ceo originalni scroll wrap, uključujući njegov kraj. Ubrzani test pomera scenery za 0,1 simulirane sekunde po renderovanom frejmu; neprijatelji su zamrznuti u Wave 2 formaciji kako bi se izolovao problem okruženja. Nije ručno odigrana cela borba.

| Grad / nivo | Simulirano | Renderovani frejmovi |
|---|---:|---:|
| Mostar / 28 | 57,4 s | 574 |
| Neum / 33 | 32,6 s | 326 |
| Banja Luka / 38 | 87,4 s | 874 |
| Tuzla / 43 | 82,0 s | 820 |
| Sarajevo / 48 | 76,5 s | 765 |

Ukupno **3359 renderovanih frejmova**, **26.872 provere lokalnog položaja sidara**, bez assertion/parse/runtime grešaka. Vizuelno pregledani početni i srednji snimci svih pet gradova i Mostar na više faza; sačuvano je devet faza po gradu, uključujući ceo wrap. Izvori ostaju vezani za teksturu i ne putuju samostalno preko grada. CLI prijavljuje postojeće upozorenje pristupa sistemskom certificate store-u.

## Fajlovi i snimci

- Izmenjen runtime: `bosnia_art.gd`.
- Novi izolovani QA alat: `tests/bosnia_floating_qa.gd`.
- Ovaj izveštaj: `docs/bosnia-floating-assets-fix-sr.md`.
- `build/bosnia-floating-qa/`: snapshot početnog art skripta, `before.log`, `after.log` i **50 PNG snimaka**.
- `before-mostar-phase-00.png` / `after-mostar-phase-00.png`: direktno poređenje na Mostaru 28, Wave 2/2.
- `after-{mostar,neum,banja_luka,tuzla,sarajevo}-phase-00..08.png`: faze kompletnog ciklusa.

Gameplay, hitboxovi, oružja, neprijatelji, progression i player save nisu menjani. Prethodne lokalne izmene su sačuvane. Nema commit-a, push-a niti operacija nad Git stash-evima.
