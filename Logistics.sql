-- SQLite 3 | Kaggle Logistics Operations Database
-- Import CSVs under their file stems. Boolean fields use integers 1 and 0.
-- base
CREATE TEMP VIEW clean AS
SELECT *, substr(scheduled_datetime,1,7) AS month,
  CASE WHEN detention_minutes=0 THEN 0
       WHEN detention_minutes<=60 THEN 1
       WHEN detention_minutes<=120 THEN 2 ELSE 3 END AS bucket
FROM delivery_events
WHERE scheduled_datetime >= '2022-01-01'
  AND actual_datetime >= '2022-01-01'
  AND scheduled_datetime < '2025-01-01'
  AND actual_datetime < '2025-01-01';

-- audit
SELECT count(*) AS raw_events,
  count(*) - (SELECT count(*) FROM clean) AS excluded
FROM delivery_events;

-- trip
SELECT count(*) AS trips,
  sum(driver_id IS NULL OR truck_id IS NULL OR trailer_id IS NULL) AS missing_ids,
  sum(idle_time_hours > actual_duration_hours) AS capped,
  sum(min(idle_time_hours, actual_duration_hours)) AS corrected_idle
FROM trips;

-- fuel
SELECT count(*) AS purchases,
  sum(purchase_date > '2025-01-01 00:00:00') AS outside_window,
  sum(driver_id IS NULL AND purchase_date <= '2025-01-01 00:00:00') AS unassigned
FROM fuel_purchases;

-- flags
SELECT (SELECT count(*) FROM loads WHERE weight_lbs>44000),
 (SELECT count(*) FROM drivers WHERE termination_date IS NULL);

-- events
SELECT event_type, count(*) AS events, sum(on_time_flag) AS punctual,
  round(100.0*avg(on_time_flag),2) AS rate,
  round(avg(CASE WHEN on_time_flag=0 THEN
    (julianday(actual_datetime)-julianday(scheduled_datetime))*1440 END),1) AS late_min
FROM clean GROUP BY event_type ORDER BY event_type DESC;

-- wait
SELECT bucket, count(*) AS events,
  round(100*avg(on_time_flag),2) AS on_time_pct,
  sum(detention_minutes) AS minutes
FROM clean GROUP BY bucket ORDER BY bucket;

-- months
SELECT month, round(100*avg(on_time_flag),2) AS rate,
  round(avg(detention_minutes),2) AS wait_min
FROM clean GROUP BY month ORDER BY month;

-- sites
SELECT e.facility_id, f.city, f.state, count(*) AS events,
  round(sum(e.detention_minutes)/60.0,1) AS hours,
  round(avg(e.detention_minutes),2) AS wait_min,
  round(100*avg(e.on_time_flag),2) AS rate
FROM clean e JOIN facilities f USING(facility_id)
GROUP BY e.facility_id ORDER BY hours DESC;

-- pair
WITH paired AS (
 SELECT trip_id,
  max(CASE WHEN event_type='Pickup' THEN on_time_flag END) AS pickup_ok,
  max(CASE WHEN event_type='Delivery' THEN on_time_flag END) AS delivery_ok
 FROM clean GROUP BY trip_id
 HAVING count(*)=2 AND count(DISTINCT event_type)=2
)
SELECT pickup_ok, count(*), round(100*avg(delivery_ok),2)
FROM paired GROUP BY pickup_ok ORDER BY pickup_ok DESC;

-- truck
SELECT truck_id, round(sum(downtime_hours),1), round(sum(total_cost),2)
FROM maintenance_records GROUP BY truck_id ORDER BY truck_id;

-- types
SELECT maintenance_type, round(sum(downtime_hours),1), round(sum(total_cost),2)
FROM maintenance_records GROUP BY maintenance_type ORDER BY 2 DESC;

-- safety
SELECT incident_type, count(*), round(sum(claim_amount),2),
 round(100*avg(preventable_flag),1)
FROM safety_incidents GROUP BY incident_type ORDER BY 3 DESC;

-- driver
SELECT driver_id, round(sum(claim_amount),2) AS claims
FROM safety_incidents WHERE driver_id IS NOT NULL
GROUP BY driver_id ORDER BY claims DESC LIMIT 10;

-- total
SELECT count(*), sum(on_time_flag), sum(detention_minutes)/60.0,
 round(avg(CASE WHEN on_time_flag=0 THEN
  (julianday(actual_datetime)-julianday(scheduled_datetime))*1440 END),1)
FROM clean;