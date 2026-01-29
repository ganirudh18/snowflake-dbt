{{ config(
    materialized = 'table',
    tags = ['intermediate', 'sales']
) }}

with sales as (
    select *
    from {{ ref('stg_salesdata') }}
),

-- Defensive de-dupe in case the raw feeds contain accidental duplicates.
-- Keep the most recent by order_date.
sales_dedup as (
    select
        s.*,
        row_number() over (
            partition by s.sales_order_line_key
            order by s.order_date desc nulls last, s.sales_order_line_key
        ) as rn
    from sales s
),
sales_base as (
    select *
    from sales_dedup
    where rn = 1
),

-- Prefer the cleaned reseller intermediate model if available.
reseller as (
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
    -- If you haven't created int_reseller yet, swap the ref above to:
    -- from {{ ref('stg_resellertablefinal') }}
),

joined as (
    select
        s.sales_order_line_key,
        s.reseller_key,
        s.customer_key,         -- keep -1 in intermediate, document & flag
        s.product_key,
        s.sales_territory_key,

        s.order_quantity,
        s.order_date,
        s.due_date,
        s.ship_date,

        s.unit_price,
        s.extended_amount,
        s.unit_price_discount_pct,
        s.product_standard_cost,
        s.total_product_cost,
        s.sales_amount,

        -- Reseller attributes
        r.reseller_id,
        r.business_type,
        r.reseller_name,
        r.city         as reseller_city,
        r.state_province as reseller_state_province,
        r.country_region as reseller_country_region,
        r.postal_code  as reseller_postal_code,

        -- Helpful computed fields (no business aggregation)
        -- discount_amount derived from extended - sales
        case
            when s.extended_amount is not null
             and s.sales_amount   is not null
            then s.extended_amount - s.sales_amount
            else null
        end as discount_amount,

        -- margin and margin rate
        case
            when s.sales_amount is not null
            then s.sales_amount - s.total_product_cost
            else null
        end as gross_margin_amount,

        case
            when s.sales_amount is not null and s.sales_amount <> 0
            then (s.sales_amount - s.total_product_cost) / s.sales_amount
            else null
        end as gross_margin_rate,

        -- lead times
        datediff('day', s.order_date, s.ship_date) as ship_lead_days,
        datediff('day', s.order_date, s.due_date)  as due_lead_days,

        -- flag unresolved customer in intermediate (will be fixed/filtered in marts)
        case when s.customer_key = -1 then true else false end as is_customer_unknown
    from sales_base s
    left join reseller r
        on s.reseller_key = r.reseller_key
)

select *
from joined