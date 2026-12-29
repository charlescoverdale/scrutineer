# Put chosen candidates in a group of their own

Party groups pool every independent into one group, `IND`, but
independents are not alike: a well-funded community independent in a
wealthy city seat draws preferences, and passes them on, quite unlike a
local independent in a regional seat. `sc_regroup()` moves named
candidates into a group of their own, so
[`sc_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_flows.md)
estimates their flows separately.

## Usage

``` r
sc_regroup(x, candidates, groups = sc_party_groups())
```

## Arguments

- x:

  A data frame with one row per candidate (per count or per polling
  place), with columns `division`, `candidate` and `party` or `group`,
  and optionally `year`: the bundled
  [aec_dop](https://charlescoverdale.github.io/scrutineer/reference/aec_dop.md),
  the output of
  [`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md)
  or of
  [`sc_booth_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_booth_votes.md).

- candidates:

  A data frame with columns `division`, `candidate` and `group`, and
  optionally `year`, naming the candidates to move. Names must be spelt
  as in `x`; the AEC writes surnames in capitals, as in
  `"Justine ELLIOT"`. Rows for seats that are not in `x` are ignored. A
  warning lists any other row that matches nobody. With two-candidate
  votes it also lists those who missed the final two.

- groups:

  Party groups used to fill the `group` column when `x` has none. See
  [`sc_party_groups()`](https://charlescoverdale.github.io/scrutineer/reference/sc_party_groups.md).

## Value

`x`, with a `group` column in which the named candidates have the group
given in `candidates`.

## Details

The bundled
[community_independents](https://charlescoverdale.github.io/scrutineer/reference/community_independents.md)
lists the independents Climate 200 supported at the 2022 and 2025
elections, in the group `TEAL`. Any table in the same shape works, for
example to separate a party's breakaway candidates.

## Examples

``` r
dop <- sc_regroup(aec_dop[aec_dop$year == 2025, ], community_independents)
table(dop$group[dop$count == 0])
fl <- sc_flows(sc_stages(dop))
sc_split(fl, "TEAL", c("ALP", "LIB"))
sc_split(fl, "IND", c("ALP", "LIB"))
```
