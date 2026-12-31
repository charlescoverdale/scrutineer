# scrutineer

**This package is experimental.** Its margins are estimates made with a
new method, not official figures.

Find the seats that were closer than they looked in Australian federal
elections, by replaying the count of preferences.

## What the package does

In elections for the Australian House of Representatives, voters number
the candidates in order. The candidate with the fewest votes is excluded
and those ballots pass to the next choice. This repeats until two
candidates are left. The published margin of a seat is how far the
winner finished above 50 per cent.

In a seat with three or four strong candidates, the result can depend on
who comes third. In 2025 Labor won Richmond by a published 10.0 points.
With three candidates left, a shift of 1.6 points from Labor to the
Greens would have put Labor out, and another party would have won.

`scrutineer` estimates where each party’s preferences go, from the
counts that the Australian Electoral Commission publishes. It then
replays the count with small changes, and finds the smallest shift that
would have elected somebody else. The chart shows the ten seats in 2025
that had a published margin of 6 points or more but were closer than
that on this estimate.

![Ten 2025 seats had a published margin of 6 points or more but could
have changed hands on a smaller shift at an earlier count: Richmond’s
published margin was 10.0 points and its effective margin
1.6.](reference/figures/README-margins.png)

Ten 2025 seats had a published margin of 6 points or more but could have
changed hands on a smaller shift at an earlier count: Richmond’s
published margin was 10.0 points and its effective margin 1.6.

## How is this different from what already exists?

