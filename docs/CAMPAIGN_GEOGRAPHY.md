# Campaign geography, sources and limitations

## Inspection and correction

The previous artwork was two independently drawn polygon reliefs. Croatia and Bosnia used unrelated pixel layouts. Examples of incorrect relative positions included Tuzla east of Osijek, Sarajevo north of Split, and Mostar south of Split by an exaggerated distance. The overview did not have a geographic coastline or borders, so moving its city dots alone could not fix it.

Both regional selection maps, briefings and city-to-city flights now use one geographic base. The existing city IDs and their progression order are unchanged: Zadar=0, Rijeka=1, Split=2, Osijek=3, Zagreb=4, Mostar=5, Neum=6, Sarajevo=7, Banja Luka=8, Tuzla=9. Podgorica is a geographic destination, not an additional regional selection ID. Zagreb and Sarajevo retain their existing final-city rules and old-save compatibility.

## Coordinate source and attribution

City positions are WGS84 populated-place records from **GeoNames**, downloaded 2026-11-02 from the official [HR](https://download.geonames.org/export/dump/HR.zip), [BA](https://download.geonames.org/export/dump/BA.zip) and [ME](https://download.geonames.org/export/dump/ME.zip) country exports. GeoNames data is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); see its [data description and license](https://download.geonames.org/export/dump/readme.txt). These records represent city reference points, not airports or municipal boundaries. Sarajevo's source point is in the western urban area; it is not a claim about a particular historic city-center landmark.

| Campaign city | GeoNames ID | Latitude N | Longitude E | Logical map X | Logical map Y |
|---|---:|---:|---:|---:|---:|
| Zadar | 3186952 | 44.11578 | 15.22514 | 249.5606 | 487.7202 |
| Rijeka | 3191648 | 45.32673 | 14.44241 | 197.9478 | 376.7164 |
| Split | 3190261 | 43.50891 | 16.43915 | 329.6118 | 543.3499 |
| Osijek | 3193935 | 45.55066 | 18.69420 | 478.3086 | 356.1895 |
| Zagreb | 3186886 | 45.81444 | 15.97798 | 299.2025 | 332.0097 |
| Mostar | 3194828 | 43.34333 | 17.80806 | 419.8770 | 558.5281 |
| Neum | 3194514 | 42.92333 | 17.61556 | 407.1837 | 597.0281 |
| Sarajevo | 3191281 | 43.84864 | 18.35644 | 456.0369 | 512.2080 |
| Banja Luka | 3204541 | 44.77879 | 17.20629 | 380.1966 | 426.9443 |
| Tuzla | 3188582 | 44.53842 | 18.66709 | 476.5210 | 448.9782 |
| Podgorica | 3193044 | 42.44124 | 19.26309 | 515.8209 | 641.2197 |

The original map rendering uses vector geography from **Natural Earth**, [Admin 0 Countries 1:10m v5.1.1](https://www.naturalearthdata.com/downloads/10m-cultural-vectors/10m-admin-0-countries/), retrieved from its [versioned source repository](https://github.com/nvkelso/natural-earth-vector/blob/v5.1.1/geojson/ne_10m_admin_0_countries.geojson). This data is [public domain](https://www.naturalearthdata.com/about/terms-of-use/). No map artwork or map tiles were copied. Country outlines are clipped to the viewport's geographic extent and simplified with a 0.002-degree Douglas-Peucker tolerance (approximately 225m north/south, under one logical pixel). Natural Earth is a generalized cartographic dataset, not survey data. Its default boundaries are de facto.

The importer also checks city references against the expected country polygons. All inland references fall inside their country outlines. Three coastal references fall just outside the generalized land edge: Zadar by 0.839km, Split by 0.211km and Neum by 0.013km (all below one logical map pixel). Their verified GeoNames coordinates are preserved rather than shifted to force them onto generalized land. This is a known cartographic/source limitation.

## Projection

Spherical **equidistant cylindrical**, standard parallel **44°N**; formulas follow [PROJ's spherical EQC definition](https://proj.org/en/stable/operations/projections/eqc.html). Coordinates are stored explicitly as `(longitude, latitude)`, in degrees. The geographic frame is 12.6–21.2°E and 41.2–47.2°N. Its isotropic fit uses a 636×550 logical map area beginning at Y=205, centered horizontally in the existing 720×960 game viewport:

```text
s = 550 / 6
left = 360 - (21.2 - 12.6) * cos(44°) * s / 2
x = left + (longitude - 12.6) * cos(44°) * s
y = 205 + (47.2 - latitude) * s
```

This is a uniform fit of `X = R * longitude_radians * cos(44°)` and `Y = R * latitude_radians`, with translated origin and reversed screen Y. North is always up and east right. The same forward projection generates country geometry, city markers, input hit targets and city flight endpoints. Runtime and generated city points agree within 0.001 logical pixels (Vector2 float32 precision). Camera zoom applies a single isotropic transform to the map, routes, markers and ship. Window resizing uses the existing project stretch configuration, which is not edited.

This projection is appropriate for a regional thematic game map, not precision navigation. All 55 city-pair distances are tested against independent spherical great-circle distances with a maximum 4% allowance. Straight flights are straight projected routes, not roads or exact geodesics. Country meshes are triangulated and cached once, avoiding per-frame geographic parsing or triangulation. The generated map contains 4074 geographic vertices across 12 countries, including neighboring context.

## HQ: official fictional Velebit location

The official fictional **VELEBIT RESISTANCE BASE** uses WGS84 **44.55 N, 15.15 E**, in the broader Baske Ostarije area of Velebit, Lika, Croatia. This location was explicitly established by story direction on 2026-11-04; it is not an inferred real facility. No real building or cave is represented as the base. The mountains and approximate geographic reference are real; the hangar, laboratory and command center are original fictional code art.

`campaign_geography.gd` stores `HQ_LON_LAT = Vector2(15.15,44.55)` in longitude/latitude order. `hq_position()` applies the existing EQC projection, giving approximately **(244.6059,447.9167)** before camera/stretch transforms. City markers, HQ marker, flight endpoints and glowing trails share this projection. Croatia and Bosnia first deployments depart HQ; later city flights retain their last-city origin. Return flights from Zagreb, Sarajevo and Podgorica end at the same HQ. Montenegro and North Macedonia departures retain 3+6+3 seconds; the post-Level-51 return retains six seconds. No save field or city ID changes.

The [current QA map](velebit-hq-map.png) and [implementation/QA report](VELEBIT_HQ.md) replace the former undefined-HQ limitation. Earlier schematic artwork is retained only as dormant defensive fallback code and is not selected by official geography. Source city coordinates, country boundaries and projection are unchanged.

## Reproduction

Download the four source files under `build/geography-qa/`, named `HR.zip`, `BA.zip`, `ME.zip`, `countries.geojson`, then run:

```text
python -B tools/prepare_campaign_geography.py build/geography-qa
```

The offline standard-library-only importer regenerates `campaign_geography_data.gd` and writes an audit with record IDs, coordinate values, projected points and input SHA256 hashes. It does not touch project settings, saves, progression, Git or network. Runtime needs no network or third-party Python packages.

The earlier [city QA map](campaign-geography-qa.png) records the pre-HQ-definition state. The [current HQ QA map](velebit-hq-map.png) shows the official Velebit anchor.

Input SHA256 hashes for this revision:

```text
HR.zip: acadbd96c1e13f0b7a5b72a28607129bd99899561bbe419e1fe0fedeb5cd68ef
BA.zip: c7afaf1742dc04bed7316c5479864f9d1f4a63dbe092bcd080842a5c76961c07
ME.zip: d1a36d9506a52b6adf3be9beed8d9094458e96c81a7401e920478e9d695f246f
countries.geojson: 239eec57ac17f100a11e2536cffc56752c318b50ae765b0918ff7aab4ce8f255
```


## North Macedonia extension

The 52–71 expansion adds a separate `macedonia_map_data.gd` layer from the same Natural Earth v5.1.1 public-domain admin-0 GeoJSON, expanded to 12.6–24.5°E / 39.5–47.2°N. `tools/prepare_macedonia_geography.py` regenerates it offline. Original city IDs, original `campaign_geography_data.gd` and the EQC 44°N projection are unchanged.

Requested rounded WGS84 city centres, verified against the primary [GeoNames MK populated-place search](https://www.geonames.org/advanced-search.html?country=MK&featureClass=P&q=&startRow=0): Ohrid (41.1170 N, 20.8018 E), Bitola (41.0323 N, 21.3355 E), Prilep (41.3456 N, 21.5537 E), Skopje (41.9965 N, 21.4314 E). GeoNames attribution remains CC BY 4.0; Natural Earth remains public domain. No commercial map artwork is used.

HQ routes now use the official fictional Velebit reference described above. North Macedonia first departures no longer require substitute test coordinates; later routes still start at the last liberated city.
