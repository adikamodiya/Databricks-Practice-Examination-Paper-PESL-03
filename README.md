# Sarathi Logistics – Databricks Practice Examination (Paper PE-SL-03)

Unity Catalog medallion pipeline for the Sarathi Logistics case study.

## Parameters

| Parameter | Value | Notes |
| --- | --- | --- |
| Catalog | `sarathi_pesl03` (set as a **parameter**, never hardcoded) | Change via widget / job parameter |
| Reference date | `2026-11-30 23:59:59 IST` | Passed as a parameter to all "as at" calculations |
| Event delivery number | 1 / 2 / 3 | Job parameter for incremental event loading |

## Architecture

| Layer (schema) | Medallion role | Contents |
| --- | --- | --- |
| `landing` (volume) | — | Dataset exactly as supplied |
| `raw` | Bronze | 9 as-received tables + `source_file` + `loaded_at` |
| `trusted` | Silver | Validated shipments, events, status, driver SCD2 dim |
| `business` | Gold | Star schema (2 facts, 5 dims), freight, KPIs, invoice reconciliation |
| `operational_records` | Audit | Ingestion log, quarantine, driver change log, job run audit |
| `ai` | Gold (AI) | Notes extraction, contract QA, credit claims (later tasks) |

## Repository layout

```
00_setup_and_config        Catalog/schema/volume creation, parameters
01_landing_ingestion       Task 1: raw ingestion + ingestion log (evidence in outputs)
02_trusted_shipments_events Task 2: trusted layer + quarantine + reconciliation
03_driver_history          Task 3: driver SCD2 dimension
04_freight_and_billing     Task 4: freight, KPIs, invoice reconciliation
05_delivery_exception_ai   Task 7: driver-note exception extraction, quality eval, MLflow
07_contract_knowledge_base Task 8: contract RAG, terms audit, 20-question eval, MLflow
bundle/                    Task 5: Declarative Automation Bundle job
data/                      sarathi_logistics_dataset.zip
```

## Models used (AI tasks)

- **Task 7 (delivery exception intelligence)**: `system.ai.meta-llama-3-3-70b-instruct`, invoked from SQL with `ai_query` structured output (one call per note, response stored in `ai.driver_note_extract_raw`). The partner-powered `ai_extract` function is disabled in this workspace, so the built-in `ai_query` path is used instead. Quality against the 40 reference notes and the Task 9 suitability judgement are recorded in `bundle/evidence/task7_delivery_exception_ai.md`.
- **Task 8 (contract knowledge base)**: the same model powers clause-grounded contract answers through `ai_query` and a managed Delta Sync Vector Search index. The 20-question evaluation, seven-contract terms audit, and trigger/sync limitation are recorded in `bundle/evidence/task8_contract_knowledge_base.md` and `task8_contract_knowledge_base_results.json`.

## Running

Run notebooks 00 → 04 in order (00 creates the catalog/schemas/volume from the
`catalog` widget). The Task 5 bundle job runs ingestion → trusted → driver
history → business with a data-quality gate (unreadable + rejected events ≤ 2%).
