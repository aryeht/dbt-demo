with source as (
    select * from {{ source('raw', 'raw_accounts') }}
),

renamed as (
    select
        account_id,
        customer_id,
        account_status,
        opened_at
    from source
)

select * from renamed
