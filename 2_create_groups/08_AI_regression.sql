WITH citations_pre_adoption_ai AS (
  SELECT
    h.author_id,
    SUM(h.citations) AS nb_citations,
    COUNT(DISTINCT h.article_id) AS nb_articles
  FROM `tough-entry-459108-a4.authors_infos_from_history.history` h
  JOIN `tough-entry-459108-a4.authors_infos_from_history.AI_collab_table` ai
    ON h.author_id = ai.author_id
  WHERE h.year < ai.first_ai_use
  GROUP BY h.author_id
),

citations_pre_adoption_non_ai AS (
  SELECT
    h.author_id,
    SUM(h.citations) AS nb_citations,
      COUNT(DISTINCT h.article_id) AS nb_articles
  FROM `tough-entry-459108-a4.authors_infos_from_history.history` h
  LEFT JOIN `tough-entry-459108-a4.authors_infos_from_history.authors_links_ai` link
    ON h.author_id = link.ai_non_adopter_id
  LEFT JOIN `tough-entry-459108-a4.authors_infos_from_history.AI_collab_table` adopter
    ON link.ai_adopter_id = adopter.author_id
  WHERE h.year < adopter.first_ai_use
  GROUP BY h.author_id
),

ai_adopters AS (
  SELECT 
    1 AS adopter,
    ai.author_id,
    ai.profession,
    ai.first_publication,
    ai.first_ai_use,
    ai.nb_cs_ai,
    ai.nb_cs_nonai,
    ai.nb_doctors_ai,
    ai.nb_doctors_nonai,
    ai.nb_other_ai,
    ai.nb_other_nonai,
    ai.total_collaborators,
    ai.nb_international,
    IFNULL(cits.nb_citations, 0) AS nb_citations,
    IFNULL(cits.nb_articles, 0) AS nb_articles,
    al.link_id  
  FROM `tough-entry-459108-a4.authors_infos_from_history.AI_collab_table` ai
  JOIN `tough-entry-459108-a4.authors_infos_from_history.authors_links_ai` al
    ON ai.author_id = al.ai_adopter_id
  LEFT JOIN citations_pre_adoption_ai cits ON ai.author_id = cits.author_id
),

non_ai_adopters AS (
  SELECT 
    0 AS adopter,
    na.author_id,
    na.profession,
    na.first_publication,
    na.adopter_first_ai_use AS first_ai_use,
    na.nb_cs_ai,
    na.nb_cs_nonai,
    na.nb_doctors_ai,
    na.nb_doctors_nonai,
    na.nb_other_ai,
    na.nb_other_nonai,
    na.total_collaborators,
    na.nb_international,
    IFNULL(cits.nb_citations, 0) AS nb_citations,
    IFNULL(cits.nb_articles, 0) AS nb_articles,
    al.link_id
  FROM `tough-entry-459108-a4.authors_infos_from_history.non_AI_collab_table` na
  JOIN `tough-entry-459108-a4.authors_infos_from_history.authors_links_ai` al
    ON na.author_id = al.ai_non_adopter_id
  LEFT JOIN citations_pre_adoption_non_ai cits ON na.author_id = cits.author_id
),

combined_raw AS (
  SELECT * FROM ai_adopters
  UNION ALL
  SELECT * FROM non_ai_adopters
),

valid_links AS (
  SELECT link_id
  FROM combined_raw
  GROUP BY link_id
  HAVING COUNT(*) = 2 AND SUM(adopter) = 1
),

combined AS (
  SELECT *
  FROM combined_raw
  WHERE link_id IN (SELECT link_id FROM valid_links)
)

 # log(x+1)
SELECT 
  c.adopter,
  c.author_id,
  c.profession,
  c.first_publication,
  c.first_ai_use,
  
  c.nb_cs_ai,
  c.nb_cs_nonai,
  c.nb_doctors_ai,
  c.nb_doctors_nonai,
  c.nb_other_ai,
  c.nb_other_nonai,

  c.total_collaborators,
  c.nb_international,
  c.nb_citations,
  c.nb_articles,

  LOG(c.nb_cs_ai + 1) AS log_nb_cs_ai,
  LOG(c.nb_cs_nonai + 1) AS log_nb_cs_nonai,
  LOG(c.nb_doctors_ai + 1) AS log_nb_doctors_ai,
  LOG(c.nb_doctors_nonai + 1) AS log_nb_doctors_nonai,
  LOG(c.nb_other_ai + 1) AS log_nb_other_ai,
  LOG(c.nb_other_nonai + 1) AS log_nb_other_nonai, 

  LOG(c.total_collaborators + 1) AS log_total_collaborators,
  LOG(c.nb_international + 1) AS log_nb_international,
  IFNULL(SAFE_DIVIDE(c.nb_international, c.total_collaborators),0) AS share_international,
  LOG(c.nb_citations + 1) AS log_nb_citations,
  LOG(c.nb_articles + 1) AS log_nb_articles,
  c.first_ai_use - c.first_publication AS academic_age,
  c.link_id
FROM combined c;

/*
SELECT 
  c.adopter,
  c.author_id,
  c.profession,
  c.first_publication,
  c.first_ai_use,
  c.nb_cs,
  c.nb_doctors,
  c.nb_engineers,
  c.nb_others,
  c.total_collaborators,
  c.nb_international,
  SAFE_DIVIDE(c.nb_cs, c.total_collaborators + 1) AS share_cs,
  SAFE_DIVIDE(c.nb_doctors, c.total_collaborators + 1) AS share_doctors,
  SAFE_DIVIDE(c.nb_engineers, c.total_collaborators + 1) AS share_engineers,
  SAFE_DIVIDE(c.nb_others, c.total_collaborators + 1) AS share_others,
  SAFE_DIVIDE(c.nb_international, c.total_collaborators + 1) AS share_international,
  c.link_id
FROM combined c
*/
