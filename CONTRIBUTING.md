# Contributing to Common Human Levers

Start with the [catalog schema](catalog/README.md) for file formats and
required fields. Keep the map independent of personal histories and play logs.

## Describe one response at a time

Search [names and aliases](catalog/levers.jsonl) across families first.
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
`sources`. The schema accepts `uncited` as a gap marker. It supplies no
evidence for a claim.

- In `mechanism`, identify the cue and the experience. Say what people
  reported, what was measured and under which conditions. Keep uncertain
  experiences with explicit caveats. Identify disputes and missing evidence.
- In `cause`, explain why the cue might work. Separate the immediate
  explanation from the evolutionary origin. For new entries use `status`
  for the evolutionary explanation. Use `known` for an established origin,
  `hypothesised` for a specific proposal supported by a citation, and
  `unknown` when the origin is unresolved. State what remains unknown in
  `cause` and flag competing explanations. Evidence of a present-day
  benefit alone cannot establish how the response evolved.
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
| `how` and `source` | The methods document identical movement cards and a verbal cue to switch. The comparison group had different cards. Matching gestures on cue makes coordination visible, which may help dancers feel closer. |
| `mechanism` | Dancers doing the same moves reported a larger increase in bonding with fellow dancers. The study found no comparable benefit for absent classmates. |
| `cause` and `status` | The seed’s `hypothesised` refers to a possible blurring of self and partner. The discussion questions whether that account extends to large groups. The evolutionary origin is **unknown**, the status to record for that question. |
| `application` | Try a shared sequence with partners in view, then compare separate sequences on the same beat. This is a proposed design test. |

## Select and link examples

For each sample record the date, public ranking URLs, categories, N,
popularity and rating metrics, and tie rules. In each category take the
union of the top N by popularity and the top N by rating. Document which
rankings were unavailable and why. Keep every rank and selection reason
even when the same work qualifies under several categories or metrics.
Use one work ID across those selections.

For every selected game, media work or activity, add a link for each
supported lever. In `source`, cite evidence for the specific feature.
In `how`, describe what can be observed, then explain how it could evoke
the response. Label inferred effects and cite the evidence for the response
in the lever. Combine features for the same work and lever in one link.

## Check each change

Run `python3 catalog/check.py` from the repository root at every increment.
Report the counts of levers, works and links (`edges`). The deterministic
check validates structure and references offline. Review the sources by
hand for claim support and check every selection for coverage. Run
`./build` for the complete suite.
