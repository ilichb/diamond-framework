# Test evidence registry

This directory records **reproducible test evidence**, not process logs.

Each entry has:

- a question and a falsifiable claim;
- the exact test path and runner;
- a command that a third party can execute;
- observed output and cost where available;
- a commit that contains the test and runner;
- explicit limitations and a follow-up.

The machine-readable record is `TR-NNN.csv`; the narrative is `TR-NNN.md`.
`TR-001` is the first entry in this series. The series is intentionally separate
from `docs/audit/claim-registry.csv` (paper claims) and `docs/audit/índice local retirado`
(work sessions).
