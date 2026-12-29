# The margin that matters

Labor held Richmond, on the far north coast of New South Wales, by 10.0
points at the 2025 federal election. That is the published margin: the
winner’s share of the two-candidate-preferred count, minus 50. It treats
the seat as a contest between Labor and the Nationals, the two
candidates left at the end.

The real contest came one count earlier, when Labor, the Nationals and
the Greens were all still in. Labor was second of the three. Move 1.6
points of the vote from Labor to the Greens there and Labor would have
been out, and someone else would have won.

[`sc_margins()`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md)
makes that search for every seat. It takes the Australian Electoral
Commission’s (AEC) full distribution of preferences, learns where each
party’s preferences go, and looks for the smallest shift in votes, at
any of the last few counts, that would have changed the winner. That is
the effective margin.

The AEC calls a seat marginal when its winner has less than 56% of the
vote, a margin under 6 points. On published margins 46 seats were
marginal in 2025. Ten more were marginal in effect.

![Dot plot of the 10 seats at the 2025 federal election whose published
margin was 6 points or more and whose effective margin was less.
Brisbane: 9.0 published, 3.1 effective. Calare: 6.8 published, 4.1
effective. Durack: 10.2 published, 5.7 effective. Fisher: 6.0 published,
1.0 effective. Griffith: 10.6 published, 2.4 effective. Lyne: 9.8
published, 5.7 effective. Macnamara: 11.8 published, 5.3 effective.
O'Connor: 13.3 published, 5.2 effective. Richmond: 10.0 published, 1.6
effective. Wright: 8.0 published, 5.2
effective.](figures/margins-hero-1.png)

The blue lines show how much the answer depends on where preferences go.
In Brisbane, Calare, Fisher, Griffith, Macnamara, Richmond and Wright
the effective margin stays under 6 points across the whole range. In
Durack, Lyne and O’Connor it might not.

Who would have won is less certain than how close it was. In Richmond a
shift of 1.6 points removes Labor in every one of the 200 versions of
the flows tested, but the Greens then win only 48% of them, and the
Nationals the rest.

## More seats are three-way contests

The published margin takes the last two candidates as given. That is
safe when Labor and the Coalition are far ahead of everyone else, and
they are less far ahead than they were: the final two were not Labor and
the Coalition in 17 seats in 2016 and 35 in 2025.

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

In 7 seats in 2016, the candidate who came third still held a quarter of
the vote with three left. In 2025 there were 21. In seats like those the
order of the last three can matter as much as the final count, and the
published margin says nothing about it.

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
0.78 points ahead of Labor, 812 votes. Had the two changed places, Labor
would have faced the LNP with the Greens’ preferences. Moving 0.39
points of the vote, 406 votes, from the Greens to Labor at that count
would have made them level.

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

One Nation’s preferences went to the Coalition over Labor at even odds
in 2016 and three to one in 2025. Liberal preferences moved towards
Labor over the Greens, from 64% to 72%, and Labor’s to the Greens over
the Liberals slipped from 81% to 74%.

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
in 146. All five misses, Calwell, Cowper, Goldstein, Melbourne and
Monash, had an independent or a Green in the real or the replayed final
two.

## How the search works

At each count with five, four or three candidates left,
[`sc_margins()`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md)
lets votes move from any candidate to any other, tries every order in
which the rest could go out, and finds the fewest votes that would end
with a different winner. The votes at the count where the shift is made
are the real ones; the flows are used only from there on.

``` r

m <- sc_margins(st[st$year == 2025, ], fl)
m <- m[m$tcp_margin >= 6 & m$effective_margin < 6, ]
m[order(m$effective_margin),
  c("division", "winner_party", "tcp_margin", "effective_margin",
    "pivot_remaining", "pivot_out", "alt_winner_party")]
#>      division winner_party tcp_margin effective_margin pivot_remaining
#> 52     Fisher          LNP   6.034337        0.9630176               3
#> 130  Richmond          ALP  10.003621        1.6240758               3
#> 69   Griffith          ALP  10.573930        2.4173168               3
#> 20   Brisbane          ALP   8.959772        3.1053321               3
#> 24     Calare          IND   6.779621        4.0553511               3
#> 119  O'Connor           LP  13.283224        5.1600856               3
#> 150    Wright          LNP   7.977413        5.1681211               3
#> 99  Macnamara          ALP  11.795132        5.3195200               3
#> 46     Durack           LP  10.153248        5.6628913               3
#> 95       Lyne           NP   9.779607        5.7047650               3
#>           pivot_out alt_winner_party
#> 52   Morrison LAKEY              IND
#> 130  Justine ELLIOT              GRN
#> 69     Renee COFFEY              GRN
#> 20  Madonna JARRETT              GRN
#> 24       Andrew GEE              IND
#> 119     Darren MOIR               NP
#> 150  Scott BUCHHOLZ               ON
#> 99       Josh BURNS             GVIC
#> 46  Karen WHEATLAND               NP
#> 95     Digby WILSON              IND
```

`pivot_remaining` is the number of candidates left when the votes move,
and `pivot_out` the one who goes out there instead of the candidate who
really did. Fit the flows with `boot`, as in `sc_flows(x, boot = 200)`,
to get the ranges in the first chart.

There is one place to check the method against the truth. The ballots of
the 2015 New South Wales election were published, and Blom, Stuckey and
Teague [worked out from
them](https://doi.org/10.1007/978-3-030-00419-4_1) the smallest number
that would have changed each of the 93 results. In five seats it was
smaller than the published margin.
[`sc_margins()`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md),
which sees only the totals at each count, finds four of the five, adds
one that was not (by 25 votes), and misses Lismore, where preferences
ran far from the state’s average. Its 90% range held the true margin in
four of those five, all but Lismore. The flows came from the same
counts, so this is the method at its best.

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
- All independents share one flow here.
  [`sc_regroup()`](https://charlescoverdale.github.io/scrutineer/reference/sc_regroup.md)
  can give some of them their own, as the [Victoria
  article](https://charlescoverdale.github.io/scrutineer/articles/victoria.md)
  does for candidates Climate 200 supported.
- The effective margin is found from average flows. Where preferences
  run far from the average a seat can be closer than it says, as Lismore
  was in 2015, or safer, as Heffron was.
- Ranges are about right when the shift comes with two or three
  candidates left and too narrow with four or five: see
  [`?sc_margins`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md).
- Only the last five candidates are searched unless `max_remaining` is
  raised.
