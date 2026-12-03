# Ablations

## A1: harness-side file tools   (2026-12-02)
- Hypothesis: reading PDF/DXF/IFC/xlsx with serve-side tools and checking deliverables gives the model more exact inputs
  and raises scores, possibly with fewer turns.
- Change: `run-1202-a` (main 68457834) -> `run-1202-b` (exp/tools 1fca6745) with `HARNESS_TOOLS=on`. One feature switch;
  `VISION=on` is set in both configs but only takes effect with the tools on.
- Model(s) / judge: zai-org/glm-5.3-flash, reasoning_effort=high, MAX_OUTPUT_TOKENS 65536; both tasks are `checks`, no judge used.
- Tasks: wind-diaphragm-shear, seismic-diaphragm-shear (same subset). One attempt each. Machine: e2-standard-8, one task at a time.
  The eval downloaded dataset commit 9ca4de831267 (latest), not the `tasks_revision` pinned in `dev_set.yaml`.
- Result: A=baseline-1202-0457 mean 0.180 -> B=tools-on-1202-0859 mean 0.210 (+0.030)
  - wind 0.156 -> 0.187; seismic 0.205 -> 0.234. Both `checks`.
  - Tokens in/cache/out: 121.2M/113.7M/0.92M -> 130.6M/122.2M/0.79M. Cost $1.67 -> $1.77. Time 237 -> 241 min (harness seconds).
  - Requests: 764 and 524 -> 838 and 550.
- Tool use in B (from the transcripts): pdf_text 31, check_deliverables 26, xlsx_dump 14, dxf_summary 4, ifc_check 1,
  inventory 1, view_page 1; bash is still the large majority (755 and 494 calls). Whether the endpoint actually read the
  one image was not checked.
- Noise note: n=1 per arm per task, two tasks of one discipline. The graders are programmatic, but the agent differs from
  run to run, so +0.03 may be noise.
- Verdict: **inconclusive**. Not merged. Repeat, and add tasks from other disciplines, before keeping it.
- Helps which models? Only GLM 5.3 Flash tried.

## Observation: effort and cost (both arms)
524-838 model requests and about 2 hours per task, with 54-77M input tokens each (93-95% cache reads), for scores of
0.16-0.23. The harness has no turn or time budget besides the 6 h limit. Candidate next ablations: turn/time budget,
lower REASONING_EFFORT, lower COMPACT_AT_TOKENS.
