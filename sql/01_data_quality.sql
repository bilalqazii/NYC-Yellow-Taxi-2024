
CREATE OR REPLACE TEMP VIEW yellow_2024 AS
SELECT *
FROM read_parquet(
    'Data/raw/Yellow24/*.parquet',
    union_by_name = true
);

-- ============================================================
-- 1. DATASET OVERVIEW
-- ============================================================



SELECT
    COUNT(*) AS total_trips
FROM yellow_2024;

-- 1.2 Number of columns

SELECT
    COUNT(*) AS number_of_columns
FROM information_schema.columns
WHERE table_name = 'yellow_2024';


SELECT
    COUNT(DISTINCT VendorID) AS unique_vendors
FROM yellow_2024;

SELECT
    COUNT(DISTINCT PULocationID) AS unique_pickup_zones
FROM yellow_2024;

SELECT
    COUNT(DISTINCT DOLocationID) AS unique_dropoff_zones
FROM yellow_2024;

SELECT
    COUNT(DISTINCT payment_type) AS unique_payment_types
FROM yellow_2024;


SELECT
    COUNT(*) AS total_rows,

    AVG(passenger_count) AS avg_passenger_count,
    AVG(trip_distance) AS avg_trip_distance,
    AVG(fare_amount) AS avg_fare_amount,
    AVG(tip_amount) AS avg_tip_amount,
    AVG(total_amount) AS avg_total_amount

FROM yellow_2024;

-- ============================================================
-- 2. SCHEMA / COLUMN INSPECTION
-- ============================================================

DESCRIBE yellow_2024;



SELECT column_name, data_type, ordinal_position 
FROM information_schema.columns 
WHERE table_name = 'yellow_2024' 
ORDER BY ordinal_position;

-- ============================================================
-- 3. DATE COVERAGE
-- ============================================================
SELECT
    MIN(tpep_pickup_datetime) AS earliest_pickup,
    MAX(tpep_pickup_datetime) AS latest_pickup,
    MIN(tpep_dropoff_datetime) AS earliest_dropoff,
    MAX(tpep_dropoff_datetime) AS latest_dropoff
FROM yellow_2024;

SELECT
    EXTRACT(MONTH FROM tpep_pickup_datetime) AS month,
    COUNT(*) AS trip_count
FROM yellow_2024
GROUP BY month
ORDER BY month;

SELECT
    CAST(tpep_pickup_datetime AS DATE) AS pickup_date,
    COUNT(*) AS trip_count
FROM yellow_2024
GROUP BY pickup_date
ORDER BY pickup_date;


-- ============================================================
-- 4. MISSING VALUES
-- ============================================================

SELECT
    COUNT(*) AS total_rows,

    COUNT(*) - COUNT(VendorID) AS missing_vendor_id,

    COUNT(*) - COUNT(tpep_pickup_datetime) AS missing_pickup_datetime,

    COUNT(*) - COUNT(tpep_dropoff_datetime) AS missing_dropoff_datetime,

    COUNT(*) - COUNT(passenger_count) AS missing_passenger_count,

    COUNT(*) - COUNT(trip_distance) AS missing_trip_distance,

    COUNT(*) - COUNT(RatecodeID) AS missing_rate_code,

    COUNT(*) - COUNT(PULocationID) AS missing_pickup_location,

    COUNT(*) - COUNT(DOLocationID) AS missing_dropoff_location,

    COUNT(*) - COUNT(payment_type) AS missing_payment_type,

    COUNT(*) - COUNT(fare_amount) AS missing_fare_amount,

    COUNT(*) - COUNT(tip_amount) AS missing_tip_amount,

    COUNT(*) - COUNT(total_amount) AS missing_total_amount

FROM yellow_2024;



SELECT
    ROUND(
        100.0 * (COUNT(*) - COUNT(passenger_count)) / COUNT(*),
        4
    ) AS passenger_count_missing_pct,

    ROUND(
        100.0 * (COUNT(*) - COUNT(trip_distance)) / COUNT(*),
        4
    ) AS trip_distance_missing_pct,

    ROUND(
        100.0 * (COUNT(*) - COUNT(PULocationID)) / COUNT(*),
        4
    ) AS pickup_location_missing_pct,

    ROUND(
        100.0 * (COUNT(*) - COUNT(DOLocationID)) / COUNT(*),
        4
    ) AS dropoff_location_missing_pct,

    ROUND(
        100.0 * (COUNT(*) - COUNT(fare_amount)) / COUNT(*),
        4
    ) AS fare_missing_pct,

    ROUND(
        100.0 * (COUNT(*) - COUNT(RatecodeID)) / COUNT(*),
        4
    ) AS rate_code_pct

