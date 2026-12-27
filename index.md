# scrutineer

Preference counts and multi-cornered contests in Australian elections.

The published margin of a seat is about its last two candidates. In a
three- or four-way race the result can turn earlier, on who comes third.
scrutineer learns where each party’s preferences go from published
distributions of preferences, replays counts that never happened, and
finds the smallest shift in votes, at any of the last few counts, that
would have elected someone else.

At the 2025 federal election Labor held Richmond by a published 10.0
points. With three candidates left, a shift of 1.6 points from Labor to
the Greens would have put Labor out. The Australian Electoral Commission
(AEC) calls a seat marginal when the margin is under 6 points. Ten seats
were marginal in that sense without their published margin showing it.

![Ten 2025 seats had a published margin of 6 points or more but could
have changed hands on a smaller shift at an earlier count: Richmond’s
published margin was 10.0 points and its effective margin
1.6.](reference/figures/README-margins.png)

Ten 2025 seats had a published margin of 6 points or more but could have
changed hands on a smaller shift at an earlier count: Richmond’s
published margin was 10.0 points and its effective margin 1.6.

## Articles

Full documentation:
**[charlescoverdale.github.io/scrutineer](https://charlescoverdale.github.io/scrutineer/)**

| Article | What it covers |
|:---|:---|
| [The margin that matters](https://charlescoverdale.github.io/scrutineer/articles/margins.html) | Ten 2025 seats that did not look marginal but were, how the search works and how it did where the true answer is known |
| [The Census behind every booth](https://charlescoverdale.github.io/scrutineer/articles/census.html) | The education divide in the 2025 vote, and the two kinds of three-way contest |
| [The 2025 federal election, counted with Victoria’s preferences](https://charlescoverdale.github.io/scrutineer/articles/victoria.html) | Same first preferences, Victoria’s 2026 preference flows: Labor loses four seats, and how sure that is |

## Installation

``` r

# install.packages("pak")
pak::pak("charlescoverdale/scrutineer")
```

## Example

``` r

library(scrutineer)

st <- sc_stages(aec_dop)                 # 2016 to 2025 distributions of preferences
s25 <- st[st$year == 2025, ]
fl <- sc_flows(s25)                      # learn preference flows

sc_split(fl, from = "GRN", to = c("ALP", "LIB"))
#>       ALP       LIB 
#> 0.8280234 0.1719766

m <- sc_margins(s25, fl)
m[m$tcp_margin >= 6 & m$effective_margin < 6,
  c("division", "tcp_margin", "effective_margin", "winner_party", "pivot_remaining")]
#>      division tcp_margin effective_margin winner_party pivot_remaining
#> 20   Brisbane   8.959772        3.1053321          ALP               3
#> 24     Calare   6.779621        4.0553511          IND               3
#> 46     Durack  10.153248        5.6628913           LP               3
#> 52     Fisher   6.034337        0.9630176          LNP               3
#> 69   Griffith  10.573930        2.4173168          ALP               3
#> 95       Lyne   9.779607        5.7047650           NP               3
#> 99  Macnamara  11.795132        5.3195200          ALP               3
#> 119  O'Connor  13.283224        5.1600856           LP               3
#> 130  Richmond  10.003621        1.6240758          ALP               3
#> 150    Wright   7.977413        5.1681211          LNP               3
```

| Function | Does |
|----|----|
| [`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md) | Tidies a distribution of preferences, from an AEC file or any table of counts |
| [`sc_ncp()`](https://charlescoverdale.github.io/scrutineer/reference/sc_ncp.md) | The count when *n* candidates remain: `n = 3` is the last three |
| [`sc_transfers()`](https://charlescoverdale.github.io/scrutineer/reference/sc_transfers.md) | Where each excluded candidate’s ballots went |
| [`sc_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_flows.md), [`sc_as_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_as_flows.md) | Learns preference flows from exclusions (with resampled refits if asked), or takes your own |
| [`sc_party_groups()`](https://charlescoverdale.github.io/scrutineer/reference/sc_party_groups.md), [`sc_group()`](https://charlescoverdale.github.io/scrutineer/reference/sc_group.md) | The party groups that flows are estimated for |
| [`sc_regroup()`](https://charlescoverdale.github.io/scrutineer/reference/sc_regroup.md) | Gives named candidates a group of their own, such as teal independents |
| [`sc_split()`](https://charlescoverdale.github.io/scrutineer/reference/sc_split.md) | How a bundle splits among a given set of candidates |
| [`sc_count()`](https://charlescoverdale.github.io/scrutineer/reference/sc_count.md) | Replays a count from first preferences or any later stage |
| [`sc_margins()`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md) | Published margin against the smallest shift that changes the winner, with a range |
| [`sc_backtest()`](https://charlescoverdale.github.io/scrutineer/reference/sc_backtest.md) | Tests a flow model against real counts |
| [`sc_booth_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_booth_votes.md) | First preferences or the two-candidate-preferred count at every polling place |
| [`sc_notional()`](https://charlescoverdale.github.io/scrutineer/reference/sc_notional.md) | Moves an election’s votes onto other boundaries, through votes by SA1 |
| [`sc_census()`](https://charlescoverdale.github.io/scrutineer/reference/sc_census.md) | 2016 or 2021 Census profile of every SA1, from the ABS DataPacks |
| [`sc_sa1_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_sa1_votes.md) | The AEC’s count of votes by SA1 and polling place |
| [`sc_catchments()`](https://charlescoverdale.github.io/scrutineer/reference/sc_catchments.md) | Census profile of the voters’ neighbourhoods for each polling place or division |
| [`sc_clear_cache()`](https://charlescoverdale.github.io/scrutineer/reference/sc_clear_cache.md) | Deletes the files scrutineer downloaded |

Flows learned from 2016 to 2022 replay 2025 from first preferences with
the right winner in 145 of 150 seats.

## Census behind every booth

The AEC publishes, for every Statistical Area 1 (SA1), how many of its
voters voted at each polling place. scrutineer joins that to the 2021
Census, so every booth and every seat gets a profile of the
neighbourhoods its voters came from.

``` r

# Bundled: every 2025 polling place, its first preferences and its Census profile
fit <- lm(fp_on ~ degree + trade + age_65_plus + other_language,
          data = booth_census, weights = formal)
round(coef(fit), 2)
#>    (Intercept)         degree          trade    age_65_plus other_language 
#>          10.96          -0.16           0.11          -0.09          -0.04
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
- `booth_census`: first preferences and the 2021 Census profile for
  every 2025 polling place.
- `division_census`: the same profile for the 150 divisions.
- `community_independents`: the independents Climate 200 supported at
  the 2022 and 2025 elections.

Results are © Commonwealth of Australia (Australian Electoral
Commission) and Census data are from the Australian Bureau of
Statistics, both published under the Creative Commons Attribution 4.0
International Licence. This package is not connected with either or
endorsed by them.

The AEC sometimes takes its results site offline. The bundled data still
work, and
[`?sc_booth_votes`](https://charlescoverdale.github.io/scrutineer/reference/sc_booth_votes.md)
says how to read the Internet Archive’s copies instead.

## Related packages

- [readaec](https://github.com/charlescoverdale/readaec) downloads AEC
  results for every federal election since 2004.
  [`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md)
  reads the table its `get_dop()` returns.

## Limitations

- Flows are averages for each party group, and the groups are the
  author’s judgement: see
  [`?sc_party_groups`](https://charlescoverdale.github.io/scrutineer/reference/sc_party_groups.md).
  The model assumes the split between two candidates does not depend on
  who else is still in the count. Independents are one group unless
  split with
  [`sc_regroup()`](https://charlescoverdale.github.io/scrutineer/reference/sc_regroup.md).
- A seat whose preferences run far from the average can be closer than
  [`sc_margins()`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md)
  says. `sc_flows(x, boot = 200)` gives each margin a range that allows
  for this;
  [`?sc_margins`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md)
  says how well those ranges held up where the true answer is known.
- Counts at polling places apply the same flows to each place, and
  notional results assume an SA1’s voters vote like the rest of the
  polling place they used.
- Booth profiles describe the neighbourhoods voters came from, not the
  voters, and Census figures are from 2021.
- Bundled data and downloads cover federal elections. State counts in
  the same shape still run through
  [`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md)
  and the rest.
