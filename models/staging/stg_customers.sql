with source as (
    select * from {{ source('raw', 'raw_customers') }}
),

renamed as (
    select
        customer_id,
        name as customer_name,
        country,
        signup_date
    from source
)

select * from renamed
