with transactions as (
    select * from {{ dbt_unit_testing.ref('stg_transactions') }}
),

accounts as (
    select * from {{ dbt_unit_testing.ref('stg_accounts') }}
),

customers as (
    select * from {{ dbt_unit_testing.ref('stg_customers') }}
),

final as (
    select
        t.transaction_id,
        t.account_id,
        a.customer_id,
        c.customer_name,
        t.amount,
        t.currency,
        {{ convert_to_usd('t.amount', 't.currency') }} as amount_usd,
        t.transaction_at,
        c.signup_date
    from transactions t
    join accounts a on t.account_id = a.account_id
    join customers c on a.customer_id = c.customer_id
)

select * from final
