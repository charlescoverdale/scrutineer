# scrutineer 0.1.0

* First release.
* Counts: `sc_stages()` tidies a distribution of preferences into count
  stages, `sc_ncp()` gives the n-candidate-preferred count and `sc_transfers()`
  the preference transfers at each exclusion.
* Preference flows: `sc_party_groups()` and `sc_group()` map party codes to
  flow groups, `sc_flows()` fits a Luce model of party-to-party flows to
  every exclusion, `sc_as_flows()` builds one from your own assumptions and
  `sc_split()` gives how an excluded candidate's ballots split.
* Replays and margins: `sc_count()` replays a full preferential count from
  any first preference votes, `sc_margins()` finds the smallest shift in
  votes at any count that changes the winner, and `sc_backtest()` checks a
  set of flows against real results.
* Census bridge: `sc_census()` reads the 2021 Census DataPack for SA1s,
  `sc_sa1_votes()` reads the AEC's votes by SA1 and polling place,
  `sc_catchments()` profiles the voters at each polling place or division
  and `sc_clear_cache()` deletes the downloaded files.
* Data: the AEC distributions of preferences for the 2016, 2019, 2022 and
  2025 federal elections (`aec_dop`), and the 2021 Census profile of every
  2025 polling place (`booth_census`) and division (`division_census`).
