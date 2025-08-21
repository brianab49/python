# get the information for the first AI article of our adopters

# 1. Get the first_ai_article_id
# 2. find authors on this article
# 3. categorise the authors in the 6 categories

WITH ai_authors AS (
  SELECT 
    ai.author_id,
    ai.first_ai_use,
    ci.first_ai_article_id AS first_ai_article_id,
    TRUE AS is_adopter
  FROM `tough-entry-459108-a4.authors_infos_from_history.AI_collab_table` ai
  LEFT JOIN `tough-entry-459108-a4.authors_infos_from_history.coauthor_infos` ci
    ON ai.author_id = ci.author_id
),

first_article_authors AS (
  SELECT 
    ca.first_ai_article_id AS article_id,
    h.author_id AS co_author_id,
    co.profession AS co_profession,
    co.first_ai_use AS collaborator_ai_use
  FROM ai_authors ca
  LEFT JOIN `tough-entry-459108-a4.authors_infos_from_history.history` h
    ON ca.first_ai_article_id = h.article_id
  LEFT JOIN `tough-entry-459108-a4.authors_infos_from_history.coauthor_infos` co
    ON h.author_id = co.author_id
),

categorized AS (
  SELECT 
    faa.article_id,
    faa.co_author_id,
    faa.co_profession,
    faa.collaborator_ai_use,
    aa.first_ai_use
  FROM first_article_authors faa
  LEFT JOIN ai_authors aa
    ON faa.article_id = aa.first_ai_article_id
)

SELECT
  categorized.article_id,
  COUNT(DISTINCT CASE 
    WHEN co_profession IN ('Computer Scientist', 'Engineer') AND collaborator_ai_use < first_ai_use THEN co_author_id 
    END) AS nb_cs_ai,
  COUNT(DISTINCT CASE 
    WHEN co_profession IN ('Computer Scientist', 'Engineer') AND (collaborator_ai_use >= first_ai_use OR collaborator_ai_use IS NULL) THEN co_author_id 
    END) AS nb_cs_nonai,
  COUNT(DISTINCT CASE 
    WHEN co_profession = 'Doctor' AND collaborator_ai_use < first_ai_use THEN co_author_id 
    END) AS nb_doctors_ai,
  COUNT(DISTINCT CASE 
    WHEN co_profession = 'Doctor' AND (collaborator_ai_use >= first_ai_use OR collaborator_ai_use IS NULL) THEN co_author_id 
    END) AS nb_doctors_nonai,
  COUNT(DISTINCT CASE 
    WHEN co_profession = 'Other' AND collaborator_ai_use < first_ai_use THEN co_author_id 
    END) AS nb_other_ai,
  COUNT(DISTINCT CASE 
    WHEN co_profession = 'Other' AND (collaborator_ai_use >= first_ai_use OR collaborator_ai_use IS NULL) THEN co_author_id 
    END) AS nb_other_nonai,
  COUNT(DISTINCT co_author_id) AS total_collaborators,
  h.citations
FROM categorized
LEFT JOIN `tough-entry-459108-a4.authors_infos_from_history.history` h
  ON categorized.article_id = h.article_id
GROUP BY categorized.article_id, h.citations;

/*
SELECT COUNT(*) AS missing_article_id
FROM `tough-entry-459108-a4.authors_infos_from_history.AI_collab_table` ai
LEFT JOIN `tough-entry-459108-a4.authors_infos_from_history.coauthor_infos` ci ON ai.author_id = ci.author_id
LEFT JOIN `tough-entry-459108-a4.authors_infos_from_history.history` h ON ci.first_ai_article_id = h.article_id
WHERE h.article_id IS NULL;
*/

# get the info for the non-adopters

# 1. get the list of non-adopters and first_ai_use from non_AI_collab_table
# 2. Get a random article for each non-adopter on the year of first_ai_use
# 3. Do the same analysis as before with these new article

WITH non_adopters AS (
  SELECT 
    author_id,
    adopter_first_ai_use,
    FALSE AS is_adopter
  FROM `tough-entry-459108-a4.authors_infos_from_history.non_AI_collab_table`
),

articles_in_year AS (
  SELECT 
    na.author_id,
    na.adopter_first_ai_use,
    h.article_id,
    h.year
  FROM non_adopters na
  JOIN `tough-entry-459108-a4.authors_infos_from_history.history` h
    ON na.author_id = h.author_id
  WHERE h.year = na.adopter_first_ai_use
),

ranked_articles AS (
  SELECT *,
    ROW_NUMBER() OVER (PARTITION BY author_id ORDER BY RAND()) AS rn
  FROM articles_in_year
),

first_article_authors AS (
  SELECT 
    ra.article_id,
    h.author_id AS co_author_id,
    ci.profession AS co_profession,
    ci.first_ai_use AS collaborator_ai_use,
    ra.adopter_first_ai_use
  FROM ranked_articles ra
  LEFT JOIN `tough-entry-459108-a4.authors_infos_from_history.history` h
    ON ra.article_id = h.article_id
  LEFT JOIN `tough-entry-459108-a4.authors_infos_from_history.coauthor_infos` ci
    ON h.author_id = ci.author_id
  WHERE ra.rn = 1
)

SELECT
  faa.article_id,
  COUNT(DISTINCT CASE 
    WHEN co_profession IN ('Computer Scientist', 'Engineer') AND collaborator_ai_use < adopter_first_ai_use THEN co_author_id 
    END) AS nb_cs_ai,
  COUNT(DISTINCT CASE 
    WHEN co_profession IN ('Computer Scientist', 'Engineer') AND (collaborator_ai_use >= adopter_first_ai_use OR collaborator_ai_use IS NULL) THEN co_author_id 
    END) AS nb_cs_nonai,
  COUNT(DISTINCT CASE 
    WHEN co_profession = 'Doctor' AND collaborator_ai_use < adopter_first_ai_use THEN co_author_id 
    END) AS nb_doctors_ai,
  COUNT(DISTINCT CASE 
    WHEN co_profession = 'Doctor' AND (collaborator_ai_use >= adopter_first_ai_use OR collaborator_ai_use IS NULL) THEN co_author_id 
    END) AS nb_doctors_nonai,
  COUNT(DISTINCT CASE 
    WHEN co_profession = 'Other' AND collaborator_ai_use < adopter_first_ai_use THEN co_author_id 
    END) AS nb_other_ai,
  COUNT(DISTINCT CASE 
    WHEN co_profession = 'Other' AND (collaborator_ai_use >= adopter_first_ai_use OR collaborator_ai_use IS NULL) THEN co_author_id 
    END) AS nb_other_nonai,
  COUNT(DISTINCT co_author_id) AS total_collaborators,
  h.citations
FROM first_article_authors faa
LEFT JOIN `tough-entry-459108-a4.authors_infos_from_history.history` h
  ON faa.article_id = h.article_id
GROUP BY faa.article_id, h.citations;
