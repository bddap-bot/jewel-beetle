# Sampling games, media and activities

Use **N = 3 per metric per category**. Rank popularity and rating independently,
then take their union. In one round, a category with two complete lists
contributes three to six distinct examples. Never fill overlaps with lower
ranks. These frames contrast reach with appreciation within particular
audiences. Neither the categories nor the sources represent everyone.

The lists below define the rounds. Each Steam tag, each format–genre pair
and each activity group is a separate category. Freeze these choices before
looking at winners. Record later changes as new rounds.

## Steam games

Use these 18 Steam tags, spanning genres, play modes, access and presentation.
The number is the Steam store tag ID. The name is the SteamSpy path component
with spaces replaced by `+` (for example `Massively+Multiplayer`).

| Tag | ID | Tag | ID | Tag | ID |
| --- | --- | --- | --- | --- | --- |
| Action | 19 | Adventure | 21 | Casual | 597 |
| Indie | 492 | RPG | 122 | Simulation | 599 |
| Strategy | 9 | Sports | 701 | Racing | 699 |
| Massively Multiplayer | 128 | Free to Play | 113 | Co-op | 1685 |
| Puzzle | 1664 | Horror | 1667 | Rhythm | 1752 |
| VR | 21978 | Platformer | 1625 | Visual Novel | 3799 |

