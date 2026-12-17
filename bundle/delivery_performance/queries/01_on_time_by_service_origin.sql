SELECT
  s.normalized_service_level AS service_level,
  o.region AS origin_region,
  COUNT(*) AS delivered_shipments,
  SUM(s.is_on_time) AS on_time_deliveries,
  ROUND(100.0 * SUM(s.is_on_time) / COUNT(*), 2) AS on_time_delivery_rate_pct
FROM sarathi_pesl03.gold.fact_shipments AS s
JOIN sarathi_pesl03.gold.dim_hubs AS o
  ON s.origin_hub = o.hub_code
WHERE s.delivery_time IS NOT NULL
GROUP BY s.normalized_service_level, o.region
ORDER BY s.normalized_service_level, o.region