[readaec](https://github.com/charlescoverdale/readaec) downloads
election results, and [eechidna](https://github.com/jforbes14/eechidna)
bundles results and Census data for the elections from 2001 to 2022.
Neither replays a count. General packages for preferential voting, such
as [prefio](https://CRAN.R-project.org/package=prefio), work from the
ballot papers themselves, and the AEC does not publish those for the
House of Representatives.

We built `scrutineer` to work from what is published: how many votes
passed from each excluded candidate to those still in. It also joins
every polling place to the Census, through the AEC’s count of where each
neighbourhood voted.

## Installation

``` r

# scrutineer is not on CRAN yet: install it from GitHub
# install.packages("devtools")
devtools::install_github("charlescoverdale/scrutineer")
```

## Examples

### 1. Which seats were closer than they looked?

``` r

library(scrutineer)

# The counts of every seat since 2016 come with the package
counts <- sc_stages(aec_dop)
c2025  <- counts[counts$year == 2025, ]

# Learn where preferences go, then search each seat
flows   <- sc_flows(c2025)
margins <- sc_margins(c2025, flows)
margins[margins$tcp_margin >= 6 & margins$effective_margin < 6,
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

`tcp_margin` is the published margin, and `effective_margin` the
smallest shift found at any of the last few counts. `pivot_remaining`
says how many candidates were left at that point.

### 2. Where do Greens preferences go?

``` r

sc_split(flows, from = "GRN", to = c("ALP", "LIB"))
#>       ALP       LIB 
#> 0.8280234 0.1719766
```

### 3. Can the model be trusted?

Learn the flows from the elections of 2016 to 2022 only, then use them
to replay 2025 from first preferences:

``` r

before <- sc_flows(counts[counts$year < 2025, ])
test   <- sc_backtest(c2025, before)
table(right_winner = test$winner_correct)
#> right_winner
#> FALSE  TRUE 
#>     5   145
```

It picks the right winner in 145 of 150 seats. The candidate who led on
first preferences won 135.

### 4. Who votes for whom?

`booth_census` has the first preferences at every polling place in 2025,
next to a Census profile of the neighbourhoods its voters came from:

``` r

fit <- lm(fp_on ~ degree + trade + age_65_plus + other_language,
          data = booth_census, weights = formal)
round(coef(fit), 2)
#>    (Intercept)         degree          trade    age_65_plus other_language 
#>          10.96          -0.16           0.11          -0.09          -0.04
```

![2025 booths ranked by their voters’ share of graduates and split into
ten groups with equal numbers of votes: One Nation’s first-preference
vote falls from 12% in the group with the fewest graduates to 2% in the
group with the most, while the Greens rise from 7% to
19%.](reference/figures/README-census.png)

2025 booths ranked by their voters’ share of graduates and split into
ten groups with equal numbers of votes: One Nation’s first-preference
vote falls from 12% in the group with the fewest graduates to 2% in the
group with the most, while the Greens rise from 7% to 19%.

The booths whose voters came from areas with the most graduates gave One
Nation the smallest share, and the Greens the largest.

## Functions

### Read a count

| Function | What it gives |
|----|----|
| [`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md) | A tidy table of a count, from an AEC file or any table of votes |
| [`sc_ncp()`](https://charlescoverdale.github.io/scrutineer/reference/sc_ncp.md) | The votes when a given number of candidates remain, such as the last three |
| [`sc_transfers()`](https://charlescoverdale.github.io/scrutineer/reference/sc_transfers.md) | Where each excluded candidate’s ballots went |

### Learn where preferences go

| Function | What it gives |
|----|----|
| [`sc_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_flows.md) | Preference flows between parties, learned from real counts |
| [`sc_as_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_as_flows.md) | Flows you choose yourself |
| [`sc_split()`](https://charlescoverdale.github.io/scrutineer/reference/sc_split.md) | How one party’s ballots divide among the candidates left |
| [`sc_party_groups()`](https://charlescoverdale.github.io/scrutineer/reference/sc_party_groups.md), [`sc_group()`](https://charlescoverdale.github.io/scrutineer/reference/sc_group.md), [`sc_regroup()`](https://charlescoverdale.github.io/scrutineer/reference/sc_regroup.md) | The groups that parties are put in, and how to change them |

### Replay counts and find margins

| Function | What it gives |
|----|----|
| [`sc_margins()`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md) | The published margin, and the smallest shift that changes the winner |
| [`sc_count()`](https://charlescoverdale.github.io/scrutineer/reference/sc_count.md) | A count replayed from first preferences or any later point |
| [`sc_backtest()`](https://charlescoverdale.github.io/scrutineer/reference/sc_backtest.md) | How often replayed counts match the real ones |

### Polling places and the Census

| Function | What it gives |
|----|----|
| [`sc_booth_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_booth_votes.md) | Votes at every polling place |
| [`sc_sa1_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_sa1_votes.md) | How many people from each small area (SA1) voted at each polling place |
| [`sc_census()`](https://charlescoverdale.github.io/scrutineer/reference/sc_census.md) | A Census profile of every SA1, for 2016 or 2021 |
| [`sc_catchments()`](https://charlescoverdale.github.io/scrutineer/reference/sc_catchments.md) | The same profile for the voters of a polling place or seat |
| [`sc_clear_cache()`](https://charlescoverdale.github.io/scrutineer/reference/sc_clear_cache.md) | Deletes downloaded files, so that the next call downloads again |

### Good to know

- **Federal elections only.** The counts for 2016, 2019, 2022 and 2025
  come with the package as `aec_dop`. A state count in the same shape
  works too, once its parties have the AEC’s codes, such as `"ALP"` and
  `"LP"`. A code it does not know gives a warning, but one that means
  another party there does not: see
  [`?sc_party_groups`](https://charlescoverdale.github.io/scrutineer/reference/sc_party_groups.md).
- **Margins are estimates.** Preferences are averages for each group of
  parties. A seat where they ran far from the average can be closer than
  [`sc_margins()`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md)
  says, or safer. `sc_flows(boot = 200)` adds a range: for three of the
  ten seats above (Durack, Lyne and O’Connor) it goes past 6 points.
- **The party groups are the author’s judgement.** All independents are
  one group, unless you split them with
  [`sc_regroup()`](https://charlescoverdale.github.io/scrutineer/reference/sc_regroup.md).
- **Census profiles describe neighbourhoods, not voters.** They say
  where a polling place’s voters live, not who they are.
- **The AEC’s results site is sometimes offline.** The bundled data
  still work, and
  [`?sc_booth_votes`](https://charlescoverdale.github.io/scrutineer/reference/sc_booth_votes.md)
  explains how to use saved copies of the site.
- **More reading:** [the margin that
  matters](https://charlescoverdale.github.io/scrutineer/articles/margins.html),
  [the Census behind every
  booth](https://charlescoverdale.github.io/scrutineer/articles/census.html),
  and [the 2025 election counted with Victoria’s
  preferences](https://charlescoverdale.github.io/scrutineer/articles/victoria.html).

## Academic references

- Blom, M., Teague, V., Stuckey, P. J. and Tidhar, R. (2016). Efficient
  computation of exact IRV margins. *ECAI 2016*, Frontiers in Artificial
  Intelligence and Applications, 480-488.
  [doi:10.3233/978-1-61499-672-9-480](https://doi.org/10.3233/978-1-61499-672-9-480).
  The search behind
  [`sc_margins()`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md).
- Hunter, D. R. (2004). MM algorithms for generalized Bradley-Terry
  models. *Annals of Statistics*, 32(1), 384-406.
  [doi:10.1214/aos/1079120141](https://doi.org/10.1214/aos/1079120141).
  How
  [`sc_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_flows.md)
  fits its model.

## Related packages

| Package | What it does |
|----|----|
| [readaec](https://github.com/charlescoverdale/readaec) | Downloads federal election results since 2004 |
| [eechidna](https://github.com/jforbes14/eechidna) | Election results and Census data, 2001 to 2022 (on GitHub, no longer on CRAN) |
| [ozmaps](https://CRAN.R-project.org/package=ozmaps) | Maps of Australia, including federal electorates |

## Licence

The package is under the MIT licence. Election results are ©
Commonwealth of Australia (Australian Electoral Commission), and Census
data are from the Australian Bureau of Statistics, both under the
[Creative Commons Attribution 4.0
licence](https://creativecommons.org/licenses/by/4.0/). The package is
not connected with either.

Please report problems at [GitHub
Issues](https://github.com/charlescoverdale/scrutineer/issues).

## Keywords

Australian elections, preferential voting, instant-runoff voting,
preference flows, marginal seats, two-candidate preferred, distribution
of preferences, Census, electorates, polling places
