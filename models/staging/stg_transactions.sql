with source as (
    select * from {{ source('raw', 'raw_transactions') }}
),

renamed as (
    select
        transaction_id,
        account_id,
        amount,
        currency,
        timestamp as transaction_at
    from source
)

select * from renamed
