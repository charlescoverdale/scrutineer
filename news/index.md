# Changelog

## scrutineer 0.1.0

- First release.
- Counts:
  [`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md)
  tidies a distribution of preferences into count stages,
  [`sc_ncp()`](https://charlescoverdale.github.io/scrutineer/reference/sc_ncp.md)
  gives the n-candidate-preferred count and
  [`sc_transfers()`](https://charlescoverdale.github.io/scrutineer/reference/sc_transfers.md)
  the preference transfers at each exclusion.
- Preference flows:
  [`sc_party_groups()`](https://charlescoverdale.github.io/scrutineer/reference/sc_party_groups.md)
  and
  [`sc_group()`](https://charlescoverdale.github.io/scrutineer/reference/sc_group.md)
  map party codes to flow groups,
  [`sc_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_flows.md)
  fits a Luce model of party-to-party flows to every exclusion,
  [`sc_as_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_as_flows.md)
  builds one from your own assumptions and
  [`sc_split()`](https://charlescoverdale.github.io/scrutineer/reference/sc_split.md)
  gives how an excluded candidate’s ballots split.
- Replays and margins:
  [`sc_count()`](https://charlescoverdale.github.io/scrutineer/reference/sc_count.md)
  replays a full preferential count from any first preference votes,
  [`sc_margins()`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md)
  finds the smallest shift in votes at any count that changes the
  winner, and
  [`sc_backtest()`](https://charlescoverdale.github.io/scrutineer/reference/sc_backtest.md)
  checks a set of flows against real results.
- Census bridge:
  [`sc_census()`](https://charlescoverdale.github.io/scrutineer/reference/sc_census.md)
  reads the 2021 Census DataPack for SA1s,
  [`sc_sa1_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_sa1_votes.md)
  reads the AEC’s votes by SA1 and polling place,
  [`sc_catchments()`](https://charlescoverdale.github.io/scrutineer/reference/sc_catchments.md)
  profiles the voters at each polling place or division and
  [`sc_clear_cache()`](https://charlescoverdale.github.io/scrutineer/reference/sc_clear_cache.md)
  deletes the downloaded files.
- Data: the AEC distributions of preferences for the 2016, 2019, 2022
  and 2025 federal elections (`aec_dop`), and the 2021 Census profile of
  every 2025 polling place (`booth_census`) and division
  (`division_census`).
