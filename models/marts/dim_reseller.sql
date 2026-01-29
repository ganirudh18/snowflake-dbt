{{ config(
  materialized='table',
  tags=['marts', 'dimension']
) }}

with src as (
  select
    reseller_key,
    reseller_id,
    business_type,
    reseller_name,
    city,
    state_province,
    country_region,
    postal_code
  from {{ ref('int_reseller') }}
),

final as (
  select
    reseller_key,
    reseller_id,
    business_type,
    reseller_name,
    city,
    state_province,
    country_region,
    postal_code
  from src
)

select * from final