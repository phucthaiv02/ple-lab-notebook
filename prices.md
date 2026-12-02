# Prices (USD / 1M tokens)

## Dev models (personal API)

| model | input | cache read | output | source | checked |
|---|---|---|---|---|---|
| deepseek-flash (off-peak) | 0.15 | 0.003 | 0.60 | api-docs.deepseek.com | 2026-11-16 (verify) |
| deepseek-flash (peak) | 0.30 | 0.006 | 1.20 | api-docs.deepseek.com | 2026-11-16 (verify) |
| glm-5.3-flash | 0.15 | 0.03 | 0.50 | docs.z.ai | 2026-11-16 (verify) |

## Dev endpoint actually used (api-sf1-cdn.deploy.com), given by the user 2026-12-02

| model | input | cache read | output | source | checked |
|---|---|---|---|---|---|
| zai-org/glm-5.3-flash | 0.05 | 0.01 | 0.17 | user (provider price list) | 2026-12-02 |

Use this row, not the docs.z.ai one above, for `cost_usd` of runs on this endpoint.

## Official Stage 2 pricing (fixed for the whole competition)

USD / 1M tokens. Source: https://www.kaggle.com/competitions/physical-engineerings-last-exam/discussion/761530
(Kaggle Staff announcement, 2026-11-24). Use these for cost of any `google-cloud/<id>` model.

| model | input | output | cache read | note |
|---|---|---|---|---|
| gemini-4-carbon | 4.00 | 20.00 | 0.20 | |
| gemini-4-neon | 3.00 | 15.00 | 0.15 | |
| gemini-4-hydrogen | 1.50 | 7.50 | 0.075 | |
| gemini-4-argon | 4.00 | 20.00 | 0.20 | |
| gemini-3.8-flash | 1.50 | 7.50 | 0.15 | |
| gemini-3.1-pro-preview | 2.00 | 12.00 | 0.20 | above 200K prompt tokens: 4.00 in / 18.00 out / 0.40 cache |
| gemma-4-26b | 0.15 | 0.60 | 0.015 | |
| claude-opus-5-5 | 4.00 | 20.00 | 0.20 | |
| gpt-oss-120b | 0.09 | 0.36 | none | no cached-input price |
| glm-5.2 | 1.40 | 4.40 | 0.14 | |
| llama-4-maverick | 0.35 | 1.15 | none | no cached-input price |

Column order here is input / output / cache read (the announcement order); the dev table above is input / cache read / output.
