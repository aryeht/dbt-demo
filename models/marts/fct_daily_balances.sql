{{
    config(
        materialized='incremental',
        unique_key=['account_id', 'date_day'],
        on_schema_change='append_new_columns'
    )
}}

with transactions as (
    select * from {{ ref('fct_transactions') }}
),

date_spine as (
    -- Simple date spine for the demo
    select cast('2025-12-01' as date) as date_day
    union all select cast('2025-12-02' as date)
    union all select cast('2025-12-03' as date)
),

account_dates as (
    select
        s.date_day,
        a.account_id
    from date_spine s
    cross join (select distinct account_id from {{ ref('stg_accounts') }}) a
),

daily_transactions as (
    select
        account_id,
        date_trunc('day', transaction_at)::date as date_day,
        max(signup_date) as signup_date,
        sum(amount_usd) as daily_amount_usd
    from transactions
    GROUP BY 1, 2
),

balances as (
    select
        ad.account_id,
        ad.date_day,
        dt.signup_date,
        coalesce(dt.daily_amount_usd, 0) as daily_amount_usd,
        sum(coalesce(dt.daily_amount_usd, 0)) over (
            partition by ad.account_id
            order by ad.date_day
            rows between unbounded preceding and current row
        ) as balance_usd
    from account_dates ad
    left join daily_transactions dt on ad.account_id = dt.account_id and ad.date_day = dt.date_day
)

select * from balances

{% if is_incremental() %}
    where date_day >= (select max(date_day) from {{ this }})
{% endif %}
