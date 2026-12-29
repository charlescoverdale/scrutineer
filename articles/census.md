# The Census behind every booth

The Australian Electoral Commission (AEC) publishes, for each of the
country’s 60,000 Statistical Area 1 (SA1) neighbourhoods, how many of
its voters voted at each polling place. Join that to the 2021 Census and
every booth gets a profile of the neighbourhoods its voters came from:
how many residents hold a degree, how many use a language other than
English at home, how old they are, whether they rent.

scrutineer builds that join and bundles it for the 2025 federal election
as `booth_census`: 8,912 polling places and pre-poll centres, each with
its first-preference result and thirteen Census measures. Below, “voters
with a degree” is shorthand for the degree share of the neighbourhoods
voters came from. The first thing it shows is how sharply the vote
splits on education.

The first two charts rank the booths by a Census measure and split them
into ten groups with equal numbers of votes, not equal numbers of
booths. Booths with few graduates tend to be small, so the first group
in the chart below holds 1,591 booths and the last 770.

![Line chart of 2025 first-preference vote in ten groups of booths with
equal numbers of votes, ranked by the share of voters with a university
degree. One Nation falls from 12 per cent in the group with the fewest
graduates to 2 per cent in the group with the most; the Greens rise from
7 to 19 per cent; independents jump to 16 per cent in the last
group.](figures/census-hero-1.png)

In the group of booths whose voters are least likely to hold a degree,
One Nation won 12% of first preferences and the Greens 7%. In the most
educated group, the Greens won 19% and One Nation 2%. Independents took
16% there, three quarters of it in seats with a candidate backed by
Climate 200. Labor’s vote rises with education from 29% to 40% in the
eighth group, then falls back to 32% in the last. The Coalition’s falls
gently, from 35% to 29%.

## Language at home

![Line chart of 2025 first-preference vote in ten groups of booths with
equal numbers of votes, ranked by the share of voters who speak a
language other than English at home. Labor rises from 25 to 47 per cent
and the Coalition falls from 38 to 23 per
cent.](figures/census-language-1.png)

Language cuts the other way. Labor’s first-preference vote runs from 25%
in the most English-only group of booths to 47% in the one where a
language other than English is most common at home; the Coalition’s
falls from 38% to 23%. The two measures are not the same divide. Western
Sydney is multilingual and has few graduates; the inner suburbs of
Melbourne and Brisbane have many graduates and speak mostly English.

## Two kinds of three-way contest

![Scatter plot of the 150 seats at the 2025 federal election, with the
share of voters holding a degree on the horizontal axis and the vote of
the third-placed candidate when three were left on the vertical axis. Of
the 21 seats where the third candidate held 25 per cent or more, 15 are
seats where fewer than 30 per cent of voters hold a degree, such as
Grey, Flynn, Durack, and 6 where 39 per cent or more do, such as
Bradfield, Macnamara, Brisbane.](figures/census-threeway-1.png)

21 seats in 2025 had a third candidate still holding a quarter of the
vote when three were left. In 15 of them fewer than 30% of voters hold a
degree, and in 11 of those the third candidate was an independent, a
National or One Nation (Grey, Flynn, Durack, O’Connor). In the other 6,
39% or more do. Five are contests between Labor, the Coalition and the
Greens (Brisbane, Griffith, Macnamara, Perth, Ryan) and the sixth,
Bradfield, had a teal instead.

Of the 42 seats where between 23% and 39% of voters hold a degree, only
Newcastle was a three-way contest. With 21 seats in all, that gap could
be chance.

## Every seat on two axes

![Scatter plot of the 150 seats at the 2025 federal election by the
share of voters holding a degree and the share using a language other
than English at home, coloured by the winning party. Labor seats spread
across the multilingual side; most Coalition seats cluster where both
shares are low; the seats with the highest degree shares were won by
Labor, independents and the Greens.](figures/census-map-1.png)

Most of the Coalition’s 2025 seats sit in the bottom-left corner, with
few graduates and few second languages: in the middle one of its 43
seats, 16% of voters hold a degree and 7% use another language at home.
Labor won 38 of the 42 seats where more than 30% do. The 15 seats with
the most graduates split between Labor (9), independents (5) and the
Greens (1), with none for the Coalition.

## How the profiles are built

Each booth’s profile is a voter-weighted average of the SA1s its voters
came from, using the AEC’s count of votes by SA1. That matters most for
pre-poll centres, which took 38.5% of all 2025 votes and serve a wider
area than a polling place: a pre-poll centre gets the profile of the
neighbourhoods its voters live in, not of its street.

Three cautions. These are relationships between places, not people: a
booth full of graduates voting Green does not prove that the graduates
did, and a neighbourhood’s residents include people who did not or could
not vote. The Census is from 2021, four years before the election; where
voters live in suburbs built since, their SA1 had few residents at the
Census, and the `matched` column records how much of a booth’s vote has
a usable profile. And the AEC’s 2019 and 2022 SA1 files use 2016
boundaries, so the bundled data cover 2025 only;
`sc_census(year = 2016)` reads the profiles that match them.

## Do it yourself

``` r

library(scrutineer)

# Bundled: every 2025 polling place, its result and its Census profile.
lm(fp_on ~ degree + trade + age_65_plus + other_language,
   data = booth_census, weights = formal)

# Every 2025 seat's profile, on the 2025 boundaries.
division_census[order(-division_census$degree), c("division", "degree", "other_language")]

# Build it yourself (about 390 MB of downloads, cached).
census <- sc_census()
votes  <- sc_sa1_votes(2025)
booths <- sc_catchments(votes, census)
```
