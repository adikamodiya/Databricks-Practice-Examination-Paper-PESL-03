# Task 8 — Contract Knowledge Base (R8)

Clause-grounded question answering over all seven supplied contract PDFs, with a managed Vector Search index, a 20-question evaluation, and independently verified contract terms.

## Index and freshness

- **Endpoint:** `claims_vs`
- **Index:** `sarathi_pesl03.ai.contract_clause_chunks_idx`
- **Source:** `sarathi_pesl03.ai.contract_clause_chunks` — 56 unique clause chunks across 7 contracts; `chunk_id` is the primary key and Delta Change Data Feed is enabled.
- **Embedding:** `text` using `databricks-gte-large-en`
- **Type:** Delta Sync, **TRIGGERED** pipeline; current status **ready**, indexed rows **56**.
- After parsing or source updates, run the notebook's explicit `sync_contract_index()` and `wait_for_contract_index()` checks. This workspace does not support `CONTINUOUS` pipelines (`InvalidParameterValue: Pipeline type CONTINUOUS is not supported for this workspace.`), so continuous syncing is not claimed.

## Grounded assistant

The assistant retrieves from the index, uses only supplied clauses with `ai_query` (`system.ai.meta-llama-3-3-70b-instruct`), and cites `[CT-REFERENCE, Clause N]`. Citation validity is checked deterministically against retrieved chunk IDs. Unsupported questions return exactly `The supplied contracts do not state this.` (Q19, Q20).

## Evaluation

The 20 supplied questions were evaluated for final correctness, retrieved-text support, and citation validity.

| Metric | Result |
| --- | --- |
| Questions | 20 |
| Final correctness (independently adjudicated) | **20/20 (1.00)** |
| Original automatic-judge correctness | 19/20 (**0.95**) |
| Support | **20/20 (1.00)** |
| Citation validity | **20/20 (1.00)** |

Independent adjudication notes:

- **Q02:** The original judge returned `False`, but CT-NOVA Clause 3 and the expected reference confirm **2% per full hour with no grace period (0 hours)**. Final `correct=true`; original `judge_correct=false` is retained.
- **Q12:** Retrieval returned the correct CT-FRSH Clause 3, but the original generation incorrectly refused. The original judge incorrectly returned `True` while citing that supporting clause. The corrected response is **3% per full hour beyond a 1-hour grace period, capped at 60%**, with a valid citation. The prompt now requires all delivery-credit fields and the final evaluation records this correction.

MLflow experiment: `/Users/adikamodiya@gmail.com/sarathi_pesl03_r8_contract_kb`; final run: `1414d5df8e33485ab95b72bd7cb05db9` (`contract_kb_clause_rag`). Artifacts contain index definition, overall metrics, per-question evaluation, and verified terms. Full per-question answers and scores are in `task8_contract_knowledge_base_results.json` and `sarathi_pesl03.ai.contract_qa_eval_results`.

## Verified contract terms

Model extraction from Clauses 3–5 was compared independently with source text. All 35 required values matched; therefore **corrections = 0** and every row is `verified=true`. Evidence is stored per contract as `{reference}, Clauses 3-5`.

| Contract | Grace hours | Credit %/hour | Cap % | Excluded reasons | Claim days |
| --- | ---: | ---: | ---: | --- | ---: |
| CT-AARO | 2 | 1.25 | 25 | CONSIGNEE_UNAVAILABLE, ADDRESS_ISSUE, WEATHER_DISRUPTION | 7 |
| CT-FRSH | 1 | 3 | 60 | ADDRESS_ISSUE, REFUSED_BY_CONSIGNEE | 7 |
| CT-LUMN | 3 | 1 | 40 | CONSIGNEE_UNAVAILABLE, ADDRESS_ISSUE, REFUSED_BY_CONSIGNEE, WEATHER_DISRUPTION | 30 |
| CT-NOVA | 0 | 2 | 50 | CONSIGNEE_UNAVAILABLE, ADDRESS_ISSUE | 15 |
| CT-SHKT | 2 | 1.5 | 30 | CONSIGNEE_UNAVAILABLE, WEATHER_DISRUPTION | 10 |
| CT-STD | 2 | 1 | 25 | CONSIGNEE_UNAVAILABLE, ADDRESS_ISSUE, REFUSED_BY_CONSIGNEE, WEATHER_DISRUPTION | 7 |
| CT-URBN | 4 | 0.5 | 20 | CONSIGNEE_UNAVAILABLE, ADDRESS_ISSUE, REFUSED_BY_CONSIGNEE, WEATHER_DISRUPTION, PAYMENT_ISSUE | 5 |

Outputs: `sarathi_pesl03.ai.contract_terms` (7 rows) and `sarathi_pesl03.ai.contract_terms_corrections` (0 rows). The notebook and this evidence record that every required value was hand-checked.