FROM yellow_2024;


-- ============================================================
-- 5. DUPLICATE INVESTIGATION
-- ============================================================



SELECT
    VendorID,
    tpep_pickup_datetime,
    tpep_dropoff_datetime,
    PULocationID,
    DOLocationID,
    trip_distance,
    COUNT(*) AS occurrences
FROM yellow_2024
GROUP BY 
    VendorID,
    tpep_pickup_datetime,
    tpep_dropoff_datetime,
    PULocationID,
    DOLocationID,
    trip_distance

HAVING COUNT(*) > 1

ORDER BY occurrences DESC;


SELECT
    COUNT(*) AS duplicate_groups
FROM (
    SELECT
        VendorID,
        tpep_pickup_datetime,
        tpep_dropoff_datetime,
        PULocationID,
        DOLocationID,
        trip_distance,
        COUNT(*) AS occurrences
    FROM yellow_2024
    GROUP BY
        VendorID,
        tpep_pickup_datetime,
        tpep_dropoff_datetime,
        PULocationID,
        DOLocationID,
        trip_distance
    HAVING COUNT(*) > 1
);


-- ============================================================
-- 6. NUMERICAL DISTRIBUTIONS
-- ============================================================


SELECT
    MIN(passenger_count) AS min_passengers,
    AVG(passenger_count) AS avg_passengers,
    MEDIAN(passenger_count) AS median_passengers,
    MAX(passenger_count) AS max_passengers,

    QUANTILE_CONT(passenger_count, 0.25) AS p25,
    QUANTILE_CONT(passenger_count, 0.75) AS p75,
    QUANTILE_CONT(passenger_count, 0.95) AS p95,
    QUANTILE_CONT(passenger_count, 0.99) AS p99

FROM yellow_2024;


SELECT
    MIN(trip_distance) AS min_distance,
    AVG(trip_distance) AS avg_distance,
    MEDIAN(trip_distance) AS median_distance,
    MAX(trip_distance) AS max_distance,

    QUANTILE_CONT(trip_distance, 0.25) AS p25,
    QUANTILE_CONT(trip_distance, 0.75) AS p75,
    QUANTILE_CONT(trip_distance, 0.95) AS p95,
    QUANTILE_CONT(trip_distance, 0.99) AS p99

FROM yellow_2024;


-- 6.3 Fare amount

SELECT
    MIN(fare_amount) AS min_fare,
    AVG(fare_amount) AS avg_fare,
    MEDIAN(fare_amount) AS median_fare,
    MAX(fare_amount) AS max_fare,

    QUANTILE_CONT(fare_amount, 0.25) AS p25,
    QUANTILE_CONT(fare_amount, 0.75) AS p75,
    QUANTILE_CONT(fare_amount, 0.95) AS p95,
    QUANTILE_CONT(fare_amount, 0.99) AS p99

FROM yellow_2024;


-- 6.4 Total amount

SELECT
    MIN(total_amount) AS min_total,
    AVG(total_amount) AS avg_total,
    MEDIAN(total_amount) AS median_total,
    MAX(total_amount) AS max_total,

    QUANTILE_CONT(total_amount, 0.25) AS p25,
    QUANTILE_CONT(total_amount, 0.75) AS p75,
    QUANTILE_CONT(total_amount, 0.95) AS p95,
    QUANTILE_CONT(total_amount, 0.99) AS p99

FROM yellow_2024;


-- 6.5 Tip amount

SELECT
    MIN(tip_amount) AS min_tip,
    AVG(tip_amount) AS avg_tip,
    MEDIAN(tip_amount) AS median_tip,
    MAX(tip_amount) AS max_tip,

    QUANTILE_CONT(tip_amount, 0.95) AS p95,
    QUANTILE_CONT(tip_amount, 0.99) AS p99

FROM yellow_2024;


-- ============================================================
-- 7. TRIP-DURATION VALIDATION
-- ============================================================



