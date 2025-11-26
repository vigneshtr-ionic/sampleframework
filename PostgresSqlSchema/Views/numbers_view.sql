CREATE VIEW numbers_view AS  WITH RECURSIVE cte AS (
         SELECT 1 AS number
        UNION ALL
         SELECT (cte_1.number + 1)
           FROM cte cte_1
          WHERE (cte_1.number < 100)
        )
 SELECT number
   FROM cte;