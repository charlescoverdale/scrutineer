# The margin that matters

Labor held Richmond, on the far north coast of New South Wales, by 10.0
points at the 2025 federal election. That is the margin the Australian
Electoral Commission publishes: the winner’s two-candidate-preferred
vote minus 50. It treats the seat as a contest between Labor and the
Nationals, the two candidates left at the final count.

The real contest came one count earlier, when Labor, the Nationals and
the Greens were all still in. A shift of 1.6 points from Labor to the
Greens at that stage would have knocked Labor out, and on the preference
flows seen across the 2025 election, Labor’s preferences would then have
elected the Greens.

scrutineer measures that gap for every seat. It reads the AEC’s full
distribution of preferences, learns where each party’s preferences go,
and replays the count to find the smallest shift in votes, at any count,
that would have changed the winner. In 2025 that shift was smaller than
the published margin in 9 seats.

![Dot plot of the 9 seats at the 2025 federal election whose effective
margin was smaller than their published margin. Each seat shows the
published two-candidate margin and the smallest shift in votes at any
count that would have changed the winner. Richmond falls from 10.0 to
1.6 points, Ryan from 3.3 to 0.4 and Brisbane from 9.0 to
3.1.](figures/margins-hero-1.png)

## More seats are three-way contests

The two-candidate-preferred count assumes the last two candidates were
always going to be the last two. That held when Labor and the Coalition
shared most of the vote. It holds less each election.