SELECT
    MIN(
        DATE_DIFF(
            'second',
            tpep_pickup_datetime,
            tpep_dropoff_datetime
        ) / 60.0
    ) AS min_duration_minutes,

    AVG(
        DATE_DIFF(
            'second',
            tpep_pickup_datetime,
            tpep_dropoff_datetime
        ) / 60.0
    ) AS avg_duration_minutes,

    MEDIAN(
        DATE_DIFF(
            'second',
            tpep_pickup_datetime,
            tpep_dropoff_datetime
        ) / 60.0
    ) AS median_duration_minutes,

    QUANTILE_CONT(
        DATE_DIFF(
            'second',
            tpep_pickup_datetime,
            tpep_dropoff_datetime
        ) / 60.0,
        0.95
    ) AS p95_duration_minutes,

    QUANTILE_CONT(
        DATE_DIFF(
            'second',
            tpep_pickup_datetime,
            tpep_dropoff_datetime
        ) / 60.0,
        0.99
    ) AS p99_duration_minutes,

    MAX(
        DATE_DIFF(
            'second',
            tpep_pickup_datetime,
            tpep_dropoff_datetime
        ) / 60.0
    ) AS max_duration_minutes

FROM yellow_2024;


SELECT
    COUNT(*) AS invalid_duration_records
FROM yellow_2024
WHERE tpep_dropoff_datetime <= tpep_pickup_datetime;


SELECT
    COUNT(*) AS trips_under_one_minute
FROM yellow_2024
WHERE tpep_dropoff_datetime > tpep_pickup_datetime
  AND DATE_DIFF(
        'second',
        tpep_pickup_datetime,
        tpep_dropoff_datetime
      ) < 60;


-- ============================================================
-- 8. INVALID VALUES
-- ============================================================



SELECT
    COUNT(*) AS zero_or_negative_distance
FROM yellow_2024
WHERE trip_distance <= 0;




SELECT
    COUNT(*) AS negative_fares
FROM yellow_2024
WHERE fare_amount < 0;




SELECT
    COUNT(*) AS negative_total_amount
FROM yellow_2024
WHERE total_amount < 0;




SELECT
    COUNT(*) AS negative_tips
FROM yellow_2024
WHERE tip_amount < 0;




SELECT
    COUNT(*) AS zero_passenger_count
FROM yellow_2024
WHERE passenger_count = 0;




SELECT
    COUNT(*) AS negative_passenger_count
FROM yellow_2024
WHERE passenger_count < 0;




SELECT
    COUNT(*) AS missing_location_records
FROM yellow_2024
WHERE PULocationID IS NULL
   OR DOLocationID IS NULL;


-- ============================================================
-- 9. TEMPORAL PATTERNS
-- ============================================================

-- 9.1 Trips by hour

SELECT
    EXTRACT(HOUR FROM tpep_pickup_datetime) AS pickup_hour,
    COUNT(*) AS trip_count
FROM yellow_2024
GROUP BY pickup_hour
ORDER BY pickup_hour;


-- 9.2 Trips by day of week

SELECT
    DAYNAME(tpep_pickup_datetime) AS day_name,
    COUNT(*) AS trip_count
FROM yellow_2024
GROUP BY
    DAYOFWEEK(tpep_pickup_datetime),
    day_name
ORDER BY DAYOFWEEK(tpep_pickup_datetime);


-- 9.3 Trips by month

SELECT
    EXTRACT(MONTH FROM tpep_pickup_datetime) AS month,
    COUNT(*) AS trip_count
FROM yellow_2024
GROUP BY month
ORDER BY month;


-- 9.4 Weekday vs weekend

SELECT
    CASE
        WHEN DAYOFWEEK(tpep_pickup_datetime) IN (0, 6)
            THEN 'Weekend'
        ELSE 'Weekday'
    END AS day_type,
    COUNT(*) AS trip_count
FROM yellow_2024
GROUP BY day_type;


-- 9.5 Trips by hour and weekday/weekend

SELECT
    CASE
        WHEN DAYOFWEEK(tpep_pickup_datetime) IN (0, 6)
            THEN 'Weekend'
        ELSE 'Weekday'
    END AS day_type,

    EXTRACT(HOUR FROM tpep_pickup_datetime) AS pickup_hour,

    COUNT(*) AS trip_count

