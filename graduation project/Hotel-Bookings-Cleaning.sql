-- 1) Count missing values (stored as the text 'NA' or 'NULL' in the file)
SELECT
    SUM(CASE WHEN children IS NULL OR children IN ('NA','NULL') THEN 1 ELSE 0 END) AS children_missing,
    SUM(CASE WHEN country  IS NULL OR country  IN ('NA','NULL') THEN 1 ELSE 0 END) AS country_missing,
    SUM(CASE WHEN agent    IS NULL OR agent    IN ('NA','NULL') THEN 1 ELSE 0 END) AS agent_missing,
    SUM(CASE WHEN company  IS NULL OR company  IN ('NA','NULL') THEN 1 ELSE 0 END) AS company_missing
FROM dbo.stg_hotel_bookings;


-- 2) Count duplicate rows (no booking ID, so a duplicate = all columns identical)
SELECT
    (SELECT COUNT(*) FROM dbo.stg_hotel_bookings)
  - (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM dbo.stg_hotel_bookings) d)
    AS duplicate_rows;


-- 3) List the distinct values of each categorical column to spot odd labels like 'Undefined'
SELECT 'meal' AS col, meal AS val, COUNT(*) AS cnt FROM dbo.stg_hotel_bookings GROUP BY meal
UNION ALL
SELECT 'market_segment', market_segment, COUNT(*) FROM dbo.stg_hotel_bookings GROUP BY market_segment
UNION ALL
SELECT 'distribution_channel', distribution_channel, COUNT(*) FROM dbo.stg_hotel_bookings GROUP BY distribution_channel
UNION ALL
SELECT 'deposit_type', deposit_type, COUNT(*) FROM dbo.stg_hotel_bookings GROUP BY deposit_type
UNION ALL
SELECT 'customer_type', customer_type, COUNT(*) FROM dbo.stg_hotel_bookings GROUP BY customer_type
ORDER BY col, cnt DESC;


-- 4) Count illogical values: bookings with no guests, negative or zero price (adr), and zero nights
SELECT
    SUM(CASE WHEN TRY_CAST(adults AS INT) = 0
              AND ISNULL(TRY_CAST(children AS FLOAT), 0) = 0
              AND TRY_CAST(babies AS INT) = 0 THEN 1 ELSE 0 END) AS no_guests,
    SUM(CASE WHEN TRY_CAST(adr AS FLOAT) < 0 THEN 1 ELSE 0 END) AS negative_adr,
    SUM(CASE WHEN TRY_CAST(adr AS FLOAT) = 0 THEN 1 ELSE 0 END) AS zero_adr,
    SUM(CASE WHEN TRY_CAST(stays_in_weekend_nights AS INT)
                + TRY_CAST(stays_in_week_nights AS INT) = 0 THEN 1 ELSE 0 END) AS zero_nights
FROM dbo.stg_hotel_bookings;

-- 5) Count 'Undefined' labels in the categorical columns
SELECT
    SUM(CASE WHEN meal = 'Undefined' THEN 1 ELSE 0 END)            AS meal_undefined,
    SUM(CASE WHEN market_segment = 'Undefined' THEN 1 ELSE 0 END)  AS segment_undefined,
    SUM(CASE WHEN customer_type = 'Undefined' THEN 1 ELSE 0 END)   AS customer_undefined
FROM dbo.stg_hotel_bookings;


/*==============================================================
  Step 4 : Data cleaning
  Project: Hotel Bookings Analysis (Graduation Project)
  Author : Somia
--------------------------------------------------------------
  Purpose:
    Build a clean version of the raw data (bookings_clean) from
    the staging table, so the analysis and Power BI report are
    based on correct numbers.

  Why this is step 4:
    Steps 1-3 prepared the database, loaded the raw data, and
    profiled it. Profiling found these problems:
      - 31,994 duplicate rows
      - missing values (children, country, agent, company)
      - 'Undefined' labels (meal, market_segment, distribution_channel)
      - illogical rows (no guests, negative price, zero nights)
    Step 4 fixes them. It must come before data modeling
    (step 5), because the model is built from clean data.

  Rule: the staging table (stg_hotel_bookings) is never modified.
        Every cleaning step creates a new table from the previous one.
==============================================================*/

