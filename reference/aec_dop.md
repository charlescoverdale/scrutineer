# Distributions of preferences, federal elections 2016 to 2025

The full distribution of preferences for every House of Representatives
seat at the 2016, 2019, 2022 and 2025 federal elections, as published by
the Australian Electoral Commission. Count 0 holds first preferences; at
each later count one candidate is excluded and their ballots are
transferred. Rows for candidates excluded at an earlier count are
dropped.

## Usage

``` r
aec_dop
```

## Format

A data frame with 21,575 rows and 11 columns:

- year:

  Election year.

- state:

  State or territory abbreviation.

- division:

  Electoral division (seat).

- count:

  Count number, 0 for first preferences.

- ballot_position:

  Position on the ballot paper.

- candidate:

  Given name and surname, as the AEC prints them. Two candidates have a
  single name.

- party:

  AEC party code, `NA` for candidates with no party.

- party_name:

  Party name.

- votes:

  Ballots held after the count.

- transfer:

  Ballots received at the count; negative for the candidate excluded at
  that count.

- elected:

  `TRUE` for the winning candidate.

## Source

Australian Electoral Commission, House of Representatives distribution
of preferences downloads, <https://results.aec.gov.au>, licensed under
CC BY 4.0. See `data-raw/aec_dop.R` in the source repository.
