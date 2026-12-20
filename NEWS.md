# scrutineer 0.0.0.9000

* First version: count stages, n-candidate-preferred counts, transfers, a
  Luce model of preference flows, count replays, effective margins and
  backtests, with the 2016 to 2025 federal distributions of preferences
  bundled as `aec_dop`.
* Census bridge: `sc_census()` reads the 2021 Census DataPack for SA1s,
  `sc_sa1_votes()` reads the AEC's votes by SA1 and polling place, and
  `sc_catchments()` profiles the voters at each polling place or division.
  Bundled `booth_census` and `division_census` for 2025.