FROM yellow_2024

GROUP BY
    day_type,
    pickup_hour

ORDER BY
    day_type,
    pickup_hour;


-- ============================================================
-- 10. GEOGRAPHIC PATTERNS
-- ============================================================

-- 10.1 Most popular pickup zones

SELECT
    PULocationID,
    COUNT(*) AS trip_count
FROM yellow_2024
GROUP BY PULocationID
ORDER BY trip_count DESC
LIMIT 20;


-- 10.2 Most popular drop-off zones

SELECT
    DOLocationID,
    COUNT(*) AS trip_count
FROM yellow_2024
GROUP BY DOLocationID
ORDER BY trip_count DESC
LIMIT 20;


-- 10.3 Most common pickup → drop-off routes

SELECT
    PULocationID,
    DOLocationID,
    COUNT(*) AS trip_count
FROM yellow_2024
WHERE PULocationID IS NOT NULL
  AND DOLocationID IS NOT NULL
GROUP BY
    PULocationID,
    DOLocationID
ORDER BY trip_count DESC
LIMIT 20;


-- 10.4 Average trip distance by pickup zone

SELECT
    PULocationID,
    COUNT(*) AS trip_count,
    AVG(trip_distance) AS avg_distance
FROM yellow_2024
WHERE trip_distance > 0
GROUP BY PULocationID
ORDER BY trip_count DESC
LIMIT 20;


-- 10.5 Average fare by pickup zone

SELECT
    PULocationID,
    COUNT(*) AS trip_count,
    AVG(fare_amount) AS avg_fare,
    AVG(total_amount) AS avg_total
FROM yellow_2024
GROUP BY PULocationID
ORDER BY avg_total DESC
LIMIT 20;    


-- ============================================================
-- 11. PAYMENT / FARE ANALYSIS
-- ============================================================

-- 11.1 Payment type distribution

SELECT
    payment_type,
    COUNT(*) AS trip_count,
    ROUND(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER (),
        2
    ) AS percentage
FROM yellow_2024
GROUP BY payment_type
ORDER BY trip_count DESC;


-- 11.2 Revenue metrics by payment type

SELECT
    payment_type,

    COUNT(*) AS trip_count,

    AVG(fare_amount) AS avg_fare,

    AVG(tip_amount) AS avg_tip,

    AVG(total_amount) AS avg_total,

    SUM(total_amount) AS total_revenue

FROM yellow_2024

GROUP BY payment_type

ORDER BY total_revenue DESC;


-- 11.3 Tip percentage for positive-fare trips

SELECT
    AVG(
        CASE
            WHEN fare_amount > 0
            THEN tip_amount / fare_amount * 100
        END
    ) AS avg_tip_percentage

FROM yellow_2024;


-- 11.4 Revenue by month

SELECT
    EXTRACT(MONTH FROM tpep_pickup_datetime) AS month,
    COUNT(*) AS trips,
    SUM(total_amount) AS total_revenue,
    AVG(total_amount) AS avg_revenue_per_trip
FROM yellow_2024
GROUP BY month
ORDER BY month;



-- ============================================================
-- 12. CATEGORICAL DISTRIBUTIONS
-- ============================================================

-- 12.1 Vendor distribution

SELECT
    VendorID,
    COUNT(*) AS trip_count,
    ROUND(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER (),
        2
    ) AS percentage
FROM yellow_2024
GROUP BY VendorID
ORDER BY trip_count DESC;


-- 12.2 Rate code distribution

SELECT
    RatecodeID,
    COUNT(*) AS trip_count,
    ROUND(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER (),
        2
    ) AS percentage
FROM yellow_2024
GROUP BY RatecodeID
ORDER BY trip_count DESC;


-- 12.3 Store and forward flag

SELECT
    store_and_fwd_flag,
    COUNT(*) AS trip_count,
    ROUND(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER (),
        2
    ) AS percentage
FROM yellow_2024
GROUP BY store_and_fwd_flag
ORDER BY trip_count DESC;


-- 12.4 Passenger count distribution

SELECT
    passenger_count,
    COUNT(*) AS trip_count,
    ROUND(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER (),
        2
    ) AS percentage
FROM yellow_2024
GROUP BY passenger_count
ORDER BY passenger_count;


