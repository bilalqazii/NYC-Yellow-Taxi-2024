
-- 1. Daily Taxi Performance
-- Summarize trip counts, amounts, fares, duration and distance by pickup date.

COPY (
    SELECT
        CAST(tpep_pickup_datetime AS DATE) AS pickup_date,
        COUNT(*) AS total_trips,
        ROUND(SUM(total_amount), 2) AS total_recorded_amount,
        ROUND(AVG(fare_amount), 2) AS avg_fare,
        ROUND(AVG(trip_duration_minutes), 2) AS avg_duration_minutes,
        ROUND(AVG(trip_distance), 2) AS avg_distance_miles,
        SUM(passenger_count) AS total_passengers
    FROM read_parquet('Data/processed/yellow_2024_clean.parquet')
    WHERE tpep_pickup_datetime >= '2024-01-01'
      AND tpep_pickup_datetime < '2025-01-01'
    GROUP BY pickup_date
    ORDER BY pickup_date
)
TO 'Data/dashboard/daily_summary.csv'
(HEADER TRUE, DELIMITER ',');



-- 2. Hourly Taxi Demand
-- Summarize trips by month, weekday and pickup hour.

COPY (
    SELECT
        EXTRACT(MONTH FROM tpep_pickup_datetime) AS pickup_month,
        EXTRACT(ISODOW FROM tpep_pickup_datetime) AS pickup_weekday,
        EXTRACT(HOUR FROM tpep_pickup_datetime) AS pickup_hour,

        COUNT(*) AS total_trips,
        ROUND(AVG(trip_duration_minutes), 2) AS avg_duration_minutes,
        ROUND(AVG(fare_amount), 2) AS avg_fare,
        ROUND(AVG(trip_distance), 2) AS avg_distance_miles

    FROM read_parquet('Data/processed/yellow_2024_clean.parquet')

    WHERE tpep_pickup_datetime >= '2024-01-01'
      AND tpep_pickup_datetime < '2025-01-01'

    GROUP BY 1, 2, 3
    ORDER BY 1, 2, 3
)
TO 'Data/dashboard/hourly_summary.csv'
(HEADER TRUE, DELIMITER ',');




-- 3. Pickup Location Performance
-- Summarize taxi activity by month and pickup zone.

COPY (
    SELECT
        EXTRACT(MONTH FROM tpep_pickup_datetime) AS pickup_month,
        PULocationID AS pickup_location,

        COUNT(*) AS total_trips,
        ROUND(SUM(total_amount), 2) AS total_recorded_amount,
        ROUND(AVG(fare_amount), 2) AS avg_fare,
        ROUND(AVG(trip_duration_minutes), 2) AS avg_duration_minutes,
        ROUND(AVG(trip_distance), 2) AS avg_distance_miles

    FROM read_parquet('Data/processed/yellow_2024_clean.parquet')

    WHERE tpep_pickup_datetime >= '2024-01-01'
      AND tpep_pickup_datetime < '2025-01-01'

    GROUP BY 1, 2
    ORDER BY 1, 2
)
TO 'Data/dashboard/pickup_zone_summary.csv'
(HEADER TRUE, DELIMITER ',');



-- 4. Popular Taxi Routes
-- Summarize trips for each pickup and dropoff location pair.

COPY (
    SELECT
        PULocationID AS pickup_location,
        DOLocationID AS dropoff_location,

        COUNT(*) AS total_trips,
        ROUND(AVG(trip_duration_minutes), 2) AS avg_duration_minutes,
        ROUND(AVG(trip_distance), 2) AS avg_distance_miles,
        ROUND(AVG(fare_amount), 2) AS avg_fare

    FROM read_parquet('Data/processed/yellow_2024_clean.parquet')

    WHERE tpep_pickup_datetime >= '2024-01-01'
      AND tpep_pickup_datetime < '2025-01-01'

    GROUP BY 1, 2
    ORDER BY total_trips DESC
)
TO 'Data/dashboard/route_summary.csv'
(HEADER TRUE, DELIMITER ',');





-- 5. Payment and Tips Analysis
-- Summarize payment activity by month and payment type.

COPY (
    SELECT
        EXTRACT(MONTH FROM tpep_pickup_datetime) AS pickup_month,
        payment_type,

        COUNT(*) AS total_trips,
        ROUND(SUM(total_amount), 2) AS total_recorded_amount,
        ROUND(AVG(fare_amount), 2) AS avg_fare,
        ROUND(SUM(tip_amount), 2) AS total_tips,
        ROUND(AVG(tip_amount), 2) AS avg_tip_per_trip

    FROM read_parquet('Data/processed/yellow_2024_clean.parquet')

    WHERE tpep_pickup_datetime >= '2024-01-01'
      AND tpep_pickup_datetime < '2025-01-01'

    GROUP BY 1, 2
    ORDER BY 1, 2
)
TO 'Data/dashboard/payment_summary.csv'
(HEADER TRUE, DELIMITER ',');
