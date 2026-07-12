WITH dedupe_query AS
(
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY  id ORDER BY updateDate Desc) as dedupe_id
    FROM
        {{ source('source','items')}}
)

SELECT
    id, name, category, updateDate
FROM
    dedupe_query
Where
    dedupe_id = 1
