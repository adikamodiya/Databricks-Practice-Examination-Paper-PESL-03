import argparse
from pyspark.sql import functions as F

# One idempotent audit row per job run; retries share the parent run ID.
parser = argparse.ArgumentParser()
parser.add_argument("--catalog", required=True)
parser.add_argument("--delivery-number", type=int, required=True)
parser.add_argument("--reference-date", required=True)
parser.add_argument("--job-run-id", required=True)
args = parser.parse_args()
catalog = args.catalog
if not catalog.replace("_", "").isalnum():
    raise ValueError("Invalid catalog name")
delivery_no = args.delivery_number
if delivery_no not in (1, 2, 3):
    raise ValueError("delivery_number must be 1, 2, or 3")

spark.sql(f"USE CATALOG {catalog}")

raw_events = spark.table("bronze.raw_shipment_events").filter(F.col("delivery_no") == delivery_no)
raw_count = raw_events.count()

# Quarantine rows carry no delivery column; the batch source file joins them to this delivery.
delivery_files = [r.source_file for r in raw_events.select("source_file").distinct().collect()]
quarantine = spark.table("operational_records.quarantine_events")
if delivery_files:
    quarantine = quarantine.filter(F.col("source_file").isin(delivery_files))
else:
    quarantine = quarantine.filter(F.lit(False))

quarantine_count = quarantine.count()
unreadable_count = quarantine.filter(F.upper(F.col("reason")) == "UNREADABLE").count()
# Duplicates are deduplicated, not rejected: the gate uses unreadable + rejected only.
rejected_count = quarantine.filter(
    ~F.upper(F.col("reason")).isin("UNREADABLE", "DUPLICATE")
).count()
quality_pct = 100.0 * (unreadable_count + rejected_count) / raw_count if raw_count else float("nan")
passed = raw_count > 0 and (unreadable_count + rejected_count) <= raw_count * 0.02
quality_check = f"{'PASS' if passed else 'FAIL'} ({quality_pct:.2f}% unreadable+rejected; threshold 2.00%)"

# Retry attempts share the parent job-run ID, so retries do not duplicate audit rows.
run_id = args.job_run_id
spark.sql(f"""
  INSERT INTO {catalog}.operational_records.job_run_audit
    (run_id, delivery_no, catalog, rows_raw_events, rows_rejected, rows_unreadable, quality_check, run_timestamp)
  SELECT '{run_id}', {delivery_no}, '{catalog}', {raw_count}, {rejected_count}, {unreadable_count}, '{quality_check}', current_timestamp()
  WHERE NOT EXISTS (
    SELECT 1 FROM {catalog}.operational_records.job_run_audit
    WHERE run_id = '{run_id}'
  )
""")

print(quality_check)
print(f"Audit run_id={run_id}; raw={raw_count}; rejected={rejected_count}; unreadable={unreadable_count}")

if raw_count == 0:
    raise RuntimeError(f"Delivery {delivery_no} has no raw events; quality check cannot pass")
if not passed:
    raise RuntimeError(f"Quality gate failed for delivery {delivery_no}: {quality_check}; downstream tasks stopped")
