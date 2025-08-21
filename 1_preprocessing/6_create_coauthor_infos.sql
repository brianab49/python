CREATE OR REPLACE TABLE `tough-entry-459108-a4.authors_infos_from_history.coauthor_infos` AS
WITH profession_counts AS (
    SELECT
        author_id,
        profession,
        COUNT(*) AS profession_count
    FROM `tough-entry-459108-a4.authors_infos_from_history.history`
    GROUP BY author_id, profession
),

ranked_professions AS (
    SELECT 
        author_id,
        profession,
        profession_count,
        ROW_NUMBER() OVER (PARTITION BY author_id ORDER BY profession_count DESC) AS rank
    FROM profession_counts
),

filtered_profession AS (
    SELECT
        author_id,
        profession
    FROM ranked_professions
    WHERE (rank = 1 AND profession != 'Other')
    
    UNION ALL
    
    SELECT
        author_id,
        profession
    FROM ranked_professions
    WHERE author_id NOT IN (
        SELECT author_id FROM ranked_professions WHERE rank = 1 AND profession != 'Other'
    ) AND rank = 2
),

first_ai_articles AS (
  SELECT
    author_id,
    article_id AS first_ai_article_id,
    year AS first_ai_use,
    is_strasbourg AS first_ai_is_strasbourg
  FROM `tough-entry-459108-a4.authors_infos_from_history.history`
  WHERE is_ai = TRUE
),

ranked_ai_articles AS (
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY author_id
      ORDER BY first_ai_use ASC, first_ai_article_id ASC
    ) AS rank
  FROM first_ai_articles
),

first_ai_per_author AS (
  SELECT
    author_id,
    first_ai_use,
    first_ai_article_id,
    first_ai_is_strasbourg
  FROM ranked_ai_articles
  WHERE rank = 1
),

first_robot_articles AS (
  SELECT
    author_id,
    article_id AS first_robot_article_id,
    year AS first_robot_use,
    is_strasbourg AS first_robot_is_strasbourg
  FROM `tough-entry-459108-a4.authors_infos_from_history.history`
  WHERE is_robotics = TRUE
),

ranked_robot_articles AS (
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY author_id
      ORDER BY first_robot_use ASC, first_robot_article_id ASC
    ) AS rank
  FROM first_robot_articles
),

first_robot_per_author AS (
  SELECT
    author_id,
    first_robot_use,
    first_robot_article_id,
    first_robot_is_strasbourg
  FROM ranked_robot_articles
  WHERE rank = 1
)

SELECT
    h.author_id,
    MIN(h.year) AS first_publication,
    COUNT(*) AS total_publications,
    
    MAX(h.is_ai) AS is_ai,
    SUM(CASE WHEN h.is_ai THEN 1 ELSE 0 END) AS total_ai,
    #MIN(CASE WHEN h.is_ai THEN h.year ELSE NULL END) AS first_ai_use,

    fap.first_ai_use,
    fap.first_ai_article_id,
    fap.first_ai_is_strasbourg,

    MAX(h.is_robotics) AS is_robotics,
    SUM(CASE WHEN h.is_robotics THEN 1 ELSE 0 END) AS total_robotics,
    #MIN(CASE WHEN h.is_robotics THEN h.year ELSE NULL END) AS first_robot_use,
    
    frp.first_robot_use,
    frp.first_robot_article_id,
    frp.first_robot_is_strasbourg,

    MAX(h.is_ai AND h.is_robotics) AS is_ai_robotics,
    SUM(CASE WHEN h.is_ai AND h.is_robotics THEN 1 ELSE 0 END) AS total_ai_robotics,
    MIN(CASE WHEN h.is_ai AND h.is_robotics THEN h.year ELSE NULL END) AS first_ai_robot_use,
    
    MAX(CASE 
        WHEN EXISTS (
            SELECT 1 
            FROM UNNEST(h.level_1_concepts) AS concept 
            WHERE concept IN ('Surgery', 'General Surgery')
        ) 
        THEN TRUE ELSE FALSE 
    END) AS is_surgery,

    SUM(CASE 
        WHEN EXISTS (
            SELECT 1 
            FROM UNNEST(h.level_1_concepts) AS concept 
            WHERE concept IN ('Surgery', 'General Surgery')
        ) 
        THEN 1 ELSE 0 
    END) AS total_surgery,

    MIN(CASE 
        WHEN EXISTS (
            SELECT 1 
            FROM UNNEST(h.level_1_concepts) AS concept 
            WHERE concept IN ('Surgery', 'General Surgery')
        ) 
        THEN h.year ELSE NULL 
    END) AS first_surgery_use,

    MAX(h.is_strasbourg) AS is_strasbourg,
    MIN(CASE WHEN h.is_strasbourg THEN h.year ELSE NULL END) AS first_strasbourg,

    MAX(h.is_strasbourg_health) AS is_strasbourg_health,
    MIN(CASE WHEN h.is_strasbourg_health THEN h.year ELSE NULL END) AS first_strasbourg_health,

    -- Profession column: Most non-Other frequent profession for each author
    fp.profession

FROM `tough-entry-459108-a4.authors_infos_from_history.history` AS h
JOIN filtered_profession AS fp ON h.author_id = fp.author_id
LEFT JOIN first_ai_per_author AS fap ON h.author_id = fap.author_id
LEFT JOIN first_robot_per_author AS frp ON h.author_id = frp.author_id
GROUP BY h.author_id, fp.profession,
         fap.first_ai_use, fap.first_ai_article_id, fap.first_ai_is_strasbourg,
         frp.first_robot_use, frp.first_robot_article_id, frp.first_robot_is_strasbourg
ORDER BY h.author_id;
