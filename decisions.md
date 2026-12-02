# Decisions

- 2026-11-16: dev model = DeepSeek V4.1 Flash (openai-compatible/deepseek-flash); judge = same model (eval option 3).
- 2026-11-16: seeded harness from ple/sample_submissions/custom-openai (Apache-2.0); LICENSE = Apache-2.0.
- Known conflict: repo docs/rules.md vs Kaggle staff on artifacts/ model; following Kaggle.

## 2026-12-02

- **Dev model changed (user):** `openai-compatible/zai-org/glm-5.3-flash` at `https://api-sf1-cdn.deploy.com/api/v1`
  (replaces DeepSeek). The endpoint takes `max_tokens` up to 16384, so `MAX_OUTPUT_TOKENS: "16384"` is set in
  `submission.yaml` env on `exp/tools` (serve.py default is 32000). The judge falls back to the same model unless
  `JUDGE_*` is set. Open: context window of this endpoint (COMPACT_AT_TOKENS is still 150000), whether it accepts
  `reasoning_effort` (serve.py drops it if refused), and whether it accepts images (VISION stays off).
  `main` still points at DeepSeek until the user decides; a baseline must use the same model as the comparison run.

- **(a) artifacts/ model.** Kaggle Staff confirmed again (https://www.kaggle.com/competitions/physical-engineerings-last-exam/discussion/761330)
  that `artifacts/` may be generated with a cheap or local model, then `model_api` changed before submitting. The Writeup must
  state this clearly (which model and judge produced `artifacts/`). Staff will NOT help fix a harness that fails on the Stage 2
  model, so we must test it ourselves on a `google-cloud/<id>` model before submitting.
- **(b) Where things run.** Every run (unit tests, `kit check`, eval) happens on the VM via `ple-lab-notebook/vm/`.
  The laptop is used only to edit code and for git.
- **(c) Untested work from the 2026-12-02 session.** Everything below was written on the laptop and has NOT been executed
  (no syntax check, no tests, no `kit check`, no eval). Treat it as unverified until a VM run passes:
  - `ple-harness` branch `exp/tools`: harness-side tools (inventory, pdf_text, view_page, dxf_summary, ifc_check, xlsx_dump,
    check_deliverables), their wiring in `serve.py` behind `HARNESS_TOOLS`, `requirements.txt`, and `harness_tests/`.
  - `ple-lab-notebook/vm/*.sh` scripts and `vm/README.md`.
  - Library calls marked `# VERIFY ON VM:` in the code.
  - Doc-only edits (prices.md, this file, skill text) need no run.

### Licenses of tool dependencies (checked on the web, not installed)

Looked up on the web on 2026-12-02 (PyPI pages, Snyk, a CERN PyPI mirror), not installed. Search snippets did not always
show the license field itself, so confirm each on the VM with `uv pip show <pkg>` before the final submission.
Versions in `requirements.txt` are ranges because the latest releases could not be confirmed from here.

| library | purpose | license | compatible with an Apache-2.0 entry |
|---|---|---|---|
| pypdfium2 | PDF text and page render | Apache-2.0 OR BSD-3-Clause; bundled PDFium is BSD-3 (+ third-party notices in the wheel) | yes |
| Pillow | PNG encode, resize | MIT-CMU (HPND-style, permissive) for recent releases; older ones HPND | yes |
| ezdxf | DXF parsing | MIT | yes |
| openpyxl | xlsx values and formulas | MIT | yes |
| ifcopenshell | IFC parsing | LGPL (PyPI sources disagree: LGPL-3.0-or-later vs LGPL-2.1/GPL-2.0+) | **no (copyleft): not used.** |

- 2026-12-02: `ifc_check` is therefore a stdlib-only STEP parser (header/footer, schema, entity counts, duplicate GlobalIds,
  undefined references). It does NOT check geometry or clashes, which ifcopenshell would allow. If clash checks turn out
  to matter, decide separately whether an LGPL dependency (dynamic, from PyPI, not vendored) is acceptable for the entry.
- All five libraries are only imported inside the tool functions, and `HARNESS_TOOLS` defaults to off, so the baseline
  does not touch them.
