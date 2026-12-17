# Task 5 — ordered delivery evidence

Job: `sarathi_logistics_delivery_pipeline` (`job_id=425655254813044`). All four runs succeeded; every task returned `SUCCESS`. The quality gate counts unreadable plus rejected events and excludes deduplicated duplicates.

## `operational_records.job_run_audit`

| Job run ID | Delivery | Raw events | Rejected | Unreadable | Quality result | Audit timestamp (UTC) |
|---|---:|---:|---:|---:|---|---|
| 1074592215262295 | 1 | 1102 | 3 | 1 | PASS (0.36% unreadable+rejected; threshold 2.00%) | 2026-12-17 11:15:16.874 |
| 44825584456063 | 2 | 1212 | 4 | 1 | PASS (0.41% unreadable+rejected; threshold 2.00%) | 2026-12-17 11:19:47.905 |
| 42724991814400 | 3 | 1157 | 16 | 1 | PASS (1.47% unreadable+rejected; threshold 2.00%) | 2026-12-17 11:22:50.980 |
| 135442500110492 | 3 | 1157 | 16 | 1 | PASS (1.47% unreadable+rejected; threshold 2.00%) | 2026-12-17 11:26:14.659 |

## `DESCRIBE HISTORY sarathi_pesl03.silver.shipment_events`

The final four runs created versions 16–19. Each operation was `CREATE OR REPLACE TABLE AS SELECT` and produced 3,430 rows.

| Delta version | Table timestamp (UTC) | Output rows |
|---:|---|---:|
| 16 | 2026-12-17 11:14:58.548 | 3430 |
| 17 | 2026-12-17 11:19:30.839 | 3430 |
| 18 | 2026-12-17 11:22:34.379 | 3430 |
| 19 | 2026-12-17 11:25:55.919 | 3430 |

The source files and ingestion checkpoints were preserved; no batch files or raw tables were deleted for this evidence sequence.