{{ config(materialized='view') }}

-- Staging for raw.resellertablefinal

with src as (
    select
        RESELLERKEY     as resellerkey_raw,
        RESELLER_ID     as reseller_id_raw,
        BUSINESS_TYPE   as business_type_raw,
        RESELLER        as reseller_name_raw,
        CITY            as city_raw,
        STATE           as state_province_raw,   -- you created it as STATE (no hyphen)
        COUNTRY         as country_region_raw,
        POSTAL_CODE     as postal_code_raw
    from {{ source('raw', 'resellertablefinal') }}
),

clean as (
    select
        try_to_number(resellerkey_raw)                                                as reseller_key,

        nullif(nullif(trim(reseller_id_raw),       '[Not Applicable]'), '')          as reseller_id,
        nullif(nullif(trim(business_type_raw),     '[Not Applicable]'), '')          as business_type,
        initcap(nullif(nullif(trim(reseller_name_raw),'[Not Applicable]'), ''))      as reseller_name,

        initcap(nullif(nullif(trim(city_raw),            '[Not Applicable]'), ''))   as city,
        initcap(nullif(nullif(trim(state_province_raw),  '[Not Applicable]'), ''))   as state_province,
        initcap(nullif(nullif(trim(country_region_raw),  '[Not Applicable]'), ''))   as country_region,
        nullif(nullif(trim(postal_code_raw),             '[Not Applicable]'), '')    as postal_code
    from src
),

dedup as (
    select *
    from (
        select
            *,
            row_number() over (partition by reseller_key order by reseller_key) as rn
        from clean
    )
    where rn = 1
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
from dedup