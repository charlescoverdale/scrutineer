# Estimate preference flows from distributions of preferences

Fits a model of where an excluded candidate's ballots go, using every
exclusion in one or more distributions of preferences.

## Usage

``` r
sc_flows(x, prior = 5000, boot = 0, tol = 1e-10, max_iter = 10000)
```

## Arguments

- x:

  A data frame of transfers from
  [`sc_transfers()`](https://charlescoverdale.github.io/scrutineer/reference/sc_transfers.md),
  or count stages from
  [`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md).

- prior:

  Number of pseudo-ballots that shrink each group's weights towards the
  pooled fit. Larger values mean more shrinkage.

- boot:

  Number of resampled refits to keep, 0 (the default) for none.

- tol, max_iter:

  Convergence tolerance and iteration limit. A fit that reaches the
  limit gives a warning.

## Value

An object of class `sc_flows`: a list with `weights` (a matrix, rows are
the excluded group and columns the receiving group, rows sum to one),
`pooled` (the pooled weights), `exclusions` and `ballots` (the number of
exclusions and ballots behind each row), `exhaust` (the share of each
group's bundles that went to nobody, 0 under full preferential voting),
`spread` (see Details), `prior` and, when `boot` is above 0, `draws` (a
list of `sc_flows` refits).

## Details

Each party group `h` has a weight `w[h, r]` for every group `r`. When a
candidate from group `h` is excluded, their bundle splits among the
candidates still in the count in proportion to those candidates'
weights. This is a Luce choice model: the split between any two
candidates does not depend on who else is still in the count. It is
fitted by maximum likelihood, treating each transferred ballot as one
observation, with the minorisation-maximisation algorithm of Hunter
(2004).

Weights for each group are shrunk towards a pooled fit across all
groups, by adding `prior` pseudo-ballots that split in the pooled
proportions. This keeps the weights finite for pairings the data never
saw, such as a Labor bundle splitting between a Liberal and a National.

The model follows the bundle, not the ballots inside it: a Greens bundle
late in the count includes ballots that reached the Greens from earlier
exclusions, and the model treats them as Greens ballots. The AEC does
not publish ballot-level preferences for the House, so the bundle is the
finest unit available.

Set `boot` to also refit the model on `boot` resamples of the seats
(drawn with replacement, keeping each seat's exclusions together). The
refits travel with the flows, and
[`sc_margins()`](https://charlescoverdale.github.io/scrutineer/reference/sc_margins.md)
uses them to say how sure each effective margin is. Call
[`base::set.seed()`](https://rdrr.io/r/base/Random.html) first for
reproducible resamples.

No seat follows the average exactly: how-to-vote cards, local candidates
and local history all move preferences. `spread` measures how far. It is
the standard deviation, across seats, of the log weight of a receiving
candidate around the fitted one, after taking out the noise of counting
a finite number of ballots, with large bundles counting for more. A
value of 0.25 means the odds of a ballot going to one candidate over
another typically sit within a factor of about 1.4 of the fitted odds.

## References

Hunter, D. R. (2004). MM algorithms for generalized Bradley-Terry
models. *The Annals of Statistics*, 32(1), 384-406.
[doi:10.1214/aos/1079120141](https://doi.org/10.1214/aos/1079120141)

## See also

[`sc_split()`](https://charlescoverdale.github.io/scrutineer/reference/sc_split.md)
to read flows for a given set of candidates,
[`sc_count()`](https://charlescoverdale.github.io/scrutineer/reference/sc_count.md)
to replay a count with them.

## Examples

``` r
fl <- sc_flows(sc_stages(aec_dop[aec_dop$year == 2025, ]))
fl
# A Labor bundle with Greens and Liberal candidates still in the count
sc_split(fl, "ALP", c("GRN", "LIB"))
```
