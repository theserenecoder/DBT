WITH sales AS
(
    SELECT
        sales_id,
        product_sk,
        customer_sk,
        gross_amount,
        {{ multiply('quantity','unit_price') }} as calculated_gross_amount,
        payment_method
    FROM
        {{ ref('bronze_sales')}}
),

product AS
(
    SELECT
        product_sk,
        department,
        category
    FROM
        {{ ref('bronze_product')}}
),

customer AS
(
    SELECT
        customer_sk,
        gender,
        loyalty_tier
    FROM
        {{ ref("bronze_customer") }}
),

Joined_Query AS
(
    SELECT
        sales.sales_id,
        sales.gross_amount,
        sales.calculated_gross_amount,
        sales.payment_method,
        product.department,
        product.category,
        customer.gender,
        customer.loyalty_tier
    FROM
        sales
    JOIN
        product ON sales.product_sk = product.product_sk
    JOIN
        customer ON sales.customer_sk = customer.customer_sk
)

SELECT
    Gender,
    Category,
    Round(SUM(Calculated_Gross_Amount),2) AS Total_Sales
FROM
    Joined_Query
GROUP BY
    gender,
    category
ORDER BY
    Total_sales DESC