# The Census behind every booth

Every polling place in Australia now comes with a Census profile. The
AEC publishes, for each of the country’s 60,000 Statistical Area 1
neighbourhoods, how many of its voters voted at each polling place. Join
that to the 2021 Census and every booth gets a description of the people
who actually voted there: how many hold a degree, how many speak a
language other than English at home, how old they are, whether they
rent.

scrutineer builds that join and bundles it for the 2025 federal election
as `booth_census`: 8,912 polling places and pre-poll centres, each with
its first-preference result and thirteen Census measures. The first
thing it shows is how sharply the vote now splits on education.

![Line chart of 2025 first-preference vote by tenth of booths ranked by
the share of voters with a university degree. One Nation falls from 12
per cent in the least degree-educated tenth to 2 per cent in the most;
the Greens rise from 7 to 19 per cent; independents jump to 16 per cent
in the top tenth.](figures/census-hero-1.png)

In the tenth of booths whose voters are least likely to hold a degree,
One Nation won 12% of first preferences and the Greens 7%. In the most
educated tenth, the Greens won 19% and One Nation 2%. Independents,
almost all of them teals at that end, took 16%. Labor’s vote rises with
education until the very top, where it falls back as the teals take
over. The Coalition’s falls gently across the whole range.

## Language at home

![Line chart of 2025 first-preference vote by tenth of booths ranked by
the share of voters who speak a language other than English at home.
Labor rises from 25 to 47 per cent and the Coalition falls from 38 to 23
per cent.](figures/census-language-1.png)

Language cuts the other way. Labor’s first-preference vote runs from 25%
in the most English-only booths to 47% where a language other than
English is most common at home; the Coalition’s falls from 38% to 23%.
The two measures are not the same divide. Western Sydney is multilingual
and has few graduates; the inner suburbs of Melbourne and Brisbane have
many graduates and speak mostly English.

## Three-way contests sit at both ends

The education divide explains where the three-way contests are, and why
they come in two kinds.

![Scatter plot of the 150 seats at the 2025 federal election, with the
share of voters holding a degree on the horizontal axis and the vote of
the third-placed candidate when three were left on the vertical axis. Of
the 21 seats where the third candidate held 25 per cent or more, 10 are
seats where fewer than a fifth of voters hold a degree, such as Grey,
Flynn, Durack, and 6 where 30 per cent or more do, such as Bradfield,
Macnamara, Brisbane.](figures/census-threeway-1.png)

21 seats in 2025 had a third candidate still holding a quarter of the
vote when three were left. 10 of them are seats where fewer than one
voter in five holds a degree, all outside the capitals’ inner suburbs,
where the third candidate was an independent, a National or One Nation
(Grey, Flynn, Durack, O’Connor). 6 are seats where 30% or more do,
contests between Labor, the Liberals and the Greens or a teal
(Bradfield, Macnamara, Brisbane, Ryan). In the middle, where between 20%
and 30% of voters hold a degree, only 5 of 44 seats were three-way
contests. The middle is where the old Labor-versus-Coalition contest
survives.

## Every seat on two axes

![Scatter plot of the 150 seats at the 2025 federal election by the
share of voters holding a degree and the share using a language other
than English at home, coloured by the winning party. Labor seats spread
across the multilingual side; Coalition seats cluster where both shares
are low; Greens and independent seats sit where degree shares are
high.](figures/census-map-1.png)

The Coalition’s 2025 seats sit in the bottom-left corner: few graduates,
few second languages. Labor holds almost everything up the multilingual
side. Greens and independents hold the far right, where graduates
dominate. A seat’s place on these two axes says a lot about which
three-way contest it is likely to have.

## How the profiles are built

Each booth’s profile is a voter-weighted average of the SA1s its voters
came from, using the AEC’s count of votes by SA1. That matters most for
pre-poll centres, which now take about two in five votes and draw from
across a city: a pre-poll centre gets the profile of the people who
voted there, not of its street.

Three cautions. These are relationships between places, not people: a
booth full of graduates voting Green does not prove that the graduates
did. The Census is from 2021, four years before the election; where
voters live in suburbs built since, their SA1 had few residents at the
Census, and the `matched` column records how much of a booth’s vote has
a usable profile. And the AEC’s 2019 and 2022 SA1 files use 2016
boundaries, so for now the bundled data cover 2025 only.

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