-- ============================================================
-- 13. BUSINESS-RULE VALIDATION
-- ============================================================

-- These checks look for logically suspicious records.


-- 13.1 Drop-off before pickup

SELECT
    COUNT(*) AS dropoff_before_pickup
FROM yellow_2024
WHERE tpep_dropoff_datetime < tpep_pickup_datetime;


-- 13.2 Zero/negative distance with positive duration

SELECT
    COUNT(*) AS zero_distance_positive_duration
FROM yellow_2024
WHERE trip_distance <= 0
  AND tpep_dropoff_datetime > tpep_pickup_datetime;


-- 13.3 Positive distance but non-positive duration

SELECT
    COUNT(*) AS positive_distance_invalid_duration
FROM yellow_2024
WHERE trip_distance > 0
  AND tpep_dropoff_datetime <= tpep_pickup_datetime;


-- 13.4 Extremely high passenger counts

SELECT
    passenger_count,
    COUNT(*) AS trip_count
FROM yellow_2024
WHERE passenger_count > 7
GROUP BY passenger_count
ORDER BY passenger_count;


-- 13.5 Extremely high trip distances

SELECT
    MIN(trip_distance) AS minimum,
    MAX(trip_distance) AS maximum
FROM yellow_2024
WHERE trip_distance > 0;


-- 13.6 Total amount inconsistent with major fare components

SELECT
    COUNT(*) AS potentially_inconsistent_amounts
FROM yellow_2024
WHERE total_amount < fare_amount;


-- ============================================================
-- 14. OUTLIER INVESTIGATION
-- ============================================================

-- We are NOT deleting outliers here.
-- We are identifying them for investigation.


-- 14.1 Extremely long trips

SELECT
    tpep_pickup_datetime,
    tpep_dropoff_datetime,
    PULocationID,
    DOLocationID,
    trip_distance,
    fare_amount,
    total_amount,

    DATE_DIFF(
        'minute',
        tpep_pickup_datetime,
        tpep_dropoff_datetime
    ) AS duration_minutes

FROM yellow_2024

WHERE trip_distance >
    (
        SELECT QUANTILE_CONT(trip_distance, 0.99)
        FROM yellow_2024
        WHERE trip_distance > 0
    )

ORDER BY trip_distance DESC
LIMIT 100;


-- 14.2 Extremely expensive trips

SELECT
    tpep_pickup_datetime,
    tpep_dropoff_datetime,
    PULocationID,
    DOLocationID,
    trip_distance,
    fare_amount,
    tip_amount,
    total_amount

FROM yellow_2024

WHERE total_amount >
    (
        SELECT QUANTILE_CONT(total_amount, 0.99)
        FROM yellow_2024
        WHERE total_amount > 0
    )

ORDER BY total_amount DESC
LIMIT 100;


-- 14.3 Extremely long-duration trips

SELECT
    tpep_pickup_datetime,
    tpep_dropoff_datetime,
    PULocationID,
    DOLocationID,
    trip_distance,
    total_amount,

    DATE_DIFF(
        'minute',
        tpep_pickup_datetime,
        tpep_dropoff_datetime
    ) AS duration_minutes

FROM yellow_2024

WHERE DATE_DIFF(
        'minute',
        tpep_pickup_datetime,
        tpep_dropoff_datetime
      )
      >
      (
        SELECT QUANTILE_CONT(
            DATE_DIFF(
                'minute',
                tpep_pickup_datetime,
                tpep_dropoff_datetime
            ),
            0.99
        )
        FROM yellow_2024
        WHERE tpep_dropoff_datetime > tpep_pickup_datetime
      )

ORDER BY duration_minutes DESC

LIMIT 100;


-- 14.4 Extremely high tips

SELECT
    tpep_pickup_datetime,
    PULocationID,
    DOLocationID,
    fare_amount,
    tip_amount,
    total_amount

FROM yellow_2024

WHERE tip_amount >
    (
        SELECT QUANTILE_CONT(tip_amount, 0.99)
        FROM yellow_2024
        WHERE tip_amount >= 0
    )

ORDER BY tip_amount DESC

LIMIT 100;


-- ============================================================
-- 15. SUMMARY OF DATA-QUALITY FINDINGS
-- ============================================================

-- This provides a single summary table of the main
-- data-quality issues discovered during profiling.

