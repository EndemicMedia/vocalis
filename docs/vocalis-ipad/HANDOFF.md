# Open defects

Order of work and current status: `16-production-plan.md` (status block in section 3.6a). Ticket
status: `tickets/state.json`. Human gates: `14-human-gates.md`. Older history of this file is in git.

The items below were recorded on 2026-12-23 and 24 and have not been re-checked since.

1. Guardrail fixtures that are faithful paraphrases but rejected are marked as known issues in
   `GuardrailFixtureTests` until the faithfulness judge is measured; golden candidates also show
   false positives. Do not fix them with open word lists; adversarial cases must stay rejected.
2. Retention was 78.0% against 90%; the metric needs an owner decision. Candidates below the
   threshold are dropped with no retry (for example "water pls").
3. The parser caps candidates before guardrails and ranking, so a valid later one can be lost.
4. The parser reads only the first quoted `"candidates"` key; the ranker treats "Is it cold?" and
   "It is cold." as duplicates and orders by dissimilarity; the normalizer splits zero-width-joiner
   emoji.
5. A sentence-initial name spelled like a common opener can pass the lost-name check.
6. The `pk_` pollinations.ai key is gone from the tree but stays in git history (publishable client
   key; deleting it in the provider account is optional).
7. 3 `AtomicDataStore` test issues on Linux only.
8. Awaiting owner: the median-of-three cold-launch budget and the weaker macOS file-protection check.