[`sc_ncp()`](https://charlescoverdale.github.io/scrutineer/reference/sc_ncp.md)
returns any stage of the count: `n = 3` is the last three, the count
before the final one.

``` r

last3 <- sc_ncp(st, n = 3)
third <- last3[last3$rank == 3, ]
three_way <- aggregate(share ~ year, third, function(s) sum(s >= 25))
three_way
#>   year share
#> 1 2016     7
#> 2 2019     5
#> 3 2022    10
#> 4 2025    21
```

![Column chart of the number of seats in which the third-placed
candidate at the last three held at least a quarter of the vote: 7 in
2016, 5 in 2019, 10 in 2022, 21 in 2025.](figures/margins-trend-1.png)

In 7 seats in 2016, the candidate who finished third at the last three
still held a quarter of the vote. In 2025 there were 21. In those seats
the order of the last three matters as much as the final count, and the
AEC publishes no margin for it.

## A seat decided at the second-last count

Ryan, in Brisbane’s western suburbs, shows how close the earlier stage
can be.
[`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md)
turns the distribution of preferences into one row per candidate per
count.

``` r

ryan_st <- st[st$year == 2025 & st$division == "Ryan", ]
sc_ncp(ryan_st, 3)[, c("candidate", "party", "share")]
#>                candidate party    share
#> 1         Maggie FORREST   LNP 39.49663
#> 2 Elizabeth WATSON-BROWN   GRN 30.64410
#> 3           Rebecca HACK   ALP 29.85927
```

![Line chart of each candidate's share of the vote at every count in
Ryan in 2025. The Liberal National, Greens and Labor candidates rise as
five minor candidates are excluded. At the second-last count the Greens
lead Labor by less than a point. Labor is excluded and the Greens win
the final count.](figures/margins-ryan-chart-1.png)

The Greens won the final count against the Liberal National Party with
53.3%, a published margin of 3.3 points. But at the last three they were
0.78 points ahead of Labor. Had Labor finished third-last instead, Labor
would have faced the LNP with the Greens’ preferences. Moving 0.39
points of the vote from the Greens to Labor at that count would have
done it.

## Where preferences go

Replaying a count that never happened needs a view of where each party’s
preferences go.
[`sc_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_flows.md)
learns one from every exclusion in the distribution of preferences: 826
of them in 2025. When a candidate is excluded, their ballots split among
the candidates still in the count in proportion to each one’s weight for
that party.

``` r

fl <- sc_flows(st[st$year == 2025, ])
sc_split(fl, from = "GRN", to = c("ALP", "LIB"))
#>       ALP       LIB 
#> 0.8280234 0.1719766
sc_split(fl, from = "ON", to = c("LIB", "ALP"))
#>       LIB       ALP 
#> 0.7458396 0.2541604
sc_split(fl, from = "ALP", to = c("IND", "LIB"))
#>       IND       LIB 
#> 0.7697846 0.2302154
```

Fitting the same model election by election shows how flows have moved.

``` r

pairs <- data.frame(
  from  = c("ON",  "LIB", "GRN", "ALP"),
  to    = c("LIB", "ALP", "ALP", "GRN"),
  other = c("ALP", "GRN", "LIB", "LIB")
)
flow_trend <- do.call(rbind, lapply(years, function(y) {
  f <- sc_flows(st[st$year == y, ])
  data.frame(year = y, pairs,
             share = 100 * mapply(function(a, b, o) sc_split(f, a, c(b, o))[[1]],
                                  pairs$from, pairs$to, pairs$other))
}))
```

![Line chart of four preference flows at the 2016, 2019, 2022 and 2025
federal elections. One Nation preferences to the Coalition over Labor
rise from 50% to 75%. Liberal preferences to Labor over the Greens rise
from 64% to 72%. Greens preferences to Labor over the Liberals stay near
80%. Labor preferences to the Greens over the Liberals fall from 81% to
74%.](figures/margins-flow-trend-1.png)

One Nation’s preferences went to the Coalition over Labor at close to
even odds in 2016 and three to one in 2025. The other big move runs the
other way: Labor’s preferences to the Greens over the Liberals fell from
81% to 74%.

## Can the flows be trusted?

A model of flows is only useful if it can replay counts it has not seen.
[`sc_backtest()`](https://charlescoverdale.github.io/scrutineer/reference/sc_backtest.md)
replays every 2025 seat from first preferences, using flows learned only
from 2016 to 2022, and compares the result with the real count.

``` r

fl_past <- sc_flows(st[st$year < 2025, ])
bt <- sc_backtest(st[st$year == 2025, ], fl_past)
c(winners_right = sum(bt$winner_correct),
  final_two_right = sum(bt$final_two_correct),
  mean_tcp_error = mean(abs(bt$tcp - bt$predicted_tcp), na.rm = TRUE))
#>   winners_right final_two_right  mean_tcp_error 
#>      145.000000      146.000000        1.397355
```

![Scatter plot of each 2025 seat's real two-candidate vote for the
winner against the vote replayed from first preferences with flows
learned from 2016 to 2022. Points sit close to the diagonal; 5 seats
where the replay picked the wrong winner are
highlighted.](figures/margins-backtest-chart-1.png)

The replay picks the right winner in 145 seats and the right final two
in 146. The misses are close seats involving independents or the Greens,
where a single national flow for all independents is weakest.

## Every seat’s real margin

[`sc_margins()`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md)
puts it together. At every count with three or more candidates left, it
moves just enough votes between the two lowest for them to swap places,
replays the rest of the count with the flows, and records the shift if
the winner changes. The counts before the tested stage are the real
ones, so the model only fills in counts that never happened.

``` r

m <- sc_margins(st[st$year == 2025, ], fl)
closer <- m[m$effective_margin < m$tcp_margin, ]
closer[order(closer$effective_margin),
       c("division", "winner_party", "tcp_margin", "effective_margin",
         "pivot_remaining", "alt_winner_party", "alt_share")]
#>     division winner_party tcp_margin effective_margin pivot_remaining
#> 56   Forrest           LP   2.235640        0.3815719               3
#> 133     Ryan          GRN   3.267866        0.3928979               3
#> 68      Grey           LP   4.642079        1.0623965               3
#> 9    Bendigo          ALP   1.398933        1.2563662               4
#> 130 Richmond          ALP  10.003621        1.6245522               3
#> 88  La Trobe           LP   2.060453        1.7183308               5
#> 16    Bowman          LNP   2.427607        2.1947086               5
#> 20  Brisbane          ALP   8.959772        3.1057836               3
#> 24    Calare          IND   6.779621        4.0558217               3
#>     alt_winner_party alt_share
#> 56               IND  50.91365
#> 133              ALP  55.30088
#> 68               IND  50.66237
#> 9                 NP  51.09845
#> 130              GRN  52.84750
#> 88               ALP  50.23700
#> 16               ALP  50.04632
#> 20               GRN  53.48109
#> 24               IND  52.57233
```

`pivot_remaining` is the number of candidates in the count when the
decisive swap happens; `alt_share` is the replayed final vote of the
candidate who would have won instead. Where it sits near 50, as in
Bowman and La Trobe, the alternative is itself a coin toss and the seat
was less exposed than the effective margin suggests.

## Ask your own question

[`sc_count()`](https://charlescoverdale.github.io/scrutineer/reference/sc_count.md)
replays any count, so it also answers what-if questions. Here Richmond’s
first preferences are rerun with two points moved from Labor to the
Greens.

``` r

rich_fp <- st[st$year == 2025 & st$division == "Richmond" & st$count == 0, ]
total <- sum(rich_fp$votes)
rich_fp$votes[rich_fp$party == "ALP"] <- rich_fp$votes[rich_fp$party == "ALP"] - 0.02 * total
rich_fp$votes[rich_fp$party == "GRN"] <- rich_fp$votes[rich_fp$party == "GRN"] + 0.02 * total
replay <- sc_count(rich_fp, fl)
replay[replay$count == max(replay$count), c("candidate", "party", "share", "elected")]
#>         candidate party    share elected
#> 60    Mandy NOLAN   GRN 54.49028    TRUE
#> 61  Kimberly HONE    NP 45.50972   FALSE
#> 62 Justine ELLIOT   ALP  0.00000   FALSE
```

[`sc_as_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_as_flows.md)
builds a flow model from assumptions instead of data, for example a
how-to-vote card that sends Labor preferences elsewhere.

## Limits

- The AEC publishes how each excluded candidate’s bundle of ballots
  split, not each ballot’s full order of preferences. The model follows
  bundles, so a Greens bundle late in the count is treated as Greens
  ballots even if some arrived from earlier exclusions.
- All independents share one flow. Community independents and
  conservative independents attract and send preferences differently,
  which is where the backtest misses cluster.
- The effective margin is one route to a different result, the smallest
  found by swapping adjacent candidates. Larger, coordinated shifts are
  not searched.
