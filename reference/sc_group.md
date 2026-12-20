# Map party codes to flow groups

Map party codes to flow groups

## Usage

``` r
sc_group(party, groups = sc_party_groups())
```

## Arguments

- party:

  Character vector of AEC party codes, such as `"ALP"` or `"GVIC"`.
  Missing codes (candidates with no party) map to `IND`.

- groups:

  A data frame with columns `party` and `group`, such as the output of
  [`sc_party_groups()`](https://charlescoverdale.github.io/scrutineer/reference/sc_party_groups.md).

## Value

A character vector of groups, the same length as `party`. Codes not
found in `groups` map to `OTH`.

## Examples

``` r
sc_group(c("ALP", "LNP", "GVIC", "AJP", "XYZ", NA))
```