USE hotel_project;
GO

-- 4.1) Remove duplicate rows: keep one copy of each row in a new table (staging stays untouched)
SELECT DISTINCT *
INTO dbo.bookings_dedup
FROM dbo.stg_hotel_bookings;
GO
-- Validation: row count after removing duplicates. Expected: 87396 (119390 - 31994)
SELECT COUNT(*) AS rows_after_dedup
FROM dbo.bookings_dedup;

-- 4.2) Fix missing values and 'Undefined' labels into a new table (bookings_dedup stays untouched)
--      children NA -> 0 | country missing -> 'Unknown' | agent missing -> 0 (no agent)
--      company -> has_company flag (0/1), the column itself is dropped (94% missing)
--      meal 'Undefined' -> 'SC' (both mean no meal) | market_segment / distribution_channel 'Undefined' -> 'Unknown'
SELECT
    hotel, is_canceled, lead_time,
    arrival_date_year, arrival_date_month, arrival_date_week_number, arrival_date_day_of_month,
    stays_in_weekend_nights, stays_in_week_nights, adults,

    CASE WHEN children IS NULL OR children IN ('NA','NULL') THEN '0' ELSE children END AS children,
    babies,
    CASE WHEN meal = 'Undefined' THEN 'SC' ELSE meal END AS meal,
    CASE WHEN country IS NULL OR country IN ('NA','NULL') THEN 'Unknown' ELSE country END AS country,
    CASE WHEN market_segment = 'Undefined' THEN 'Unknown' ELSE market_segment END AS market_segment,
    CASE WHEN distribution_channel = 'Undefined' THEN 'Unknown' ELSE distribution_channel END AS distribution_channel,

    is_repeated_guest, previous_cancellations, previous_bookings_not_canceled,
    reserved_room_type, assigned_room_type, booking_changes, deposit_type,

    CASE WHEN agent IS NULL OR agent IN ('NA','NULL') THEN '0' ELSE agent END AS agent,
    CASE WHEN company IS NULL OR company IN ('NA','NULL') THEN 0 ELSE 1 END AS has_company,

    days_in_waiting_list, customer_type, adr,
    required_car_parking_spaces, total_of_special_requests,
    reservation_status, reservation_status_date
INTO dbo.bookings_fixed
FROM dbo.bookings_dedup;
GO
-- Validation: no missing values or 'Undefined' labels should remain, and the row count must not change.
-- Expected: all zeros, and total_rows = 87396
SELECT
    COUNT(*) AS total_rows,
    SUM(CASE WHEN children IN ('NA','NULL') THEN 1 ELSE 0 END) AS children_left,
    SUM(CASE WHEN country  IN ('NA','NULL') THEN 1 ELSE 0 END) AS country_left,
    SUM(CASE WHEN agent    IN ('NA','NULL') THEN 1 ELSE 0 END) AS agent_left,
    SUM(CASE WHEN meal = 'Undefined' OR market_segment = 'Undefined'
              OR distribution_channel = 'Undefined' THEN 1 ELSE 0 END) AS undefined_left
FROM dbo.bookings_fixed;

-- 4.3) Build the final clean table (bookings_clean) from bookings_fixed:
--      (a) convert text columns to proper types (numbers, dates)
--      (b) remove illogical rows: no guests, negative price (adr), zero nights
--      (c) add calculated columns used later in the model and in Power BI
--      Note: adr = 0 rows are kept and flagged with is_free_booking (may be real free stays)
SELECT
    t.*,

    t.stays_in_weekend_nights + t.stays_in_week_nights                  AS total_nights,
    t.adults + t.children + t.babies                                    AS total_guests,
    t.adr * (t.stays_in_weekend_nights + t.stays_in_week_nights)        AS revenue,
    CASE WHEN t.adr = 0 THEN 1 ELSE 0 END                               AS is_free_booking,
    CASE WHEN t.reserved_room_type <> t.assigned_room_type THEN 1 ELSE 0 END AS room_changed
