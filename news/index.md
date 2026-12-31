# Changelog

## scrutineer (development version)

### Results that change

- [`sc_ncp()`](https://charlescoverdale.github.io/scrutineer/reference/sc_ncp.md)
  keeps a candidate who is still in the count with no votes, which
  happens at a few very small polling places. The last three there had
  one or two rows.
- [`sc_regroup()`](https://charlescoverdale.github.io/scrutineer/reference/sc_regroup.md)
  and
  [`sc_booth_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_booth_votes.md)
  read a factor by its label.
- [`sc_margins()`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md)
  finds the smallest shift. The first version only tried swapping the
  two lowest candidates at each count. In 2025 it reported 9 seats as
  closer than their published margin; a full search finds 33. In 24
  seats the answer is now more than half a point smaller (Griffith: 2.4
  points, not 10.6; Fisher: 1.0, not 6.0). It also reported shifts that
  lead back to the real final two and so cannot beat the published
  margin (Bendigo, Bowman and La Trobe). The new search tries every
  order of exclusion from the last five on, with the cheapest shift for
  each found by a linear programme. It gives the same answer as a
  separate solver in all 602 seats from 2016 to 2025, and on the 2015
  New South Wales election, whose ballots were published, it finds four
  of the five seats that were truly closer.
- [`sc_margins()`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md)
  returns different columns: `year`, `runner_up`, `runner_up_party`,
  `tcp_votes`, `effective_votes` and `alt_runner_up` are new, `routes`
  and `unreplayed` are gone, and `effective_margin` is the point at
  which the result ties, not half a vote past it.
- The intervals from `boot` are much wider. They covered the noise in
  the average flows but not how far a seat’s preferences differ from the
  average, so a range meant to hold the truth 90 per cent of the time
  held it about 20 per cent of the time.
  [`sc_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_flows.md)
  now measures that difference (`spread`), and
  [`?sc_margins`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md)
  says how often the new ranges are right.
- `alt_prob` is now the share of refits in which the smallest shift
  elects `alt_winner`.
- Groups the flows do not know are an error in
  [`sc_split()`](https://charlescoverdale.github.io/scrutineer/reference/sc_split.md),
  [`sc_count()`](https://charlescoverdale.github.io/scrutineer/reference/sc_count.md),
  [`sc_margins()`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md)
  and
  [`sc_backtest()`](https://charlescoverdale.github.io/scrutineer/reference/sc_backtest.md).
  They used to be given average preferences without a word.
- [`sc_count()`](https://charlescoverdale.github.io/scrutineer/reference/sc_count.md)
  takes `exhaust` from the counts the flows were fitted on, unless
  given. That is 0 for federal elections, as before.
- Ties for last place follow section 274(9) of the Commonwealth
  Electoral Act 1918: the candidate who was behind at the last count
  that separated them goes out.
- [`sc_regroup()`](https://charlescoverdale.github.io/scrutineer/reference/sc_regroup.md)
  warns when a name in `candidates` is not in the data. It used to leave
  the counts as they were and say nothing, so “Mandy Nolan”, which the
  AEC writes “Mandy NOLAN”, stayed with the other independents. On
  two-candidate votes the warning also lists those who missed the final
  two.
- A party that is not in the table of codes gives a warning that names
  it. “Labor” and “Liberal” used to join the small parties in the group
  `OTH` without a word, which can change who wins. State commissions
  have codes of their own: see
  [`?sc_party_groups`](https://charlescoverdale.github.io/scrutineer/reference/sc_party_groups.md).
- [`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md)
  warns when a count skips a stage or gains ballots part way.
- `aec_dop` had two candidates called “NA ABHIMANYU KUMAR” and “NA
  MERVIN JOSHUA”. They have a single name, and the missing one had been
  read as `NA`.
- `booth_census` counted unaffiliated candidates (`NAFD`) in Newcastle,
  Moore, Oxley and Calwell as others. They are now independents, as in
  [`sc_party_groups()`](https://charlescoverdale.github.io/scrutineer/reference/sc_party_groups.md).

### New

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
- [`sc_census()`](https://charlescoverdale.github.io/scrutineer/reference/sc_census.md)
  gains `year = 2016`, the Census whose SA1s the AEC’s 2019 and 2022
  votes-by-SA1 files use.
- [`sc_regroup()`](https://charlescoverdale.github.io/scrutineer/reference/sc_regroup.md)
  moves named candidates into a group of their own, and the new
  `community_independents` lists the independents Climate 200 supported
  in 2022 and 2025 (group `TEAL`), so their preference flows are
  estimated apart from other independents’.
- [`sc_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_flows.md)
  gains `boot`, which keeps refits on resampled seats, and
  [`sc_margins()`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md)
  uses them to give each effective margin a range. It also returns the
  share of each group’s ballots that exhausted, and warns if the fit has
  not settled.
- [`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md)
  reads the AEC’s distribution of preferences file as downloaded, and
  works out the transfers when a table of counts does not give them.
- `options(scrutineer.aec_url = )` changes where AEC results are read
  from, so that the Internet Archive’s copies can be used when the AEC’s
  site is offline.
- Candidates the AEC lists as not affiliated (`NAFD`) now count as
  independents, and the 2016 code for The Arts Party (`TAP`) as
  progressive.
- [`sc_count()`](https://charlescoverdale.github.io/scrutineer/reference/sc_count.md)
  builds its output much faster, which matters for thousands of polling
  places.
- Tables that cannot be right are refused with a reason: two candidates
  with one name in a count, negative or missing votes, a missing count,
  a pair given twice or a missing weight in
  [`sc_as_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_as_flows.md),
  and numbers that should be whole.
- The README and articles are built from the package. The margins
  article said nine seats were closer than their published margin; it
  now says ten seats that did not look marginal were. The Census and
  Victoria articles had statements the data do not support, and the
  Victoria article overstated how sure it was which seats change hands.
  It also gave Labor’s 93 seats without saying that this is a recount
  with average preferences: Labor won 94. What the Census article and
  the README called a tenth of booths is a group with a tenth of the
  votes.
- [`?sc_margins`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md)
  called the effective margin an upper bound. It is one only for the
  flows given: average flows can also make it too small, as in four of
  the 93 New South Wales seats.

### Bug fixes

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
