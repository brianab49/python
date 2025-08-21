CREATE OR REPLACE TABLE `tough-entry-459108-a4.authors_infos_from_history.collaboration_results` AS

WITH filtered_authors AS (
  SELECT *
  FROM `tough-entry-459108-a4.authors_infos_from_history.history`
  WHERE year > 1979 # to consider only newest collaborations
),

author_cooccurrences AS (
  -- Join the table with itself to find author pairs in the same article
  SELECT
    t1.article_id,
    t1.year,
    LEAST(t1.author_id, t2.author_id) AS author_id_1,
    GREATEST(t1.author_id, t2.author_id) AS author_id_2,
    COUNT(*) AS coauthorship_count
  FROM
    filtered_authors AS t1
  JOIN
    filtered_authors AS t2
    ON t1.article_id = t2.article_id AND t1.author_id <= t2.author_id
  GROUP BY
    t1.article_id,
    t1.year,
    author_id_1,
    author_id_2
  HAVING
    (author_id_1 != author_id_2) OR (coauthorship_count > 1)
)


SELECT
  article_id,
  year,
  author_id_1,
  author_id_2
FROM
  author_cooccurrences
ORDER BY
  year,
  author_id_1,
  author_id_2;
#LIMIT 100;

#SELECT
#  year,
#  author_id_1,
#  author_id_2,
#  SUM(
#    CASE
#      WHEN author_id_1 = author_id_2 THEN CAST(SQRT(coauthorship_count) AS INT64)
#      ELSE coauthorship_count
#    END
#  ) AS collaboration_count
#FROM
#  author_cooccurrences
#GROUP BY
#  year,
#  author_id_1,
#  author_id_2
#ORDER BY
#  year,
#  author_id_1,
#  author_id_2
#LIMIT 100;