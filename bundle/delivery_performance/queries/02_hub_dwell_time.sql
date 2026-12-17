WITH ordered_events AS (
  SELECT
    shipment_id,
    hub_code,
    event_ts,
    UPPER(event_type) AS event_type,
    LEAD(UPPER(event_type)) OVER (
      PARTITION BY shipment_id, hub_code ORDER BY event_ts, event_id
    ) AS next_event_type,
    LEAD(event_ts) OVER (
      PARTITION BY shipment_id, hub_code ORDER BY event_ts, event_id
    ) AS next_event_ts
  FROM sarathi_pesl03.gold.fact_tracking_events
),
dwell_pairs AS (
  SELECT
    shipment_id,
    hub_code,
    event_ts AS arrived_at,
    next_event_ts AS departed_at,
    (unix_timestamp(next_event_ts) - unix_timestamp(event_ts)) / 3600.0 AS dwell_hours
  FROM ordered_events
  WHERE event_type = 'ARRIVED_HUB'
    AND next_event_type = 'DEPARTED_HUB'
    AND next_event_ts > event_ts
)
SELECT
  h.hub_code,
  h.hub_name,
  COUNT(*) AS dwell_pairs,
  ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY d.dwell_hours), 2) AS median_dwell_hours,
  ROUND(PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY d.dwell_hours), 2) AS p90_dwell_hours
FROM dwell_pairs AS d
JOIN sarathi_pesl03.gold.dim_hubs AS h
  ON d.hub_code = h.hub_code
GROUP BY h.hub_code, h.hub_name
ORDER BY h.hub_code