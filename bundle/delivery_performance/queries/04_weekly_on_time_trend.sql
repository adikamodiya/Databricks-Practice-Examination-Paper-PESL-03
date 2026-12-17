WITH weekly AS (
  SELECT
    DATE_TRUNC('WEEK', s.booking_date) AS booking_week_start,
    COUNT(*) AS delivered_shipments,
    SUM(s.is_on_time) AS on_time_deliveries,
    ROUND(100.0 * SUM(s.is_on_time) / COUNT(*), 2) AS on_time_delivery_rate_pct
  FROM sarathi_pesl03.gold.fact_shipments AS s
  WHERE s.delivery_time IS NOT NULL
  GROUP BY DATE_TRUNC('WEEK', s.booking_date)
)
SELECT
  booking_week_start,
  delivered_shipments,
  on_time_deliveries,
  on_time_delivery_rate_pct,
  ROUND(
    on_time_delivery_rate_pct
      - LAG(on_time_delivery_rate_pct) OVER (ORDER BY booking_week_start),
    2
  ) AS on_time_rate_change_pp
FROM weekly
ORDER BY booking_week_start