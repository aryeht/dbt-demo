{% macro convert_to_usd(amount, currency) %}
    case
        when {{ currency }} = 'USD' then {{ amount }}
        when {{ currency }} = 'EUR' then {{ amount }} * 1.1
        when {{ currency }} = 'GBP' then {{ amount }} * 1.3
        else {{ amount }}
    end
{% endmacro %}
