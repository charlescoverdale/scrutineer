# Changelog

## scrutineer (development version)

- [`sc_booth_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_booth_votes.md)
  downloads first preferences, or the two-candidate-preferred count, at
  every polling place for 2016, 2019, 2022 and 2025.
  [`sc_count()`](https://charlescoverdale.github.io/scrutineer/reference/sc_count.md)
  now counts each polling place separately when given them, so
  `sc_ncp(sc_count(sc_booth_votes(), flows, to = 3), 3)` gives the last
  three at every polling place. Checked against the AEC’s own
  two-candidate-preferred count by polling place for 2025: where the
  estimated final two match, the estimate is off by 1.7 percentage
  points on average.
- [`sc_notional()`](https://charlescoverdale.github.io/scrutineer/reference/sc_notional.md)
  moves an election’s votes onto other boundaries (new divisions, state
  electorates, local government areas) through votes by SA1, ready for
  [`sc_count()`](https://charlescoverdale.github.io/scrutineer/reference/sc_count.md).
  Rebuilt on the 2025 divisions, it reproduces each division’s first
  preference shares to within 0.3 points on average.
- [`sc_census()`](https://charlescoverdale.github.io/scrutineer/reference/sc_census.md)
  gains `year = 2016`, the Census whose SA1s the AEC’s 2019 and 2022
  votes-by-SA1 files use.
- [`sc_regroup()`](https://charlescoverdale.github.io/scrutineer/reference/sc_regroup.md)
  moves named candidates into a group of their own, and the new
  `community_independents` lists the independents Climate 200 funded in
  2022 and 2025 (group `TEAL`), so their preference flows are estimated
  apart from other independents’.
- [`sc_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_flows.md)
  gains `boot`, which keeps refits on resampled seats, and
  [`sc_margins()`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md)
  uses them to add an interval for each effective margin and the
  probability that the route to a different winner holds (`alt_prob`).
- Candidates the AEC lists as not affiliated (`NAFD`) now count as
  independents, and the 2016 code for The Arts Party (`TAP`) as
  progressive.
- [`sc_count()`](https://charlescoverdale.github.io/scrutineer/reference/sc_count.md)
  builds its output much faster, which matters for thousands of polling
  places.
- Downloads stop with a clear message when the AEC sends a web page in
  place of a results file. When its results site is offline the AEC
  redirects every file to its home page, and
  [`sc_booth_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_booth_votes.md)
  saved that page as the CSV and kept reading it from the cache after
  the site came back.
  [`sc_sa1_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_sa1_votes.md)
  and
  [`sc_census()`](https://charlescoverdale.github.io/scrutineer/reference/sc_census.md)
  use the same download code. A web page already in the cache is
  downloaded again.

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
