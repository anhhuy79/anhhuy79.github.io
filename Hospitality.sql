-- SQLite | Import hotel_bookings.csv as hotel_bookings. Preserve all rows.
-- base
CREATE TEMP VIEW bookings AS
SELECT *, arrival_date_year || '-' ||
 printf('%02d', (instr('JanFebMarAprMayJunJulAugSepOctNovDec',
 substr(arrival_date_month,1,3))+2)/3) AS ym,
 CASE WHEN lead_time <= 7 THEN 1 WHEN lead_time <= 30 THEN 2
 WHEN lead_time <= 90 THEN 3 WHEN lead_time <= 180 THEN 4 ELSE 5 END AS band,
 CASE WHEN previous_bookings_not_canceled > 0
 THEN 'Prior kept' WHEN previous_cancellations > 0
 THEN 'Prior cancel' ELSE 'No history' END AS history
FROM hotel_bookings;

-- audit
SELECT reservation_status,is_canceled,count(*) FROM bookings
GROUP BY 1,2;

-- total
SELECT hotel,count(*),sum(is_canceled),
 sum(country='PRT'), sum(stays_in_week_nights+stays_in_weekend_nights BETWEEN 1 AND 10)
FROM bookings GROUP BY hotel;

-- monthly
SELECT hotel,ym,count(*) AS n,
 sum(is_canceled) AS lost,
 sum(reservation_status='Check-Out') AS kept
FROM bookings GROUP BY hotel,ym ORDER BY 1,2;

-- segment
SELECT hotel,market_segment,count(*) AS n,
 sum(is_canceled) AS lost,
 sum(reservation_status='Check-Out') AS kept
FROM bookings GROUP BY hotel,market_segment ORDER BY 1,2;

-- lead
SELECT hotel,band,count(*) AS n,
 sum(is_canceled) AS lost,
 sum(reservation_status='Check-Out') AS kept
FROM bookings GROUP BY hotel,band ORDER BY 1,2;

-- history
SELECT hotel,history,count(*) AS n,
 sum(is_canceled) AS lost,
 sum(reservation_status='Check-Out') AS kept
FROM bookings GROUP BY hotel,history ORDER BY 1,2;

-- deposit
SELECT hotel,deposit_type,count(*) AS n,
 sum(is_canceled) AS lost,
 sum(reservation_status='Check-Out') AS kept
FROM bookings GROUP BY hotel,deposit_type ORDER BY 1,2;

-- country
SELECT hotel,country,count(*) AS n,
 sum(is_canceled) AS lost,
 sum(reservation_status='Check-Out') AS kept
FROM bookings GROUP BY hotel,country ORDER BY 1,2;