# The 2025 federal election, counted with Victoria's preferences

Hold every vote from the 2025 federal election where it was. Same
candidates, same first preferences, same seats. Change one thing: when a
candidate is knocked out, let their voters’ preferences go where
Victorians’ went at the state election on 28 November 2026. Then count
every seat again.

10 seats change hands. Labor falls from 93 seats to 86, still a
majority, and the Coalition rises from 43 to 51. The Greens pick up
Melbourne and Wills from Labor. Nobody changed their vote; only the
order of their preferences changed.

That is the point of the exercise. With first preferences now spread
across four or five serious parties, who wins a seat depends more and
more on where those votes go next. Change the preferences and you change
the parliament.

![Dot chart of seats won by Labor, the Coalition, the Greens and
independents when the 2025 federal first preferences are counted with
preference flows from the 2016, 2019, 2022 and 2025 federal elections
and from the 2026 Victorian election. Labor wins between 92 and 95 seats
with any federal flows and 86 with Victoria's; the Coalition between 36
and 43, and 51 with Victoria's.](figures/victoria-hero-1.png)

The four federal rows are the control. Counted with the preferences of
any federal election since 2016, the 2025 votes give much the same
parliament: the flows have drifted, towards the Coalition, but slowly.
The Victorian row is a different country. Counting the 2025 votes with
2025’s own flows reproduces 148 of the 150 real winners, so the gap
between the last two rows is the preferences, not the method.

## Which seats

![Chart of the 10 seats that change hands when the 2025 federal first
preferences are counted with Victorian preference flows, showing the
party that wins with 2025 flows and the party that wins with Victoria's,
and how often the seat changed hands when the Victorian districts were
resampled. Calare: Independents to Coalition, 99% of resamples. Dickson:
Labor to Coalition, 100% of resamples. Forde: Labor to Coalition, 94% of
resamples. Kooyong: Independents to Coalition, 82% of resamples.
Melbourne: Labor to Greens, 100% of resamples. Monash: Independents to
Coalition, 69% of resamples. Moore: Labor to Coalition, 52% of
resamples. Petrie: Labor to Coalition, 100% of resamples. Solomon: Labor
to Coalition, 100% of resamples. Wills: Labor to Greens, 100% of
resamples.](figures/victoria-seats-1.png)

The Queensland seats (Dickson, Forde, Petrie) are Labor seats won from
behind on preferences, where One Nation and minor right-wing votes
topped up the Coalition at the end. Victorian One Nation voters were
more disciplined about it, and that is enough. In Melbourne and Wills
the Greens overtake Labor because Victorian Liberal voters were less
willing to put Labor ahead of the Greens than federal ones. Calare and
Kooyong are independent seats that the Nationals and Liberals take back.
Monash is the odd one: the Liberals won it in 2025, the recount with
2025’s own flows hands it to the independent, and Victoria’s flows hand
it back.

## What changed in the flows

![Dumbbell chart comparing federal 2025 and Victorian 2026 preference
flows between pairs of parties. One Nation preferences reaching the
Liberals ahead of Labor rise from 75 to 88 per cent; independents'
preferences reaching Labor ahead of the Liberals fall from 61 to 44 per
cent; minor progressive preferences reaching the Greens ahead of Labor
rise from 63 to 85 per cent.](figures/victoria-flows-1.png)

Three shifts do most of the work. One Nation voters put the Liberals
ahead of Labor 88% of the time in Victoria, against 75% federally.
Independents’ preferences, which leaned to Labor federally, leaned to
the Liberals in Victoria. And the minor left, dominated in Victoria by
the Victorian Socialists, sent its preferences to the Greens far more
than to Labor.

Victoria also shows something the federal counts barely could: how Labor
voters rank the Liberals against One Nation. Federally, Labor is almost
never knocked out while both are still in; it happened in 2 seats in
2025. In Victoria it happened in 22 districts, and Labor’s preferences
went to the Liberal ahead of One Nation 81% of the time (and to the
National ahead of One Nation 87% of the time). As One Nation becomes a
contender, that number decides seats.

## How sure is this?

The Victorian flows come from 88 districts, so they carry sampling
noise. Resampling the districts 200 times and recounting the 2025 votes
each time, between 8 and 15 seats change hands in 90% of the resamples
(median 11), and Labor ends with between 83 and 89 seats. Calare,
Dickson, Melbourne, Petrie, Solomon, Wills change hands in practically
every resample.

![Histogram of the number of 2025 federal seats that change hands across
200 resamples of Victoria's districts. With all Victorian flows the
median is 11 seats; keeping the federal flows for independents'
preferences the median is 7.](figures/victoria-boot-1.png)

The bigger caveat is the independents. scrutineer treats every
independent as one group, and Victoria’s independents are not the
federal teals: a Victorian independent is as likely to be a rural
conservative as a climate-focused professional. Keep the federal flows
for independents’ preferences and use Victoria’s for every party, and 5
seats change hands (Forde, Kooyong, Melbourne, Petrie, Wills), median 7
across resamples. That is the conservative answer; the full Victorian
set is the upper one.

## What this is and is not

This is not a forecast. Victorians voted in a state election with state
candidates and state how-to-vote cards, in a campaign that had its own
issues. Federal voters will not copy them. What the exercise shows is
how much rides on the order of preferences once first preferences are
spread thin, and that preference behaviour can shift a lot, quickly.

Two technical notes. The Victorian counts were provisional when this was
written. And like any model fitted to published counts, scrutineer sees
how a whole bundle of ballots split at each exclusion, not individual
ballot papers, so it follows bundles, not voters.

## Do it yourself

The Victorian file is in the package source at
`vignettes/articles/data/vec_2026_dop.csv`, built by
`data-raw/vec_2026.R`. Any count in that shape works.

``` r

library(scrutineer)
fed <- sc_stages(aec_dop)
vic <- sc_stages(read.csv("vec_2026_dop.csv"))

vic_flows <- sc_flows(vic)
recount <- sc_count(fed[fed$year == 2025, ], vic_flows)
sc_backtest(fed[fed$year == 2025, ], vic_flows)   # which winners change
```
