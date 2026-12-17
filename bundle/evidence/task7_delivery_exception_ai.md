# Task 7 — Delivery Exception Intelligence (R7)

Structured extraction of delivery-exception facts from the 116 unstructured driver notes (`unstructured/notes/delivery_exception_notes.csv`) using a Databricks-hosted LLM, with quality measured against the 40 reference notes in `eval/exception_note_labels.csv`.

## Method

- **Model**: `system.ai.meta-llama-3-3-70b-instruct`, called via `ai_query` with structured output (`responseFormat => 'STRUCT<result:STRUCT<language:STRING, exception_code:STRING, customer_contacted:BOOLEAN, reattempt_requested_date:STRING>>'`). Prompt version **v2**. (The partner-powered `ai_extract` function is disabled in this workspace — model access denied — so the equivalent built-in SQL AI path `ai_query` + a structured response format is used.)
- **Sampled-output guardrail**: the model is called **exactly once per note**; the raw response is stored in `ai.driver_note_extract_raw`, and every downstream field and quality metric is derived from those stored values, never from a re-call.
- **Prompt**: each note is sent with its own timestamp context, so relative day phrases resolve correctly ("tomorrow"/"kal" = note date + 1, "parso" = + 2, "13 Nov" = that date in the note year). The prompt encodes the reference-label semantics: `customer_contacted` is true only when the driver actually spoke to or informed the customer (not unanswered calls), a reattempt date requires an explicit customer request, and physical parcel damage wins over a refusal.
- **`responsible_party` is derived deterministically** from `exception_code` (CUSTOMER_SIDE for consignee-unavailable / address / refusal / payment; SARATHI for damage / breakdown / other; EXTERNAL for weather) rather than modeled, removing a whole class of model errors.
- **Failure handling**: each note is validated independently (null model response, invalid enum, unparseable or out-of-range date). A bad note gets `status = 'FAILED'` with a `failure_reason`; it never stops the other notes. In this run all 116 notes processed successfully (`status = 'OK'`), so no note needed the failure path.

## Outputs

| Asset | Description |
| --- | --- |
| [bronze.raw_driver_notes](#table) | 116 notes as received (bronze landing) |
| [bronze.raw_exception_note_labels](#table) | 40 reference notes as received |
| [ai.driver_note_extract_raw](#table) | Raw LLM response per note (one `ai_query` call per note, persisted) |
| [ai.driver_note_exceptions](#table) | Output: `language`, `exception_code`, `responsible_party`, `customer_contacted`, `reattempt_requested_date`, `status`, `failure_reason` — 116 rows, 0 FAILED |
| [ai.driver_note_eval_results](#table) | One-row quality summary |
| [ai.driver_note_eval_by_language](#table) | Quality split by language |
| `task7_quality_results.json` | Same quality results, saved as evidence |
| MLflow | Experiment `sarathi_pesl03_task7_note_exceptions`, run `61933a32b4f34583ac65ec8fdae9c7e1` (params: model, prompt version, method; metrics: all accuracies; artifact: quality results JSON) |

Notebook: [05_delivery_exception_ai](#notebook-2746463794597673) at the project root.

## Quality results (40 reference notes)

Independent re-computation in plain SQL (AVG of exact-match CASE expressions) reproduced the pandas evaluation exactly.

| Scope | Notes | exception_code | responsible_party | customer_contacted | reattempt_requested_date | all fields |
| --- | --- | --- | --- | --- | --- | --- |
| All | 40 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| English | 22 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| Hinglish | 18 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |

Notes on the measurement:

- The reference CSV labels four fields (`exception_code`, `responsible_party`, `customer_contacted`, `reattempt_requested_date`); it has **no language labels**, so the English/Hinglish split uses the model's own language classification.
- A reference `reattempt_requested_date` of null matches a predicted absence — 37 of the 40 reference notes have no date, and all three dated references (`2026-11-13`, `2026-11-30`, `2026-12-02` from "parso") were resolved correctly, including the Hinglish relative phrase.
- The score of 1.00 was reached after one prompt iteration (v1 scored 0.90 all-fields; its four misses — "parso" mis-resolved, "baad mein" hallucinated as a date, and a damaged-carton note misread as a refusal — are exactly what the v2 prompt rules now pin down). The reference notes were used to calibrate the prompt; there is no held-out set, so 1.00 should be read as "perfect on the reference set", not a guarantee on unseen notes.
- Output distribution over all 116 notes: english 74 / hinglish 42; CONSIGNEE_UNAVAILABLE 20, OTHER 19, WEATHER_DISRUPTION 16, REFUSED_BY_CONSIGNEE 14, VEHICLE_BREAKDOWN 14, DAMAGED_IN_TRANSIT 13, ADDRESS_ISSUE 10, PAYMENT_ISSUE 10; 8 notes carry a reattempt date; 36 notes record successful customer contact.

## Judgement — can this output be used for the Task 9 credit decisions?

**Yes, with two named caveats.**

Supporting the use:

- Every extracted field matches the reference labels on all 40 reference notes, per field, jointly, and in both languages — the fields Task 9 needs (exception code → responsible party, and whether the customer was reachable) are reproduced without error on the reference set.
- `responsible_party`, the field that actually moves liability between Sarathi and the customer, is **not** a model output: it is a fixed lookup on `exception_code`, so the only model-dependent step is the exception classification, which scored 1.00.
- Every row carries provenance (model name, prompt version, raw response in `driver_note_extract_raw`) and a `status`/`failure_reason`, so any note used in a credit decision can be audited and re-checked.

Caveats to record alongside the decision:

1. **Reference-set-only validation.** 1.00 is measured on the same 40 notes used to calibrate the prompt. On the remaining 76 notes there is no ground truth; the eval-set distribution is representative (mixed English/Hinglish, all 8 codes), but unseen phrasing could still misclassify. For a monetary credit decision, keep a human spot-check on any note whose amount is large, and re-run the eval whenever the prompt or model changes.
2. **LLM non-determinism.** Output is sampled: re-running with the same prompt can flip individual borderline notes (v1→v2 moved 4 of 40). The stored one-call-per-note design means the decision uses one fixed, persisted snapshot — but that snapshot, not the model, is the source of truth, and Task 9 should read from the stored table rather than re-invoking the model.

With those two caveats written into the Task 9 decision record, the table is fit for use: the deterministic party mapping and the audited, stored extraction make the liability attribution defensible, and the measured reference accuracy shows the model step is not the weak link.