SELECT
    COUNT(*) AS total_rows,

    COUNT(*) - COUNT(tpep_pickup_datetime)
        AS missing_pickup_datetime,

    COUNT(*) - COUNT(tpep_dropoff_datetime)
        AS missing_dropoff_datetime,

    COUNT(*) - COUNT(passenger_count)
        AS missing_passenger_count,

    COUNT(*) - COUNT(trip_distance)
        AS missing_trip_distance,

    COUNT(*) - COUNT(PULocationID)
        AS missing_pickup_location,

    COUNT(*) - COUNT(DOLocationID)
        AS missing_dropoff_location,

    COUNT(*) - COUNT(fare_amount)
        AS missing_fare_amount,

    COUNT(*) - COUNT(total_amount)
        AS missing_total_amount,

    COUNT(*) FILTER (
        WHERE trip_distance <= 0
    ) AS non_positive_distance,

    COUNT(*) FILTER (
        WHERE fare_amount < 0
    ) AS negative_fares,

    COUNT(*) FILTER (
        WHERE total_amount < 0
    ) AS negative_total_amount,

    COUNT(*) FILTER (
        WHERE passenger_count <= 0
    ) AS non_positive_passenger_count,

    COUNT(*) FILTER (
        WHERE tpep_dropoff_datetime <= tpep_pickup_datetime
    ) AS invalid_duration,

    COUNT(*) FILTER (
        WHERE total_amount < fare_amount
    ) AS total_less_than_fare

FROM yellow_2024;







SELECT
    tpep_pickup_datetime,
    tpep_dropoff_datetime,
    passenger_count,
    trip_distance,
    PULocationID,
    DOLocationID,
    payment_type,
    fare_amount,
    tip_amount,
    total_amount,
    CASE
        WHEN tpep_pickup_datetime IS NULL
          OR tpep_dropoff_datetime IS NULL
            THEN 'Missing timestamp'
        WHEN tpep_dropoff_datetime <= tpep_pickup_datetime
            THEN 'Invalid duration'
        WHEN trip_distance <= 0
            THEN 'Non-positive distance'
        WHEN passenger_count <= 0
            THEN 'Non-positive passenger count'
        WHEN fare_amount < 0
            THEN 'Negative fare'
        WHEN total_amount < 0
            THEN 'Negative total'
        ELSE 'Other'
    END AS issue
FROM yellow_2024
WHERE
    tpep_pickup_datetime IS NULL
    OR tpep_dropoff_datetime IS NULL
    OR tpep_dropoff_datetime <= tpep_pickup_datetime
    OR trip_distance <= 0
    OR passenger_count <= 0
    OR fare_amount < 0
    OR total_amount < 0
ORDER BY tpep_pickup_datetime
LIMIT 100;




SELECT
    tpep_pickup_datetime,
    tpep_dropoff_datetime,
    passenger_count,
    trip_distance,
    fare_amount,
    tip_amount,
    total_amount,
    DATE_DIFF(
        'minute',
        tpep_pickup_datetime,
        tpep_dropoff_datetime
    ) AS duration_minutes
FROM yellow_2024
WHERE
    trip_distance > (
        SELECT QUANTILE_CONT(trip_distance, 0.99)
        FROM yellow_2024
        WHERE trip_distance > 0
    )
    OR total_amount > (
        SELECT QUANTILE_CONT(total_amount, 0.99)
        FROM yellow_2024
        WHERE total_amount > 0
    )
    OR tip_amount > (
        SELECT QUANTILE_CONT(tip_amount, 0.99)
        FROM yellow_2024
        WHERE tip_amount >= 0
    )
ORDER BY total_amount DESC NULLS LAST
LIMIT 100;





