
-- STEP 1: Load raw 2024 Yellow Taxi data
CREATE OR REPLACE TEMP VIEW yellow_2024 AS
SELECT *
FROM read_parquet(
    'Data/raw/Yellow24/*.parquet',
    union_by_name = true
);

-- STEP 2: Create a view with data-quality flags
CREATE OR REPLACE TEMP VIEW yellow_2024_flagged AS
SELECT
    *,

    date_diff(
        'second',
        tpep_pickup_datetime,
        tpep_dropoff_datetime
    ) / 60.0 AS trip_duration_minutes,

    CASE
        WHEN passenger_count IS NULL OR passenger_count <= 0
        THEN 1 ELSE 0
    END AS flag_invalid_passenger,

    CASE
        WHEN trip_distance <= 0
        THEN 1 ELSE 0
    END AS flag_invalid_distance,

    CASE
        WHEN fare_amount < 0 OR total_amount < 0
        THEN 1 ELSE 0
    END AS flag_negative_amount,

    CASE
        WHEN tpep_dropoff_datetime <= tpep_pickup_datetime
        THEN 1 ELSE 0
    END AS flag_invalid_duration,

    CASE
        WHEN tpep_pickup_datetime < '2024-01-01'
          OR tpep_pickup_datetime >= '2025-01-01'
        THEN 1 ELSE 0
    END AS flag_outside_2024,

    CASE
        WHEN fare_amount >= 1000
          OR total_amount >= 1000
          OR trip_distance > 100
        THEN 1 ELSE 0
    END AS flag_extreme_values

FROM yellow_2024;

-- STEP 3: Verify the flags
SELECT
    COUNT(*) AS total_rows,
    SUM(flag_invalid_passenger) AS invalid_passenger,
    SUM(flag_invalid_distance) AS invalid_distance,
    SUM(flag_negative_amount) AS negative_amount,
    SUM(flag_invalid_duration) AS invalid_duration,
    SUM(flag_outside_2024) AS outside_2024,
    SUM(flag_extreme_values) AS extreme_values
FROM yellow_2024_flagged;



-- STEP 4: Create clean dataset for trip-duration modelling

CREATE OR REPLACE TEMP VIEW yellow_2024_duration_clean AS
SELECT *
FROM yellow_2024_flagged
WHERE
    flag_invalid_passenger = 0
    AND flag_invalid_distance = 0
    AND flag_negative_amount = 0
    AND flag_invalid_duration = 0
    AND flag_outside_2024 = 0
    AND flag_extreme_values = 0;

-- STEP 5: Check how many rows remain

SELECT
    COUNT(*) AS cleaned_rows,
    MIN(trip_duration_minutes) AS min_duration,
    MAX(trip_duration_minutes) AS max_duration,
    MIN(trip_distance) AS min_distance,
    MAX(trip_distance) AS max_distance
FROM yellow_2024_duration_clean;



-- STEP 6: Examine trip-duration distribution

SELECT
    COUNT(*) AS total_cleaned_trips,

    ROUND(AVG(trip_duration_minutes), 2) AS avg_duration,

    ROUND(MEDIAN(trip_duration_minutes), 2) AS median_duration,

    ROUND(QUANTILE_CONT(trip_duration_minutes, 0.95), 2) AS p95_duration,

    ROUND(QUANTILE_CONT(trip_duration_minutes, 0.99), 2) AS p99_duration,

    COUNT(*) FILTER (
        WHERE trip_duration_minutes < 1
    ) AS trips_under_1_min,

    COUNT(*) FILTER (
        WHERE trip_duration_minutes > 120
    ) AS trips_over_2_hours,

    COUNT(*) FILTER (
        WHERE trip_duration_minutes > 240
    ) AS trips_over_4_hours,

    COUNT(*) FILTER (
        WHERE trip_duration_minutes > 1440
    ) AS trips_over_24_hours

FROM yellow_2024_duration_clean;



-- STEP 7: Create final baseline trip-duration dataset

CREATE OR REPLACE TEMP VIEW yellow_2024_duration_final AS
SELECT *
FROM yellow_2024_duration_clean
WHERE
    trip_duration_minutes >= 1
    AND trip_duration_minutes <= 120;

-- STEP 8: Verify final dataset

SELECT
    COUNT(*) AS final_rows,
    ROUND(AVG(trip_duration_minutes), 2) AS avg_duration,
    ROUND(MEDIAN(trip_duration_minutes), 2) AS median_duration,
    ROUND(MIN(trip_duration_minutes), 2) AS min_duration,
    ROUND(MAX(trip_duration_minutes), 2) AS max_duration
FROM yellow_2024_duration_final;




