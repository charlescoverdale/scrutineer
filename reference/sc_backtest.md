# Test a flow model against real counts

Replays each seat's count from first preferences with `flows` and
compares the replay with the real distribution of preferences: did it
pick the right final two, the right winner, and how far was its
two-candidate-preferred vote from the real one?

## Usage

``` r
sc_backtest(x, flows)
```

## Arguments

- x:

  Count stages from
  [`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md)
  for the elections to test.

- flows:

  An `sc_flows` object from
  [`sc_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_flows.md).

## Value

A data frame with one row per seat and columns `year`, `division`,
`winner`, `predicted_winner`, `winner_correct`, `final_two`,
`predicted_final_two`, `final_two_correct`, `tcp` (the real winner's
final share) and `predicted_tcp` (that candidate's share in the replay,
`NA` when the replay ends with a different pair).

## Details

For an honest test, fit the flows on earlier elections than the one
being tested, as in the example.

## Examples

``` r
st <- sc_stages(aec_dop)
fl <- sc_flows(st[st$year < 2025, ])
bt <- sc_backtest(st[st$year == 2025, ], fl)
mean(bt$winner_correct)
mean(bt$final_two_correct)
mean(abs(bt$tcp - bt$predicted_tcp), na.rm = TRUE)
```
