# How close each seat came to a different winner

The published margin is the winner's two-candidate-preferred vote minus
50: the share of the formal vote that would have to move from the winner
to the runner-up at the final count to change the result. In a three- or
four-way contest the result can turn on an earlier count instead, when
the candidate who finished third is excluded ahead of someone else.

## Usage

``` r
sc_margins(x, flows, level = 0.9)
```

## Arguments

- x:

  Count stages from
  [`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md),
  or anything it accepts.

- flows:

  An `sc_flows` object from
  [`sc_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_flows.md).

- level:

  Coverage of the interval for the effective margin, used when `flows`
  carries resampled refits.

## Value

A data frame with one row per seat and columns `year`, `state`,
`division`, `winner`, `winner_party`, `runner_up`, `runner_up_party`,
`tcp_margin` (published margin, percentage points), `effective_margin`
(smallest route to a different winner, percentage points), `pivot_count`
(the count at which that route starts; the final count when the
published margin is the smallest route), `pivot_remaining` (candidates
in the count at that point), `pivot_out` (the candidate who would have
been excluded instead), `alt_winner`, `alt_winner_party` and `alt_share`
(who would have won by that route and their final share, from the
replay), `routes` (how many counts offer a route to a different winner)
and `unreplayed` (counts skipped because the replay from them did not
elect the real winner). When `flows` carries resampled refits, also
`effective_low` and `effective_high` (the interval for the effective
margin across refits), `early_prob` (the share of refits in which the
smallest route starts before the final count) and `alt_prob` (the share
of refits under which the route at `pivot_count` holds: replaying from
that count elects the real winner, and moving the votes elects
`alt_winner` instead; 1 when the route is the final count, which needs
no replay).

## Details

`sc_margins()` tests every count with three or more candidates left. At
each one it moves just enough votes from the second-lowest candidate to
the lowest for the two to swap places, so a different candidate is
excluded, and replays the rest of the count with `flows`. If the replay
elects someone other than the unperturbed replay from the same count,
the votes moved are a route to a different winner. The effective margin
is the smallest route, counting the published margin as one.

A count is only tested if replaying the rest of the count from it,
without moving any votes, elects the real winner. Where it does not, the
flow model cannot reproduce what happened from that point, and any route
found there would say more about the model than the seat; such counts
are tallied in `unreplayed`.

Counts up to the tested stage are the real ones. Only the counts after
it are replayed, so the answer depends on the flow model only where the
real count never went.

The flow model is estimated, so a route can hinge on it. If `flows` was
fitted with `boot` above 0, each seat is also tested with every
resampled refit, which adds an interval for the effective margin and the
probability that the route found really elects `alt_winner`.

## Examples

``` r
st <- sc_stages(aec_dop[aec_dop$year == 2025, ])
fl <- sc_flows(st)
m <- sc_margins(st[st$division %in% c("Richmond", "Ryan", "Sydney"), ], fl)
m[, c("division", "winner_party", "tcp_margin", "effective_margin",
      "pivot_out", "alt_winner_party")]
```
