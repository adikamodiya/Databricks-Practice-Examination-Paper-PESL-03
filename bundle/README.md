# Task 5 — Delivery Automation

The development bundle deploys the `sarathi_logistics_delivery_pipeline` job. It accepts `catalog`, `reference_date`, and `delivery_number`, then runs ingestion → trusted events → quality/audit → driver history → freight/billing. Notebook tasks retry twice with a 30-second interval and 30-minute timeout. The quality task is intentionally non-retryable so one quality decision is audited per job attempt; downstream tasks stop when the unreadable-plus-rejected share exceeds 2%.

## Monitoring runs

1. Add only the requested event file under the dataset's `events/` directory.
2. Set `delivery_number` to that delivery and start the job.
3. After deliveries 1, 2, and 3 succeed in order, run delivery 3 once more.
4. Inspect `operational_records.job_run_audit` for the four ordered audit rows.
5. Inspect `DESCRIBE HISTORY sarathi_pesl03.silver.shipment_events` for the trusted-table history across those runs.

The gate excludes duplicates because they are deduplicated rather than rejected. Final ordered runs passed with delivery 1: 0.36%, delivery 2: 0.41%, delivery 3: 1.47%, and repeated delivery 3: 1.47%. Evidence is recorded in `evidence/task5_run_evidence.md`.

Task 7 (delivery exception intelligence, notebook `05_delivery_exception_ai` at the project root) writes its output tables to the `ai` schema. Its quality results and the Task 9 suitability judgement are recorded in `evidence/task7_delivery_exception_ai.md` and `evidence/task7_quality_results.json`.