{{ config(materialized='view') }}

-- Staging for raw sales data (raw.salesdata)
-- - Rename to snake_case
-- - Keys & qty -> numeric
-- - Date keys (YYYYMMDD) -> DATE
-- - $ amounts -> DECIMAL
-- - % discount -> DECIMAL fraction (e.g., 0.00% -> 0.0000)
-- - No joins or heavy business rules

with src as (
    select
        SALESORDERLINEKEY         as sales_order_line_key_raw,
        RESELLERKEY               as reseller_key_raw,
        CUSTOMERKEY               as customer_key_raw,
        PRODUCTKEY                as product_key_raw,
        ORDERDATEKEY              as order_date_key_raw,
        DUEDATEKEY                as due_date_key_raw,
        SHIPDATEKEY               as ship_date_key_raw,
        SALESTERRITORYKEY         as sales_territory_key_raw,

        ORDER_QUANTITY            as order_quantity_raw,
        UNIT_PRICE                as unit_price_raw,
        EXTENDED_AMOUNT           as extended_amount_raw,
        UNIT_PRICE_DISCOUNT_PCT   as unit_price_discount_pct_raw,
        PRODUCT_STANDARD_COST     as product_standard_cost_raw,
        TOTAL_PRODUCT_COST        as total_product_cost_raw,
        SALES_AMOUNT              as sales_amount_raw
    from {{ source('raw', 'salesdata') }}
),

normalized as (
    select
        -- Keys
        try_to_number(sales_order_line_key_raw) as sales_order_line_key,
        try_to_number(reseller_key_raw)         as reseller_key,
        try_to_number(customer_key_raw)         as customer_key,     -- keep -1 as-is in staging
        try_to_number(product_key_raw)          as product_key,
        try_to_number(sales_territory_key_raw)  as sales_territory_key,

        -- Quantities
        try_to_number(order_quantity_raw)       as order_quantity,

        -- Date keys -> DATE
        to_date(to_varchar(order_date_key_raw), 'YYYYMMDD') as order_date,
        to_date(to_varchar(due_date_key_raw),   'YYYYMMDD') as due_date,
        to_date(to_varchar(ship_date_key_raw),  'YYYYMMDD') as ship_date,

        -- Currency: strip $, commas, anything non-numeric, then cast
        to_decimal(regexp_replace(to_varchar(unit_price_raw),            '[^0-9\\.-]', ''), 18, 2) as unit_price,
        to_decimal(regexp_replace(to_varchar(extended_amount_raw),       '[^0-9\\.-]', ''), 18, 2) as extended_amount,
        to_decimal(regexp_replace(to_varchar(product_standard_cost_raw), '[^0-9\\.-]', ''), 18, 2) as product_standard_cost,
        to_decimal(regexp_replace(to_varchar(total_product_cost_raw),    '[^0-9\\.-]', ''), 18, 2) as total_product_cost,
        to_decimal(regexp_replace(to_varchar(sales_amount_raw),          '[^0-9\\.-]', ''), 18, 2) as sales_amount,

        -- Percent: strip '%' and divide by 100
        to_decimal(
          regexp_replace(to_varchar(unit_price_discount_pct_raw), '[^0-9\\.-]', ''),
          9, 4
        ) / 100.0 as unit_price_discount_pct
    from src
)

select
    sales_order_line_key,
    reseller_key,
    customer_key,      -- -1 kept; we handle this later in intermediate
    product_key,
    sales_territory_key,
    order_quantity,
    order_date,
    due_date,
    ship_date,
    unit_price,
    extended_amount,
    unit_price_discount_pct,
    product_standard_cost,
    total_product_cost,
    sales_amount
from normalized