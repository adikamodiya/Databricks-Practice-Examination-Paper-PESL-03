WITH pair_rates AS (
  SELECT
    o.region AS origin_region,
    d.region AS destination_region,
    COUNT(*) AS delivered_shipments,
    SUM(s.is_late) AS late_deliveries,
    ROUND(100.0 * SUM(s.is_late) / COUNT(*), 2) AS late_delivery_rate_pct
  FROM sarathi_pesl03.gold.fact_shipments AS s
  JOIN sarathi_pesl03.gold.dim_hubs AS o
    ON s.origin_hub = o.hub_code
  JOIN sarathi_pesl03.gold.dim_hubs AS d
    ON s.dest_hub = d.hub_code
  WHERE s.delivery_time IS NOT NULL
  GROUP BY o.region, d.region
)
SELECT
  *,
  DENSE_RANK() OVER (ORDER BY late_delivery_rate_pct DESC) AS late_rate_rank
FROM pair_rates
ORDER BY late_rate_rank, origin_region, destination_region