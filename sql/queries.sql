-- Logistics Performance Analytics
-- Delhivery dataset — 128,106 shipments
-- Run against data/logistics.db (SQLite)


-- overall delay summary
SELECT
    COUNT(*)                         AS total_trips,
    SUM(is_delayed)                  AS delayed_trips,
    ROUND(AVG(is_delayed) * 100, 1)  AS delay_rate_pct,
    ROUND(AVG(delay_ratio), 2)       AS avg_delay_ratio,
    ROUND(AVG(actual_time), 1)       AS avg_actual_mins,
    ROUND(AVG(osrm_time), 1)         AS avg_osrm_mins
FROM deliveries;


-- delay by route type
SELECT
    route_type,
    COUNT(*)                           AS total_trips,
    ROUND(AVG(is_delayed) * 100, 1)    AS delay_rate_pct,
    ROUND(AVG(delay_ratio), 2)         AS avg_delay_ratio
FROM deliveries
GROUP BY route_type
ORDER BY delay_rate_pct DESC;


-- top 10 worst source hubs
-- HAVING > 100 trips filters out hubs with too few records to be statistically meaningful
SELECT
    source_name,
    COUNT(*)                           AS total_trips,
    ROUND(AVG(is_delayed) * 100, 1)    AS delay_rate_pct,
    ROUND(AVG(delay_ratio), 2)         AS avg_delay_ratio
FROM deliveries
GROUP BY source_name
HAVING COUNT(*) > 100
ORDER BY delay_rate_pct DESC
LIMIT 10;


-- hub ranking with CTE + RANK() + CASE WHEN
-- classification thresholds are the 25th and 75th percentiles of hub delay rates
WITH hub_stats AS (
    SELECT
        source_name,
        COUNT(*)                           AS total_trips,
        ROUND(AVG(is_delayed) * 100, 1)    AS delay_rate_pct,
        ROUND(AVG(delay_ratio), 2)         AS avg_delay_ratio
    FROM deliveries
    GROUP BY source_name
    HAVING COUNT(*) > 100
)
SELECT
    source_name,
    total_trips,
    delay_rate_pct,
    avg_delay_ratio,
    RANK() OVER (ORDER BY delay_rate_pct DESC) AS delay_rank,
    CASE
        WHEN delay_rate_pct < 72.55 THEN 'Good'
        WHEN delay_rate_pct < 96.30 THEN 'Average'
        ELSE                              'Poor'
    END AS performance_class
FROM hub_stats
ORDER BY delay_rank;


-- delay rate by hour with hour-on-hour change using LAG()
WITH hourly AS (
    SELECT
        trip_hour,
        ROUND(AVG(is_delayed) * 100, 1) AS delay_rate_pct
    FROM deliveries
    GROUP BY trip_hour
)
SELECT
    trip_hour,
    delay_rate_pct,
    LAG(delay_rate_pct) OVER (ORDER BY trip_hour)                              AS prev_hour,
    ROUND(delay_rate_pct - LAG(delay_rate_pct) OVER (ORDER BY trip_hour), 1)  AS change_from_prev
FROM hourly
ORDER BY trip_hour;


-- delay by day of week
SELECT
    trip_day,
    COUNT(*)                           AS total_trips,
    ROUND(AVG(is_delayed) * 100, 1)    AS delay_rate_pct,
    ROUND(AVG(delay_ratio), 2)         AS avg_delay_ratio
FROM deliveries
GROUP BY trip_day
ORDER BY delay_rate_pct DESC;


-- top 10 worst source-destination routes
-- HAVING > 30 filters routes with too few trips for a reliable rate
SELECT
    source_name,
    destination_name,
    COUNT(*)                           AS total_trips,
    ROUND(AVG(is_delayed) * 100, 1)    AS delay_rate_pct,
    ROUND(AVG(delay_ratio), 2)         AS avg_delay_ratio
FROM deliveries
GROUP BY source_name, destination_name
HAVING COUNT(*) > 30
ORDER BY delay_rate_pct DESC
LIMIT 10;


-- FTL vs Carting — rank within route type using PARTITION BY
-- compares hubs against others in the same route category
WITH hub_route AS (
    SELECT
        source_name,
        route_type,
        COUNT(*)                           AS total_trips,
        ROUND(AVG(is_delayed) * 100, 1)    AS delay_rate_pct,
        ROUND(AVG(delay_ratio), 2)         AS avg_delay_ratio
    FROM deliveries
    GROUP BY source_name, route_type
    HAVING COUNT(*) > 50
)
SELECT
    source_name,
    route_type,
    total_trips,
    delay_rate_pct,
    avg_delay_ratio,
    RANK() OVER (PARTITION BY route_type ORDER BY delay_rate_pct DESC) AS rank_in_type
FROM hub_route
ORDER BY route_type, rank_in_type;


-- hub scoring base query
-- raw metrics used as input to the Python scoring system in notebook 1
SELECT
    source_name,
    route_type,
    COUNT(*)                           AS total_trips,
    ROUND(AVG(is_delayed) * 100, 1)    AS delay_rate_pct,
    ROUND(AVG(delay_ratio), 2)         AS avg_delay_ratio,
    ROUND(MIN(delay_ratio), 2)         AS best_trip_ratio,
    ROUND(MAX(delay_ratio), 2)         AS worst_trip_ratio
FROM deliveries
GROUP BY source_name, route_type
HAVING COUNT(*) > 100
ORDER BY delay_rate_pct DESC;
