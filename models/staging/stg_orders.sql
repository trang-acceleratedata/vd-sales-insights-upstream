{{ config(materialized='view') }}

WITH

source AS (
  SELECT * FROM {{ source('raw', 'orders') }}
),

renamed AS (
  SELECT
    order_id,
    customer_id,
    CAST(order_date AS DATE)        AS order_date,
    LOWER(order_status)             AS order_status,
    -- Source switched from EUR major units to cents (minor units) starting
    -- 2026-03-01. Divide by 100 for March-onwards rows to normalise back to EUR.
    CASE
      WHEN CAST(order_date AS DATE) >= '2026-03-01'
        THEN CAST(amount / 100.0 AS DECIMAL(12, 2))
      ELSE CAST(amount AS DECIMAL(12, 2))
    END                             AS amount
  FROM source
),

-- Revenue-bearing orders only: exclude carts and cancellations.
filtered AS (
  SELECT *
  FROM renamed
  WHERE order_status IN ('shipped', 'delivered', 'returned')
)

SELECT * FROM filtered
