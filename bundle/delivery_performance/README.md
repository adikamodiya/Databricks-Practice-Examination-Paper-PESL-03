# Task 6 — Delivery Performance Analysis

All queries use the Task 4 business model in `sarathi_pesl03.gold`: 497 trusted shipments, of which 461 were delivered. A shipment counts as delivered when `delivery_time IS NOT NULL`; on-time and late rates use the `is_on_time` / `is_late` flags from `fact_shipments`.

## Files

| Path | Purpose |
| --- | --- |
| `queries/01_on_time_by_service_origin.sql` | Q1: on-time rate and delivered count by service level and origin region |
| `queries/02_hub_dwell_time.sql` | Q2: median and 90th-percentile hub dwell hours between arrival and next departure at the same hub |
| `queries/03_late_delivery_region_pairs.sql` | Q3: late-delivery rate by origin/destination region with dense rank from highest rate |
| `queries/04_weekly_on_time_trend.sql` | Q4: weekly (Mon–Sun) delivered shipments, on-time rate, and week-over-week change in percentage points |
| `results/*.json` | Executed results for the four queries above |
| `delivery_performance.lvdash.json` | AI/BI dashboard **Sarathi Delivery Performance** |

## Dashboard

`delivery_performance.lvdash.json` shows the weekly on-time trend, late-delivery rate by region pair, hub dwell time, and billing reconciliation by category. Global filters on the **Global Filters** page filter service level and origin region across all four widgets.

The hub-dwell query normalizes tracking event types to upper case before matching `ARRIVED_HUB` → `DEPARTED_HUB`; 374 arrival/departure pairs exist across BLR, DEL and MUM.

## Verification evidence

- All four dashboard widgets returned **SUCCESS** in a draft query-result check: weekly on-time trend (5 weeks), late-delivery region pairs (14 rows), hub dwell (3 hubs), billing reconciliation (6 categories).
- Global filters were tested with **Service Level = Express** and **Origin Region = West**: all four widgets re-filtered correctly (region pairs reduced to 4 West-origin rows; hub pairs reduced to 12/19/9; billing reduced to 3 categories).
- Dashboard query totals cross-check the repository results: 461 delivered shipments, 290 on-time, 171 late; dwell medians 5.00 / 6.10 / 5.30 h for BLR / DEL / MUM.
- A rendered-page screenshot of the dashboard was captured with no visible errors. `dashboard_screenshot.png` (optional, captured from the dashboard editor) can be added to this folder as visual evidence.
