-- depends_on: {{ ref('stg_transactions') }}
-- depends_on: {{ ref('stg_accounts') }}
-- depends_on: {{ ref('stg_customers') }}

{{ config(tags=['unit-test']) }}

{% call dbt_unit_testing.test('fct_transactions', 'test_fct_transactions_amounts') %}
  
  {% call dbt_unit_testing.mock_ref('stg_transactions') %}
    select 'T1' as transaction_id, 'A1' as account_id, 100.0 as amount, 'USD' as currency, cast('2025-12-01 10:00:00' as timestamp) as transaction_at
    union all
    select 'T2' as transaction_id, 'A1' as account_id, 100.0 as amount, 'EUR' as currency, cast('2025-12-01 11:00:00' as timestamp) as transaction_at
  {% endcall %}

  {% call dbt_unit_testing.mock_ref('stg_accounts') %}
    select 'A1' as account_id, 'C1' as customer_id, 'active' as account_status, cast('2025-01-01' as date) as opened_at
  {% endcall %}

  {% call dbt_unit_testing.mock_ref('stg_customers') %}
    select 'C1' as customer_id, 'Alice' as customer_name, 'USA' as country
  {% endcall %}

  {% call dbt_unit_testing.expect() %}
    select 'T1' as transaction_id, 100.0 as amount_usd
    union all
    select 'T2' as transaction_id, 110.0 as amount_usd
  {% endcall %}
{% endcall %}
