# How close each seat came to a different winner

The published margin is the winner's two-candidate-preferred vote minus
50: the share of the vote that would have to move from the winner to the
runner-up at the final count to change the result. In a three- or
four-way contest a smaller shift can be enough at an earlier count, by
changing who is excluded and so who makes the final two. `sc_margins()`
looks for the smallest one.

## Usage

``` r
sc_margins(x, flows, max_remaining = 5, exhaust = NULL, level = 0.9)
```

## Arguments

- x:

  Count stages from
  [`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md),
  or anything it accepts. Each seat must run to a final two.

- flows:

  An `sc_flows` object from
  [`sc_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_flows.md).

- max_remaining:

  The most candidates left at a count for a shift to be looked for
  there, 3 or more. The default, 5, covers the last three, the last four
  and the last five.

- exhaust:

  Share of each excluded candidate's ballots that exhaust. See
  [`sc_count()`](https://charlescoverdale.github.io/scrutineer/reference/sc_count.md).

- level:

  Coverage of the interval for the effective margin, used when `flows`
  carries resampled refits.

## Value

A data frame with one row per seat and columns:

- `year`, `state`, `division`, `winner`, `winner_party`, `runner_up`,
  `runner_up_party`.

- `tcp_margin`, the published margin, and `effective_margin`, the
  smallest shift found, in percentage points of the votes in the count
  at the time. They are equal when no earlier count offers a smaller
  shift.

- `tcp_votes` and `effective_votes`, the same in votes. Each is the
  point at which the result ties.

- `pivot_count` and `pivot_remaining`, the count at which the votes move
  and the number of candidates left at it, and `pivot_out`, the
  candidate who would go out there instead of the one who did (`NA` when
  the published margin is the smallest shift).

- `alt_winner`, `alt_winner_party`, `alt_runner_up` and `alt_share`: who
  would win, who they would beat, and the winner's final share, all
  after the shift. `alt_share` is 50 when the last hurdle is the final
  count.

When `flows` carries resampled refits, also `effective_low` and
`effective_high` (the interval for the effective margin), `early_prob`
(the share of refits in which an earlier count offers a smaller shift
than the published margin) and `alt_prob` (the share of refits in which
the smallest shift elects `alt_winner`).

## Details

At each count with three to `max_remaining` candidates left, votes may
move from any of them to any other. `sc_margins()` finds the smallest
number that has to move for someone else to be excluded and, in the end,
someone else to win. It checks every order in which the remaining
candidates could go out, with `flows` deciding where their ballots go;
for a given order the cheapest shift is a small linear programme, and
orders that cannot beat the best shift so far are skipped. This is the
branch-and-bound search of Magrino and others (2011) and Blom and others
(2016), with estimated flows in place of the ballots, which the
Australian Electoral Commission does not publish for the House of
Representatives.

Two things keep the answer close to what happened. The votes at the
count where the shift is made are the real ones, so the flow model is
used only from there on. And orders of exclusion that come back to a set
of candidates the real count also reached are left out. Under full
preferential voting the tallies depend only on who is left, not on the
order the others went out, so a shift that leads back to the real last
three, say, can never be smaller than the smallest one at the last three
itself. In particular, no shift that ends with the real final two can be
smaller than the published margin.

Counts before the last few rarely matter and take much longer to search:
see `max_remaining`. Shifts at counts before that limit are not looked
at, so for the flows given the effective margin can be too large but
never too small. The flows are averages, and they can put it out either
way.

## How sure is it?

The flow model gives averages, and the shift found can hinge on them. If
`flows` was fitted with `boot` above 0, each seat is searched again with
every refit, after moving the seat's flows away from the average by as
much as real seats differ (the `spread` in
[`sc_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_flows.md)).
The interval is the range of answers. Call
[`base::set.seed()`](https://rdrr.io/r/base/Random.html) first for
reproducible intervals.

Two checks say how far to trust the answers. The first is New South
Wales in 2015, where the ballots were published and Blom, Stuckey and
Teague (2018) worked out the true smallest shift in all 93 seats. In
five it was smaller than the published margin. `sc_margins()` also
reports five: four of those and Davidson, by 25 votes. It misses
Lismore, where 209 votes would have done and it reports 1,172, because
the preferences there were far from the average. In four seats it
reports fewer votes than were needed, the most in Heffron: 5,385 against
5,824.

The 90 per cent interval held the true margin in four of the five seats,
all but Lismore. It also held it in the other 88, but that says little:
in most of those the refits agree on the published margin and the
interval has no width. The flows came from the same 93 counts, so expect
to do less well with flows from another election.

The second compares the modelled split of each federal bundle with the
real one, by the share that went to the candidate who received most of
it. With flows fitted on the same elections, 90 per cent ranges held
that share 95 per cent of the time with two candidates left and 91 per
cent with three, but about 82 per cent with four and 75 per cent with
five. So treat the interval as too narrow when `pivot_remaining` is 5,
and when `flows` comes from other elections, where the same figures ran
from 55 to 95 per cent.

## References

Blom, M., Teague, V., Stuckey, P. J. and Tidhar, R. (2016). Efficient
computation of exact IRV margins. *ECAI 2016*, Frontiers in Artificial
Intelligence and Applications, IOS Press, 480-488.
[doi:10.3233/978-1-61499-672-9-480](https://doi.org/10.3233/978-1-61499-672-9-480)

Blom, M., Stuckey, P. J. and Teague, V. J. (2018). Computing the margin
of victory in preferential parliamentary elections. *Electronic Voting*,
Lecture Notes in Computer Science, Springer, 1-16.
[doi:10.1007/978-3-030-00419-4_1](https://doi.org/10.1007/978-3-030-00419-4_1)

Magrino, T. R., Rivest, R. L., Shen, E. and Wagner, D. (2011). Computing
the margin of victory in IRV elections. *2011 Electronic Voting
Technology Workshop / Workshop on Trustworthy Elections (EVT/WOTE '11)*,
USENIX.

## Examples

``` r
st <- sc_stages(aec_dop[aec_dop$year == 2025, ])
fl <- sc_flows(st)
m <- sc_margins(st[st$division %in% c("Richmond", "Griffith", "Sydney"), ], fl)
m[, c("division", "winner_party", "tcp_margin", "effective_margin",
      "pivot_out", "alt_winner_party")]
```