-- STEP 10: Missing values in final cleaned dataset

SELECT
    COUNT(*) AS total_rows,

    COUNT(*) FILTER (WHERE VendorID IS NULL) AS missing_vendor,
    COUNT(*) FILTER (WHERE passenger_count IS NULL) AS missing_passenger,
    COUNT(*) FILTER (WHERE trip_distance IS NULL) AS missing_distance,
    COUNT(*) FILTER (WHERE PULocationID IS NULL) AS missing_pickup_location,
    COUNT(*) FILTER (WHERE DOLocationID IS NULL) AS missing_dropoff_location,
    COUNT(*) FILTER (WHERE RatecodeID IS NULL) AS missing_ratecode,
    COUNT(*) FILTER (WHERE payment_type IS NULL) AS missing_payment_type,
    COUNT(*) FILTER (WHERE fare_amount IS NULL) AS missing_fare,
    COUNT(*) FILTER (WHERE total_amount IS NULL) AS missing_total,
    COUNT(*) FILTER (WHERE congestion_surcharge IS NULL) AS missing_congestion,
    COUNT(*) FILTER (WHERE Airport_fee IS NULL) AS missing_airport_fee

FROM yellow_2024_duration_final;




-- STEP 11: Remaining outlier analysis

SELECT
    ROUND(QUANTILE_CONT(trip_distance, 0.25), 2) AS distance_q1,
    ROUND(QUANTILE_CONT(trip_distance, 0.75), 2) AS distance_q3,
    ROUND(QUANTILE_CONT(trip_distance, 0.99), 2) AS distance_p99,

    ROUND(QUANTILE_CONT(fare_amount, 0.99), 2) AS fare_p99,
    ROUND(MAX(fare_amount), 2) AS max_fare,

    ROUND(QUANTILE_CONT(total_amount, 0.99), 2) AS total_p99,
    ROUND(MAX(total_amount), 2) AS max_total,

    ROUND(QUANTILE_CONT(trip_duration_minutes, 0.99), 2) AS duration_p99,

    COUNT(*) FILTER (
        WHERE trip_distance > 50
    ) AS distance_over_50_miles,

    COUNT(*) FILTER (
        WHERE fare_amount > 300
    ) AS fare_over_300,

    COUNT(*) FILTER (
        WHERE total_amount > 500
    ) AS total_over_500,

    COUNT(*) FILTER (
        WHERE passenger_count > 6
    ) AS passenger_over_6

FROM yellow_2024_duration_final;




-- STEP 12: Check exact duplicate rows

SELECT
    COUNT(*) AS total_rows,
    COUNT(*) - COUNT(DISTINCT hash(
        VendorID,
        tpep_pickup_datetime,
        tpep_dropoff_datetime,
        passenger_count,
        trip_distance,
        PULocationID,
        DOLocationID,
        fare_amount,
        total_amount
    )) AS potential_duplicate_rows
FROM yellow_2024_duration_final;



-- STEP 13: Check remaining suspicious trips

SELECT
    COUNT(*) AS total_rows,

    COUNT(*) FILTER (
        WHERE trip_distance / (trip_duration_minutes / 60.0) > 100
    ) AS speed_over_100_mph,

    COUNT(*) FILTER (
        WHERE trip_distance / (trip_duration_minutes / 60.0) > 80
    ) AS speed_over_80_mph,

    COUNT(*) FILTER (
        WHERE fare_amount > 300
          AND trip_distance < 5
    ) AS high_fare_short_distance,

    COUNT(*) FILTER (
        WHERE trip_distance > 50
          AND trip_duration_minutes < 30
    ) AS long_distance_short_duration,

    COUNT(*) FILTER (
        WHERE passenger_count > 6
    ) AS passenger_over_6

FROM yellow_2024_duration_final;



-- STEP 14: Final modelling dataset

CREATE OR REPLACE TEMP VIEW yellow_2024_model_ready AS
SELECT *
FROM yellow_2024_duration_final
WHERE
    trip_distance / (trip_duration_minutes / 60.0) <= 80;

-- STEP 15: Verify final record count

SELECT
    COUNT(*) AS final_rows,
    ROUND(AVG(trip_duration_minutes), 2) AS avg_duration,
    ROUND(MAX(
        trip_distance / (trip_duration_minutes / 60.0)
    ), 2) AS max_avg_speed_mph
FROM yellow_2024_model_ready;



-- STEP 16: Export model-ready dataset to Parquet

COPY (
    SELECT *
    FROM yellow_2024_model_ready
)
TO 'Data/processed/yellow_2024_model_ready.parquet'
(
    FORMAT PARQUET,
    COMPRESSION ZSTD
);