SELECT
    COUNT(*) AS total_trips,

    COUNT(*) FILTER (
        WHERE tpep_pickup_datetime < TIMESTAMP '2024-01-01'
           OR tpep_pickup_datetime >= TIMESTAMP '2025-01-01'
    ) AS pickup_outside_2024,

    COUNT(*) FILTER (
        WHERE fare_amount >= 1000
    ) AS fares_at_least_1000,

    COUNT(*) FILTER (
        WHERE total_amount >= 1000
    ) AS totals_at_least_1000,

    COUNT(*) FILTER (
        WHERE trip_distance > 100
    ) AS distances_over_100_miles,

    COUNT(*) FILTER (
        WHERE tpep_dropoff_datetime >
              tpep_pickup_datetime + INTERVAL '24 hours'
    ) AS durations_over_24_hours,

    COUNT(*) FILTER (
        WHERE trip_distance = 0
          AND fare_amount > 0
    ) AS zero_distance_positive_fare,

    COUNT(*) FILTER (
        WHERE trip_distance < 0
    ) AS negative_distance,

    COUNT(*) FILTER (
        WHERE fare_amount < 0
          AND payment_type = 4
    ) AS negative_fares_payment_type_4,

    COUNT(*) FILTER (
        WHERE total_amount < 0
          AND payment_type = 4
    ) AS negative_totals_payment_type_4

FROM yellow_2024;



SELECT
    payment_type,
    COUNT(*) AS total_trips,

    COUNT(*) FILTER (
        WHERE trip_distance = 0
    ) AS zero_distance_trips,

    COUNT(*) FILTER (
        WHERE trip_distance = 0
          AND fare_amount > 0
    ) AS zero_distance_positive_fare,

    COUNT(*) FILTER (
        WHERE fare_amount < 0
    ) AS negative_fare_trips,

    COUNT(*) FILTER (
        WHERE total_amount < 0
    ) AS negative_total_trips,

    COUNT(*) FILTER (
        WHERE fare_amount >= 1000
    ) AS extreme_fare_trips

FROM yellow_2024
GROUP BY payment_type
ORDER BY payment_type;



SELECT
    payment_type,
    COUNT(*) AS total_trips,
    COUNT(*) FILTER (
        WHERE passenger_count IS NULL
    ) AS missing_passenger_count,
    COUNT(*) FILTER (
        WHERE passenger_count = 0
    ) AS zero_passenger_count,
    COUNT(*) FILTER (
        WHERE trip_distance = 0
    ) AS zero_distance,
    COUNT(*) FILTER (
        WHERE fare_amount < 0
    ) AS negative_fare,
    COUNT(*) FILTER (
        WHERE total_amount < 0
    ) AS negative_total
FROM yellow_2024
GROUP BY payment_type
ORDER BY payment_type;




SELECT
    payment_type,
    fare_amount,
    extra,
    mta_tax,
    tip_amount,
    tolls_amount,
    improvement_surcharge,
    congestion_surcharge,
    airport_fee,
    total_amount,
    trip_distance,
    passenger_count,
    COUNT(*) AS record_count
FROM yellow_2024
WHERE fare_amount < 0
   OR total_amount < 0
   OR (trip_distance = 0 AND fare_amount > 0)
GROUP BY
    payment_type,
    fare_amount,
    extra,
    mta_tax,
    tip_amount,
    tolls_amount,
    improvement_surcharge,
    congestion_surcharge,
    airport_fee,
    total_amount,
    trip_distance,
    passenger_count
ORDER BY record_count DESC
LIMIT 50;


SELECT
    COUNT(*) AS total_rows,

    COUNT(*) FILTER (
        WHERE passenger_count IS NULL
           OR trip_distance <= 0
           OR fare_amount < 0
           OR total_amount < 0
           OR tpep_dropoff_datetime <= tpep_pickup_datetime
    ) AS rows_with_any_core_issue,

    COUNT(*) FILTER (
        WHERE trip_distance <= 0
          AND fare_amount < 0
    ) AS zero_or_negative_distance_and_negative_fare,

    COUNT(*) FILTER (
        WHERE trip_distance <= 0
          AND total_amount < 0
    ) AS zero_or_negative_distance_and_negative_total,

    COUNT(*) FILTER (
        WHERE fare_amount < 0
          AND total_amount < 0
    ) AS both_fare_and_total_negative,

    COUNT(*) FILTER (
        WHERE tpep_dropoff_datetime <= tpep_pickup_datetime
          AND trip_distance > 0
          AND fare_amount >= 0
          AND total_amount >= 0
    ) AS invalid_duration_otherwise_plausible,

    COUNT(*) FILTER (
        WHERE trip_distance > 0
          AND fare_amount >= 0
          AND total_amount >= 0
          AND passenger_count > 0
          AND tpep_dropoff_datetime > tpep_pickup_datetime
    ) AS rows_passing_basic_rules

FROM yellow_2024;