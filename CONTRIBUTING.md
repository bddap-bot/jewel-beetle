# Contributing to Common Human Levers

Start with the [catalog schema](catalog/README.md) for file formats and
required fields. Keep the map independent of personal histories and play logs.

## Describe one response at a time

Search [names and aliases](catalog/index.md) across families first.
If two names describe the same process, add the other name to `aliases`.
If a design can vary two cues independently and the evidence supports
distinct routes to a response, describe each route separately. Aim for
dozens of distinct levers per family where the evidence permits.

Give each new lever one stable `CHL-NNNN` ID above all current and retired
IDs. Never reuse one. When merging duplicates, preserve names as aliases,
redirect retired IDs to the survivor and update the links.

Open every source yourself. Use freely readable material throughout,
including ranking pages and evidence for individual features. Skip anything
requiring payment, an account or an API key. Cite the pages you checked in
`sources`.

Three fields hold three kinds of claim. Keep each sentence in the field it
belongs to, so a reader can tell them apart without knowing the subject.

- In `findings`, say what people reported or what was measured: who, under
  which conditions, and what they said, chose or did. Add the limits of that
  evidence, such as a small sample, a failed replication or an alternative
  the study could not rule out. Leave explanations out. If nobody has
  measured the response itself, say what was measured instead.
- In `mechanism`, give the process proposed to turn the cue into the
  response, for example in perception, memory, learning or emotion, and the
  main rival process.
- In `evolution`, give the evolutionary or functional account: what
  advantage the response, or a broader capacity behind it, gives or gave, or
  how it arose. Search comparative, developmental and cross-cultural work and
  criticisms of each proposal. A psychological account, such as expectation
  or mood repair, belongs in `mechanism`. If an account concerns a broader
  capacity, say so. If the search finds no account, start with
  `No evolutionary account was found.` and say what was searched.
- Judge `status` from `evolution` alone. Use `known` only for an account the
  field treats as settled, `hypothesised` for a cited proposal and `unknown`
  when no account was found. A present-day benefit alone cannot establish how
  a response evolved. An illusion, for example, might be a side effect of a
  useful process.
- Name who proposes each account in `mechanism` and `evolution`, and cite the
  source in `sources`. Leave out explanations that nobody has published.
  If a search finds no proposed process, say so and say what was searched.
- In `application`, propose a concrete design change and say what response
  it might evoke. A comparison that holds other cues constant helps readers
  see which lever the design targets.

## Annotated seed example — closeness through synchronized movement

Follow `CHL-0002` in [levers](catalog/levers.jsonl) through
[its link](catalog/edges.jsonl) to `work-group-dance` in
[works](catalog/works.jsonl). This activity illustrates the schema outside
the ranked samples. The [dance study](https://ora.ox.ac.uk/objects/uuid%3Aa6d752e4-2d41-4abe-9344-4370c14f5d0a/files/m0b0ca0e5bdaf682dcc3e1dc88b14da1a)
supports different parts of the entry in different ways.

| Field | How to read the evidence |
| --- | --- |
| `aliases` | “Synchrony-induced bonding” names the same response. Exertion can vary separately, so it has its own link to CHL-0003. |
| `family` | The index lists the lever under “Closeness and belonging” because that is the response. Synchrony is only the cue. |
| `feature`, `effect` and `source` | The methods document identical movement cards and a verbal cue to switch, with a comparison group given different cards. That is the observed feature. The effect is inferred: matching gestures on cue makes coordination visible, which may help dancers feel closer. |
| `findings` | Students who danced the same moves in time reported a larger rise in closeness to their group than students given different moves. The field also records failed replications and one double-blind study in which closeness still rose. |
| `mechanism` | Overy and Molnar-Szakacs propose that moving in time blurs the line between self and other. Tarr and colleagues argue that it also releases endorphins whose effects become linked to the people present. Atwood and colleagues argue that participants expect closeness and answer accordingly. Each account says how the response arises and names who proposes it. |
| `evolution` and `status` | Tarr and colleagues suggest that group dance helped bond groups. Mehr and colleagues propose that coordinated displays evolved to show other groups how strong a coalition is. Neither proposal is established, so the status is `hypothesised`. |
| `application` | Try a shared sequence with partners in view, then compare separate sequences on the same beat. This is a proposed design test. |

## Select and link examples

Use the [sampling frames](catalog/sampling.md) for categories, sources and cutoff rules.

For each sample record the date, public ranking URLs, categories, N,
popularity and rating metrics, and tie rules. In each category take the
union of the top N by popularity and the top N by rating. Document which
rankings were unavailable and why. Keep every rank and selection reason
even when the same work qualifies under several categories or metrics.
Use one work ID across those selections.

For every game, media work or activity in `works.jsonl`, add a link for
each supported lever. In `source`, cite evidence for the specific feature.
In `feature`, describe what the source shows the work does. In `effect`,
explain how that feature could evoke the response; it is an inference unless
the source measured the response. The evidence for the response itself
belongs in the lever. Combine features for the same work and lever in one
link. The catalog check fails while any work has no links. Links of
`work-cooperative-tabletop-role-play` also go on
[its page](catalog/tabletop-session.md), which a test holds to the same levers.

## Check each change

Run `python3 catalog/check.py` from the repository root at every increment.
Report the counts of levers, works and links (`edges`). The deterministic
check validates structure and references offline. Review the sources by
hand for claim support and check every selection for coverage. Run
`python3 catalog/index.py` and `python3 manual/index.py`, commit the pages
they regenerate, then run `./build` for the complete suite.