INTO dbo.bookings_clean
FROM (
    SELECT
        hotel,
        TRY_CAST(is_canceled AS INT)                                    AS is_canceled,
        TRY_CAST(lead_time AS INT)                                      AS lead_time,
        TRY_CAST(arrival_date_year AS INT)                              AS arrival_date_year,
        arrival_date_month,
        TRY_CAST(arrival_date_week_number AS INT)                       AS arrival_date_week_number,
        TRY_CAST(arrival_date_day_of_month AS INT)                      AS arrival_date_day_of_month,

        -- Build a real date from year + month name + day (month number is taken from the name)
        DATEFROMPARTS(
            TRY_CAST(arrival_date_year AS INT),
            (CHARINDEX(LEFT(arrival_date_month, 3), 'JanFebMarAprMayJunJulAugSepOctNovDec') + 2) / 3,
            TRY_CAST(arrival_date_day_of_month AS INT)
        )                                                               AS arrival_date,

        TRY_CAST(stays_in_weekend_nights AS INT)                        AS stays_in_weekend_nights,
        TRY_CAST(stays_in_week_nights AS INT)                           AS stays_in_week_nights,
        TRY_CAST(adults AS INT)                                         AS adults,
        TRY_CAST(TRY_CAST(children AS FLOAT) AS INT)                    AS children,
        TRY_CAST(babies AS INT)                                         AS babies,
        meal, country, market_segment, distribution_channel,
        TRY_CAST(is_repeated_guest AS INT)                              AS is_repeated_guest,
        TRY_CAST(previous_cancellations AS INT)                         AS previous_cancellations,
        TRY_CAST(previous_bookings_not_canceled AS INT)                 AS previous_bookings_not_canceled,
        reserved_room_type, assigned_room_type,
        TRY_CAST(booking_changes AS INT)                                AS booking_changes,
        deposit_type,
        TRY_CAST(TRY_CAST(agent AS FLOAT) AS INT)                       AS agent,
        has_company,
        TRY_CAST(days_in_waiting_list AS INT)                           AS days_in_waiting_list,
        customer_type,
        TRY_CAST(adr AS DECIMAL(10,2))                                  AS adr,
        TRY_CAST(required_car_parking_spaces AS INT)                    AS required_car_parking_spaces,
        TRY_CAST(total_of_special_requests AS INT)                      AS total_of_special_requests,
        reservation_status,
        TRY_CONVERT(DATE, reservation_status_date, 101)                 AS reservation_status_date   -- format m/d/yyyy
    FROM dbo.bookings_fixed
) t
WHERE t.adults + t.children + t.babies > 0                              -- remove bookings with no guests
  AND t.adr >= 0                                                        -- remove negative price
  AND t.stays_in_weekend_nights + t.stays_in_week_nights > 0;           -- remove zero-night stays
GO

-- Validation 1: final row count and rows removed in this step (expected: a small number, under ~1,000)
SELECT COUNT(*) AS final_rows,
       87396 - COUNT(*) AS rows_removed
FROM dbo.bookings_clean;

-- Validation 2: dates were built correctly (expected: null_dates = 0, range about 2015-07 to 2017-08)
SELECT MIN(arrival_date) AS first_arrival, MAX(arrival_date) AS last_arrival,
       SUM(CASE WHEN arrival_date IS NULL THEN 1 ELSE 0 END) AS null_dates,
       SUM(CASE WHEN reservation_status_date IS NULL THEN 1 ELSE 0 END) AS null_status_dates
FROM dbo.bookings_clean;

-- Validation 3: no illogical values remain (expected: all zeros)
SELECT
    SUM(CASE WHEN total_guests = 0 THEN 1 ELSE 0 END) AS no_guests,
    SUM(CASE WHEN adr < 0 THEN 1 ELSE 0 END)          AS negative_adr,
    SUM(CASE WHEN total_nights = 0 THEN 1 ELSE 0 END) AS zero_nights
FROM dbo.bookings_clean;