# scrutineer

Preference counts and multi-cornered contests in Australian elections.

The two-candidate-preferred margin assumes a seat was a contest between the
last two candidates. In a three- or four-way race the result is often decided
earlier, when the candidate who finishes third is excluded. scrutineer
learns where each party's preferences go from published distributions of
preferences, replays counts that never happened, and measures how close
each seat came to a different winner at every count.

At the 2025 federal election Labor held Richmond by a published 10.0 points.
A shift of 1.6 points from Labor to the Greens at the last three would, on
2025 flows, have elected the Greens.

## Installation

```r
# install.packages("remotes")
remotes::install_github("charlescoverdale/scrutineer")
```

## Example

```r
library(scrutineer)

st <- sc_stages(aec_dop)                 # 2016 to 2025 distributions of preferences
fl <- sc_flows(st[st$year == 2025, ])    # learn preference flows

sc_split(fl, from = "GRN", to = c("ALP", "LIB"))

m <- sc_margins(st[st$year == 2025, ], fl)
m[m$effective_margin < m$tcp_margin,
  c("division", "tcp_margin", "effective_margin", "alt_winner_party")]
```

| Function | Does |
|---|---|
| `sc_stages()` | Tidies a distribution of preferences (from `readaec::get_dop()` or any source) |
| `sc_ncp()` | The count when *n* candidates remain: `n = 3` is the last three |
| `sc_transfers()` | Where each excluded candidate's ballots went |
| `sc_flows()`, `sc_as_flows()` | Learns preference flows from exclusions, or takes your own |
| `sc_split()` | How a bundle splits among a given set of candidates |
| `sc_count()` | Replays a count from first preferences or any later stage |
| `sc_margins()` | Published margin against the smallest shift that changes the winner |
| `sc_backtest()` | Tests a flow model against real counts |
| `sc_census()` | 2021 Census profile of every SA1, from the ABS DataPacks |
| `sc_sa1_votes()` | The AEC's count of votes by SA1 and polling place |
| `sc_catchments()` | Census profile of the voters at each polling place or division |
| `sc_clear_cache()` | Delete the Census and SA1 files scrutineer downloaded |

Flows learned from 2016 to 2022 replay 2025 from first preferences with the
right winner in 145 of 150 seats.

## Census behind every booth

The AEC publishes, for every Statistical Area 1, how many of its voters
voted at each polling place. scrutineer joins that to the 2021 Census, so
every booth and every seat gets a profile of the people who actually voted
there.

```r
# Bundled: every 2025 polling place, its first preferences and its Census profile
lm(fp_on ~ degree + trade + age_65_plus + other_language,
   data = booth_census, weights = formal)
```

In the tenth of 2025 booths with the fewest graduates One Nation won 12% of
first preferences; in the tenth with the most, 2%.

## Data

* `aec_dop`: the AEC's House of Representatives distributions of preferences
  for 2016, 2019, 2022 and 2025.
* `booth_census`: first preferences and the 2021 Census profile of the
  voters at each of 8,912 polling places and pre-poll centres in 2025.
* `division_census`: the Census profile of each 2025 division, on the 2025
  boundaries.

All CC BY 4.0 (AEC, ABS), so everything runs offline. For other years and
booth-level results, use [readaec](https://github.com/charlescoverdale/readaec).

## Articles

* *The margin that matters*: nine 2025 seats were closer than their
  published margin.
* *The Census behind every booth*: the education divide, and why three-way
  contests sit at both ends of it.
* *The 2025 federal election, counted with Victoria's preferences*: same
  votes, Victoria's 2026 preference flows, ten seats change hands.
