{%- set apples = ["Gala", "Fuji", "Honeycrisp", "Granny Smith", "Golden Delicious"] -%}
{% for i in apples %}
    {% if i != "Fuji" %}
        {{ i }}
    {% else %}
        I hate {{ i }}
    {% endif %}

{% endfor %}