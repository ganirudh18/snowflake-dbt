{{ config(materialized='table') }}

with base as (
    select
        reseller_key,
        reseller_id,
        business_type,
        reseller_name,
        city,
        state_province,
        country_region,
        postal_code
    from {{ ref('stg_resellertablefinal') }}
),

cleaned as (
    select
        reseller_key,
        coalesce(reseller_id, 'UNKNOWN')            as reseller_id,
        coalesce(business_type, 'Unknown')          as business_type,
        coalesce(reseller_name, 'Unknown Reseller') as reseller_name,
        coalesce(city, 'Unknown')                   as city,
        coalesce(state_province, 'Unknown')         as state_province,
        coalesce(country_region, 'Unknown')         as country_region,
        coalesce(postal_code, '00000')              as postal_code
    from base
)

select
    reseller_key,
    reseller_id,
    business_type,
    reseller_name,
    city,
    state_province,
    country_region,
    postal_code
from cleaned