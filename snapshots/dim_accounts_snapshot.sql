{% snapshot dim_accounts_snapshot %}

{{
    config(
      target_schema='main',
      strategy='check',
      unique_key='account_id',
      check_cols=['account_status'],
    )
}}

select * from {{ source('raw', 'raw_accounts') }}

{% endsnapshot %}