* **Popularity** — In [SteamSpy’s Action table](https://steamspy.com/tag/Action),
  replace `Action` with the tag name. Use all rows of the public “Games tagged”
  table across pages. Sort the **Owners** ranges by numeric lower bound
  descending, then upper bound descending, then numeric Steam app ID ascending.
  Keep both bounds and any data recovery warning. Ownership estimates include
  free claims, can be stale and often tie. They measure potential reach poorly
  for games with large inactive audiences.
* **Rating** — In [Steam store search](https://store.steampowered.com/search/?sort_by=Reviews_DESC&tags=19&category1=998&cc=us&l=english),
  replace only the 19 in `tags=19` with the chosen tag ID. Keep Games (998),
  US, English and User Reviews descending. Use Steam’s order. Record the
  positive percentage and review count when shown. Rounded percentages alone
  cannot reconstruct this order.

Use the respective source's tag membership independently. Keep individual
game app IDs, including free and early access games. Exclude packages, demos,
DLC, soundtracks and software. The SteamSpy table does not mark these, so open
the store page of each entry down to the runner-up. Record the listing or store
URL supporting each exclusion. Different tag coverage and storefront visibility can give
the two rankings different candidate pools.

## Other media

Cross each row with **all four** columns for 12 categories. Cells give
literal genre paths. Genres overlap. Keep the source's whole format section,
including specials in anime and novels in manga.

| Section | Comedy | Drama | Horror | Science fiction |
| --- | --- | --- | --- | --- |
| TMDB movies | 35-comedy | 18-drama | 27-horror | 878-science-fiction |
| MyAnimeList anime | 4/Comedy | 8/Drama | 14/Horror | 24/Sci-Fi |
| MyAnimeList manga | 4/Comedy | 8/Drama | 14/Horror | 24/Sci-Fi |

* For film popularity, replace `35-comedy` in TMDB’s [Popularity descending](https://www.themoviedb.org/genre/35-comedy/movie?sort_by=popularity.desc)
  chart and use its order. Popularity reflects platform interest.
* For film rating, replace `35` with the cell's leading number in TMDB’s
  [Top Rated](https://www.themoviedb.org/movie/top-rated?with_genres=35)
  chart and use its order. Leave its preset filters as they are. Open it in
  a browser that runs the page's scripts, then confirm that the filter panel
  shows the genre, Rating Descending and a **Minimum User Votes** value, and
  record that value with the other preset filters. If the panel has not
  drawn the value yet, reload and read it again before recording. The chart shows no vote
  count per film.
* For both, record movie ID and the user score shown on each movie page.
* TMDB's and TVmaze's robots files exclude some AI agents. An agent they name
  leaves those charts to a person with a browser. To repeat the earlier film
  ratings of round media-1, use the chart linked in its [notes](#recorded-rounds).
* Replace `4/Comedy` in the MyAnimeList [anime](https://myanimelist.net/anime/genre/4/Comedy)
  and [manga](https://myanimelist.net/manga/genre/4/Comedy) charts. Leave all
  other filters at defaults. Run each twice, selecting **Members** (list
  membership as popularity) and **Score** (community rating), highest first.
  Verify “Sorted by” after reload and record it even if the URL stays the
  same. Keep section, entry ID and displayed counts and scores including
  rounding suffixes. Membership can include plans to read or watch.

Use source order for both sites. Keep separately listed seasons and adaptations
distinct. If the same film appears on both sites, match original title,
release year and director against the entry pages. Cite the match and retain
both source IDs. Leave ambiguous matches separate with a note for review.

### Music, books, television and podcasts

Seventeen further categories cover music, books, television and podcasts.
Each genre is a separate category. A rating list ranks only entries with at
least the minimum number of ratings below.

| Section | Genres | Minimum ratings |
| --- | --- | --- |
| Recorded music (albums) | Pop, Rock, Hip Hop, Electronic, Heavy Metal | 10 |
| Prose books | Fantasy, Romance, Mystery, Biography | 50 |
| Live-action television | Comedy, Drama, Science fiction (all scripted), Reality | 50 |
| Podcasts | Comedy, Fiction, History, True Crime | 1,000 |

* **Music** — Calculate both lists from two open databases. The pool is
  ListenBrainz's [1,000 most played albums of all time](https://api.listenbrainz.org/1/stats/sitewide/release-groups?range=all_time&count=1000),
  which it calls release groups. Look each one up in MusicBrainz, for example
  [OK Computer](https://musicbrainz.org/ws/2/release-group/b1392450-e666-3926-a536-22c65f834433?inc=genres+ratings&fmt=json).
  Send one MusicBrainz request a second and repeat any that answers 503.
  MusicBrainz users vote on an album's genres and, separately, rate it. An
  album belongs to every category whose exact genre name (pop, rock, hip hop,
  electronic, heavy metal) has at least five genre votes. For popularity sort
  by listens descending. For rating sort by the average out of five
  descending, then number of ratings descending. Break remaining ties by
  ascending MusicBrainz ID. The rating list cannot find a loved album outside
  the pool.
* **Books** — Query Open Library's public [search service](https://openlibrary.org/search.json?q=subject:fantasy&sort=readinglog&fields=key,title,author_name,subject,ratings_average,ratings_count,readinglog_count)
  with `subject:` and the genre in lower case. It matches the word anywhere in
  a subject, as in “Fiction, romance, contemporary”. Readers add the subjects,
  so loosely tagged books get in. For popularity use `sort=readinglog`, the
  number of people who put the book on a reading log, including those who
  only want to read it. For rating use `sort=rating`, which ranks a book
  lower when it has few ratings. Use source order. Exclude comics, poetry
  collections and plays.
* **Television** — Filter TVmaze's [show list](https://www.tvmaze.com/shows?Show%5BshowType_enum%5D=1&Show%5Bgenre%5D=2&Show%5Bsort%5D=1)
  by Show Type **Scripted** (1) and Genre Comedy (2), Drama (1) or
  Science-Fiction (14), or by Show Type **Reality** (3) with the genre filter
  left empty. TVmaze gives animation a show type of its own, so these two
  leave it out. For popularity sort by **Most popular** (1) and for rating by
  **Highest rating** (7). Use source order. Each show's own page gives its
  number of ratings. A show with a handful of votes can top the rating order,
  hence the minimum.
* **Podcasts** — For popularity use the order of Apple Podcasts' US
  [Top Shows chart](https://podcasts.apple.com/us/charts/shows?l=en-US&genre=1303)
  for Comedy (1303), Fiction (1483), History (1487) or True Crime (1488). It
  shows ranks but no audience figures. Apple publishes no chart by rating, so
  calculate one. Read the number of ratings at each star level from the page
  of each of the chart's 50 numbered shows. Sort by mean stars descending,
  then number of ratings descending, then numeric show ID ascending. The
  result cannot find a loved show outside the chart.

## Human activities

Two surveys supply separate rounds. In the first, people reconstructed the
previous day episode by episode, under 16 broad activities. In the second, a
smartphone app asked people at random moments what they were doing, from a
list of 42 that includes arts, hobbies, gardening, music, spectator sport
and games.

### Day reconstruction survey

Rank the **Activities** rows of [Mean affect by situation (2004), Table 1, p. 1777](https://pdodds.w3.uvm.edu/files/papers/others/everything/kahneman2004a.pdf#page=3)
within the following four groups. Row numbers count from one under Activities,
stopping before Interaction partners. Keep combined survey responses intact.

| Group | Rows and activities |
| --- | --- |
| Relationships and care | 1 intimate relations, 2 socializing, 10 phone use, 12 caring for children |
| Rest and reflection | 3 relaxing, 4 prayer/worship/meditation, 7 watching TV, 11 napping |
| Food and household | 5 eating, 8 shopping, 9 food preparation, 14 housework |
| Exercise, work and travel | 6 exercising, 13 computer/email/Internet, 15 working, 16 commuting |

Use the **proportion of the sample reporting** at least one episode for
popularity and **mean positive affect** during the activity for rating
(0–6, combining happiness, friendliness and enjoyment). Sort each printed
column descending, breaking ties by ascending row number. Record all four
rows per group. These are reconstructed workdays of 909 employed women.
Participation includes obligations, and affect rates the experience during
an episode. Neither measures voluntary preference in the general population.

### Smartphone app survey

Rank the numbered rows of [Back to Edgeworth? (discussion paper 1932, revised November 2025), Table 1, p. 43](https://cep.lse.ac.uk/pubs/download/dp1932.pdf#page=44)
within the following five groups. The Mappiness app asked people in the UK
how happy they felt and to tick everything they were doing. The answers date
from 2010 to 2016. Leave out the residual rows 41 (something else) and
42 (other). Keep combined survey responses intact.

| Group | Rows and activities |
| --- | --- |
| Work, chores and care | 1 waiting, 2 commuting/travelling, 3 working/studying, 4 meeting/seminar/class, 5 cooking, 6 housework/chores/DIY, 7 shopping/errands, 8 admin/finances, 9 childcare/playing with children, 11 care or help for adults |
| Rest, food and body | 12 sleeping/resting/relaxing, 13 sick in bed, 14 meditating/religious activities, 15 washing/dressing/grooming, 17 intimacy, 18 eating/snacking, 19 tea or coffee, 20 alcohol, 21 smoking |
| Media, reading and chatting | 16 talking/chatting/socialising, 22 texting/email/social media, 23 browsing the Internet, 24 TV/film, 25 music, 26 speech or podcast, 27 reading |
| Sport, outdoors and animals | 10 pet care/playing with pets, 30 match/sporting event, 31 walking/hiking, 32 sports/running/exercise, 33 gardening/allotment, 34 birdwatching/nature watching, 36 hunting/fishing |
| Arts, hobbies and games | 28 theatre/dance/concert, 29 exhibition/museum/library, 35 computer or phone games, 37 other games/puzzles, 38 gambling/betting, 39 hobbies/arts/crafts, 40 singing/performing |

The groups follow the activity names, not the results. Each has at least
seven rows, while two top-three lists select at most six.

Use **Response Share** for popularity and the **Happy (0-100) coefficient**
for rating. The share is the percentage of answered prompts at which people
ticked the activity. It favours long and frequent activities over those many
people do now and then. The coefficient estimates the difference in happiness,
on a 0–100 scale, between moments when the same person is and is not doing
the activity. A negative value means less happy. It holds constant their
other activities, company, place, weather and time. Sort each printed column
descending, breaking ties by ascending row number. Copy the coefficients
without their significance stars. Record every row in the group.

Reuse a catalog work when a row's label names the same activity in other
words or adds a minor variant (cooking and preparing food is preparing food).
Give a selected row its own work when its label adds something experienced
differently, such as competitive sport beside exercise or film beside TV.

### Supplement

If cooperative tabletop role-play is absent from the union, add it once as
a **supplement** with a public rules source, date and rationale (shared play
and rewards after the session). Describe it under the round below, with no
category, rank or score. A generic socializing row does not establish
role-play.

## Record and replay a round

1. Use signed-out, freely readable pages with no key or payment. For each
   category make two records, even when both fail. Full rounds have 36 Steam,
   24 film, anime and manga, 34 music, book, television and podcast, and
   8 (day reconstruction) or 10 (app survey) activity records;
   a round may cover one section, such as the 8 film records. Save the
   round, UTC retrieval timestamp, category, metric, N, exact public URLs including pagination, active sort, filters,
   locale, tie rule and source warnings. Keep the survey publication year
   separate from the retrieval date.
2. For source-ordered charts start at the first result, skip ads and retain
   displayed order even for tied scores. Count each eligible source ID once,
   at first appearance. Skip unrated entries for rating only. Preserve original
   positions, exclusions with reasons, and consecutive eligible ranks from
   one through the first runner-up or end. For calculated orders keep the
   same cutoff evidence plus every candidate tied on the primary value at
   third place. Record candidate totals for calculated orders.
3. For each retained row save source ID, title, item URL or table row,
   displayed metric values, source position and eligible rank. Use null
   with a reason for unpublished numbers on an explicitly ordered chart.
   For example, a fourth entry tied with third on a chart retains fourth
   place and supplies cutoff evidence only. Mark ranks 1–3 selected and map each to a catalog work ID. Group selected
   rows by work ID **after** ranking. Keep every qualifying row as a reason,
   even if a work wins both lists or appears in multiple categories.
4. Mark each list `complete` for three verified ranks, `short` for an
   exhausted smaller pool, `partial` for an interrupted verified prefix or
   `unavailable` for no verifiable ranking. Record the attempted URL, failure
   or missing field, affected rows, verified count and missing ranks. Skip
   access walls. If an incomplete table could change a calculated order,
   mark it unavailable. Never assign a zero to missing data or substitute
   another sort. Include only verified ranks in the union and retain the
   other list independently.

Replay the recorded cutoff and union from these dated rows. Reopening a
live chart produces a new observation. Keep prior rounds intact.

## Recorded rounds

Rounds live in [samples.jsonl](samples.jsonl). The checker confirms that
each list's ranks follow its order, that a complete list keeps its runner-up
and every row tied at the cutoff, that its rows come from one source, that
its status matches the verified ranks and that every selected row names a
catalog work of that source's kind. A survey round must have every group of
its survey, and each list must rank all of its group's rows or be unavailable.

* **steam-1** (retrieved 21 December 2026): all 36 Steam lists complete,
  108 selections covering 71 games. Coverage gaps: SteamSpy warned that
  ownership estimates from June 2025 to November 2026 may repeat older
  values, and its tag tables state no pool size beyond the published rows
  (43 for Rhythm to 1,980 for Action). One SteamSpy title is outdated
  (Counter-Strike: Global Offensive for app 730); work names follow the
  current store page. Steam's review scores count English reviews only.
* **media-1** (retrieved 22 December 2026): all 24 media lists complete,
  with film ratings taken from TMDB's [genre chart in vote-average order](https://www.themoviedb.org/genre/35-comedy/movie?sort_by=vote_average.desc),
  72 selections covering 62 works: 23 TMDB films, 19 MyAnimeList anime and
  20 entries from its manga section. Berserk (manga) is selected in four
  lists. No work was selected from both TMDB and MyAnimeList. TMDB's genre
  charts show no score, so each user score was read from the movie page a
  few minutes after the chart. Coverage gaps:
  * TMDB's vote-average order applies no minimum vote count and shows no
    vote counts. The first ten entries of each chart scored 100% and appear
    in descending order of their recent movie IDs, so the four rated film
    lists most likely reflect very few ratings each, not broad appreciation.
  * TMDB popularity follows recent site activity. Of the 11 popular films
    (Dune: Part Three is in two lists), 9 are 2026 releases.
  * MyAnimeList stores its Sorted by choice in one `search_sort_anime`
    cookie for anime and manga alike, so a sort chosen on one chart carries
    over to the next. Each returned page was checked for the intended sort
    label, and its members or scores do not increase down the chart.
  * Member counts are rounded (3.1M) and include plans to watch or read.
    In three lists the site's order alone separates third from fourth place,
    which show equal values: anime Drama popularity (3.1M), anime Science
    fiction popularity (2.1M) and anime Comedy rating (9.02).
  * The manga rating lists include three light novels and a manhwa from the
    whole manga section.

* **media-2** (retrieved 22 December 2026): all 8 film lists complete,
  rating from TMDB's Top Rated chart, whose filter panel stated a minimum
  of 300 user votes. The popularity lists match media-1 position by position
  through the runner-up. The 24 selections cover 19 films; the 8 new to the
  catalog all come from the rating lists. Project Hail Mary tops Science
  fiction and is second in Comedy, and Demon Slayer: Kimetsu no Yaiba
  Infinity Castle is selected in Drama and Horror. The media sample is the
  union of media-1 and media-2, which keeps media-1's rated film lists and
  their warning. Coverage gaps:
  * The chart shows no vote count per film, so the minimum is the chart's
    own filter rather than a count read from each entry.
  * User scores are rounded to whole percentages. In Comedy (85%), Drama
    (87%) and Science fiction (84%) the source order alone separates third
    from fourth place.
  * 2026 releases lead three of the four rating lists (Accidental Partners
    in Comedy, Batman: Knightfall Part 1: Knightfall in Drama, Project Hail
    Mary in Science fiction): 300 votes admit recent films whose early
    raters may differ from later audiences.
  * IMDb's genre-filtered Top 250 chart (`/chart/top/?genres=comedy`)
    answered with 403 Forbidden, also to a headless browser, so it was
    skipped as walled.

* **activities-1** (retrieved 22 December 2026): all 8 activity lists
  complete, 24 selections covering all 16 activities in the survey table.
  Coverage gaps:
  * Each group has only four rows, and a different one ranks fourth on each
    metric, so the union contains all 16. The ranks order activities within
    a group but do not narrow the sample.
  * The table has no rows for reading, music, arts, crafts, gardening,
    watching sport, games or gambling. Several rows combine activities, such
    as prayer, worship and meditation.
  * It describes 909 employed women on a day they had worked, drawn from a
    convenience sample of 1,018 in a study published in 2004. Working
    therefore scores 1.00 for participation. Days off, other groups and
    smartphone use are not represented.

  **Supplement**: cooperative tabletop role-play
  (`work-cooperative-tabletop-role-play`) is absent from the table, so it
  joins the sample without a category, rank or score. Source: the free
  [Dungeons & Dragons Basic Rules introduction](https://www.dndbeyond.com/sources/dnd/basic-rules-2014/introduction),
  read signed out on 22 December 2026. It describes shared play: the players’
  characters must cooperate to succeed, an adventure has a beginning, middle
  and end and can take dozens of sessions, and many players meet friends every
  week or so for months or years. The sample includes it to examine rewards
  such as closure, friendship and shared memories. That these outlast a
  session is our hypothesis; the rules do not claim it.

* **activities-2** (retrieved 22 December 2026): all 10 app survey lists
  complete, 30 selections covering 26 of the 40 named activities. Of these,
  15 are new to the catalog, including gardening, listening to music,
  singing or performing, hobbies/arts/crafts, sport and games. The other 11
  reuse works from activities-1. The activity sample is the union of both
  rounds and the supplement. Coverage gaps:
  * Watching a match ranks fourth by popularity in Sport, outdoors and
    animals, and reading fourth by rating in Media, reading and chatting, so
    neither is selected. Podcasts, gambling, hunting and fishing also miss out.
  * Media, reading and chatting contributes only three works, because the
    same three top both lists: watching TV or film, socialising and music.
  * Other games or puzzles and singing or performing both show 0.40%. Row
    number breaks the tie, so games or puzzles takes third place by
    popularity. Singing or performing is selected by rating.
  * Labels combine activities. Hobbies, arts and crafts is one row, and so
    is theatre, dance and concert. Sleeping/resting/relaxing maps to the
    catalog's relaxing, not napping. Working includes studying, and housework
    includes DIY.
  * The people who answered are app users in the UK who volunteered from
    2010 to 2016, 33 years old on average. The coefficients describe
    happiness at the time, not a lasting benefit.

* **media-3** (retrieved 22 December 2026): all 34 lists for music, books,
  live-action television and podcasts complete, 102 selections covering 93
  works, none of them in the catalog before: 26 albums, 23 books, 21
  television shows and 23 podcasts. Two parts of the frame changed after a
  first look at the data. Book genres now match any subject containing the
  word, because an exact match missed It Ends with Us, the romance on the most
  reading logs. Heavy Metal replaced Jazz, because the album pool holds only
  two jazz albums. It has no classical ones either. The media sample is the
  union of media-1, media-2 and media-3. Coverage gaps:
  * BestEverAlbums has no genre filter. Album of the Year, Rate Your Music,
    AllMusic, Sputnikmusic and Discogs answered with 403 Forbidden or a
    browser check, and Last.fm needs scripts, so music uses open databases
    rather than a published genre chart. No category covers classical, jazz,
    folk or country.
  * ListenBrainz counts listens its users sent in, and MusicBrainz ratings
    number 10 to 108 per ranked album. Small differences in the average mean
    little. In Rock, Hip Hop and Electronic, fourth place has the same
    average as third and only fewer ratings. Eight of the 1,000 entries, all
    by BTS or its members, have no MusicBrainz ID there and so no genre. The
    most played of them has 359,157 listens, below every third place by
    popularity.
  * Open Library subjects are loose. Romance includes a picture book about a
    parent and child (Guess How Much I Love You), and Biography a novel about
    an invented film star (The Seven Husbands of Evelyn Hugo). Um casamento
    arranjado has many inconsistent edition records, so its high counts may
    not describe one published book. Three comics were excluded.
  * TVmaze shows no number behind its popularity order, and its ratings are
    rounded to one decimal. In Comedy (8.5) and Science fiction (8.8) the
    source order alone separates third from fourth place. Reality needed four
    pages to find four shows with 50 ratings, and 80 shows were passed over.
  * TMDB was not used for television, because its robots file now excludes
    AI agents.
  * Apple's chart changes daily and its method is not published. Podcast
    ratings rank only the 29 (Fiction) to 49 (Comedy) charting shows with
    1,000 ratings. Averages cluster near five stars: every show selected by
    rating has a mean above 4.8.

List each selection in a round, one line per work, list and rank (here
`steam-1`; the media sample is `media-1` to `media-3`, and the ranked
activities are `activities-1` and `activities-2`; supplements are not listed):

```sh
jq -r 'select(.round == "steam-1") | .n as $n | .category as $c | .metric as $m
  | .rows[] | select(.rank != null and .rank <= $n)
  | [.work, $c, $m, .rank] | @tsv' catalog/samples.jsonl | sort
```
