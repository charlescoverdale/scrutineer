# Party groups used to pool preference flows

Preference flows are estimated for groups of parties rather than for
every party code, because most minor parties stand too few candidates
for their own flows to be estimated. The major parties, the Greens, One
Nation and independents each form their own group. Minor parties are
pooled into `RIGHT`, `PROG` (progressive) or `OTH`. That sorting is the
package author's judgement of where each party's voters and preferences
tend to sit, not a classification published by anyone. Candidates the
AEC lists as not affiliated (`NAFD`, or no code) count as independents.

## Usage

``` r
sc_party_groups()
```

## Value

A data frame with columns `party` (the AEC party code) and `group`.

## Details

The table covers every party code that stood for the House of
Representatives from 2016 to 2025. Anything it does not list maps to
`OTH`, with a warning. Edit the returned table and pass it to
[`sc_group()`](https://charlescoverdale.github.io/scrutineer/reference/sc_group.md)
(or to the `groups` argument of
[`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md))
to use your own grouping.

State commissions do not use the AEC's codes. In New South Wales `"LAB"`
is Labor, `"LIB"` the Liberals and `"CLP"` Country Labor, which here is
the Country Liberal Party. Give state counts the AEC's codes, or a table
of your own, first.

## Examples

``` r
head(sc_party_groups())
table(sc_party_groups()$group)
```
