# scrutineer

Preference counts and multi-cornered contests in Australian elections.

The two-candidate-preferred margin assumes a seat was a contest between
the last two candidates. In a three- or four-way race the result is
often decided earlier, when the candidate who finishes third is
excluded. scrutineer learns where each party’s preferences go from
published distributions of preferences, replays counts that never
happened, and measures how close each seat came to a different winner at
every count.

At the 2025 federal election Labor held Richmond by a published 10.0
points. A shift of 1.6 points from Labor to the Greens at the last three
would, on 2025 flows, have elected the Greens.

![Nine 2025 seats were closer than their published margin: Richmond’s
published margin was 10.0 points, but a shift of 1.6 points at the last
three would have changed the
winner.](reference/figures/README-margins.png)

Nine 2025 seats were closer than their published margin: Richmond’s
published margin was 10.0 points, but a shift of 1.6 points at the last
three would have changed the winner.

## Articles

Full documentation:
**[charlescoverdale.github.io/scrutineer](https://charlescoverdale.github.io/scrutineer/)**

| Article | What it covers |
|:---|:---|
| [The margin that matters](https://charlescoverdale.github.io/scrutineer/articles/margins.html) | Nine 2025 seats were closer than their published margin, and how well flows from past elections replay the next one |
| [The Census behind every booth](https://charlescoverdale.github.io/scrutineer/articles/census.html) | The education divide in the 2025 vote, and why three-way contests sit at both ends of it |
| [The 2025 federal election, counted with Victoria’s preferences](https://charlescoverdale.github.io/scrutineer/articles/victoria.html) | Same first preferences, Victoria’s 2026 preference flows: Labor loses four seats, the Coalition gains |

## Installation

``` r

# install.packages("remotes")
remotes::install_github("charlescoverdale/scrutineer")
```

## Example

``` r

library(scrutineer)

st <- sc_stages(aec_dop)                 # 2016 to 2025 distributions of preferences
fl <- sc_flows(st[st$year == 2025, ])    # learn preference flows

sc_split(fl, from = "GRN", to = c("ALP", "LIB"))
#>   ALP   LIB
#> 0.828 0.172

m <- sc_margins(st[st$year == 2025, ], fl)
m[m$effective_margin < m$tcp_margin,
  c("division", "tcp_margin", "effective_margin", "alt_winner_party")]
```

| Function | Does |
|----|----|
| [`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md) | Tidies a distribution of preferences (from [`readaec::get_dop()`](https://charlescoverdale.github.io/readaec/reference/get_dop.html) or any source) |
| [`sc_ncp()`](https://charlescoverdale.github.io/scrutineer/reference/sc_ncp.md) | The count when *n* candidates remain: `n = 3` is the last three |
| [`sc_transfers()`](https://charlescoverdale.github.io/scrutineer/reference/sc_transfers.md) | Where each excluded candidate’s ballots went |
| [`sc_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_flows.md), [`sc_as_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_as_flows.md) | Learns preference flows from exclusions (with resampled refits if asked), or takes your own |
| [`sc_regroup()`](https://charlescoverdale.github.io/scrutineer/reference/sc_regroup.md) | Gives named candidates a group of their own, such as teal independents |
| [`sc_split()`](https://charlescoverdale.github.io/scrutineer/reference/sc_split.md) | How a bundle splits among a given set of candidates |
| [`sc_count()`](https://charlescoverdale.github.io/scrutineer/reference/sc_count.md) | Replays a count from first preferences or any later stage |
| [`sc_margins()`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md) | Published margin against the smallest shift that changes the winner, with how sure it is |
| [`sc_backtest()`](https://charlescoverdale.github.io/scrutineer/reference/sc_backtest.md) | Tests a flow model against real counts |
| [`sc_booth_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_booth_votes.md) | First preferences or the two-candidate-preferred count at every polling place |
| [`sc_notional()`](https://charlescoverdale.github.io/scrutineer/reference/sc_notional.md) | Moves an election’s votes onto other boundaries, through votes by SA1 |
| [`sc_census()`](https://charlescoverdale.github.io/scrutineer/reference/sc_census.md) | 2016 or 2021 Census profile of every SA1, from the ABS DataPacks |
| [`sc_sa1_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_sa1_votes.md) | The AEC’s count of votes by SA1 and polling place |
| [`sc_catchments()`](https://charlescoverdale.github.io/scrutineer/reference/sc_catchments.md) | Census profile of the voters at each polling place or division |
| [`sc_clear_cache()`](https://charlescoverdale.github.io/scrutineer/reference/sc_clear_cache.md) | Deletes the files scrutineer downloaded |

Flows learned from 2016 to 2022 replay 2025 from first preferences with
the right winner in 145 of 150 seats.

## Census behind every booth

The AEC publishes, for every Statistical Area 1, how many of its voters
voted at each polling place. scrutineer joins that to the 2021 Census,
so every booth and every seat gets a profile of the people who actually
voted there.

``` r

# Bundled: every 2025 polling place, its first preferences and its Census profile
lm(fp_on ~ degree + trade + age_65_plus + other_language,
   data = booth_census, weights = formal)
```

![One Nation’s first-preference vote falls from 12% in the tenth of 2025
booths with the fewest graduates to 2% in the tenth with the most, while
the Greens rise from 7% to 19%.](reference/figures/README-census.png)

One Nation’s first-preference vote falls from 12% in the tenth of 2025
booths with the fewest graduates to 2% in the tenth with the most, while
the Greens rise from 7% to 19%.

## Data

- `aec_dop`: the AEC’s House of Representatives distributions of
  preferences for 2016, 2019, 2022 and 2025.
- `booth_census`: first preferences and the 2021 Census profile of the
  voters at each of 8,912 polling places and pre-poll centres in 2025.
- `division_census`: the Census profile of each 2025 division, on the
  2025 boundaries.
- `community_independents`: the independents Climate 200 funded in 2022
  and 2025, for
  [`sc_regroup()`](https://charlescoverdale.github.io/scrutineer/reference/sc_regroup.md).

All CC BY 4.0 (AEC, ABS), so everything runs offline.

## Related packages

- [readaec](https://github.com/charlescoverdale/readaec) downloads AEC
  results for every federal election since 2007, including the
  booth-level results and distributions of preferences scrutineer reads.

## Limitations

- Flows are averages for each party group. The model assumes the split
  between two candidates does not depend on who else is still in the
  count, so it misses local candidates and how-to-vote cards.
  Independents are one group unless split with
  [`sc_regroup()`](https://charlescoverdale.github.io/scrutineer/reference/sc_regroup.md).
- Counts at polling places and notional results apply seat-wide flows to
  each place, and notional results assume an SA1’s voters vote like the
  rest of the polling place they used.
- Booth profiles describe who voted at a booth, not how any one person
  voted. Census figures are from 2021, joined to 2025 votes. The ABS
  perturbs small counts, so SA1 shares with fewer than 20 people behind
  them are left blank.
- Bundled data and downloaders cover federal elections. State counts in
  the same shape still run through
  [`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md)
  and the rest.
