{{ config(
  materialized = 'table',
  tags = ['marts', 'fact']
) }}

with src as (
  select
    sales_order_line_key,
    reseller_key,
    customer_key,          -- should NOT be -1 in marts; enforce via tests or filter if required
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
    sales_amount,

    reseller_id,
    business_type,
    reseller_name,
    reseller_city,
    reseller_state_province,
    reseller_country_region,
    reseller_postal_code,

    discount_amount,
    gross_margin_amount,
    gross_margin_rate,
    ship_lead_days,
    due_lead_days,
    is_customer_unknown
  from {{ ref('int_salesdata') }}
)

select
  -- Use the natural grain key as the row id (no external macros needed)
  sales_order_line_key as fct_sales_row_id,

  sales_order_line_key,
  reseller_key,
  customer_key,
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
  sales_amount,

  reseller_id,
  business_type,
  reseller_name,
  reseller_city,
  reseller_state_province,
  reseller_country_region,
  reseller_postal_code,

  discount_amount,
  gross_margin_amount,
  gross_margin_rate,
  ship_lead_days,
  due_lead_days
from src
-- If the business requires excluding unknown customers in marts, uncomment the next line:
-- where customer_key != -1