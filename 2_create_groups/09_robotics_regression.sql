# like AI, but for robotics

WITH citations_pre_robotics_adopters AS (
  SELECT
    h.author_id,
    SUM(h.citations) AS nb_citations,
    COUNT(DISTINCT h.article_id) AS nb_articles
  FROM `tough-entry-459108-a4.authors_infos_from_history.history` h
  JOIN `tough-entry-459108-a4.authors_infos_from_history.robotics_collab_table` robotics
    ON h.author_id = robotics.author_id
  WHERE h.year < robotics.first_robot_use
  GROUP BY h.author_id
),

citations_pre_robotics_non_adopters AS (
  SELECT
    h.author_id,
    SUM(h.citations) AS nb_citations,
    COUNT(DISTINCT h.article_id) AS nb_articles
  FROM `tough-entry-459108-a4.authors_infos_from_history.history` h
  LEFT JOIN `tough-entry-459108-a4.authors_infos_from_history.authors_links_robotics` link
    ON h.author_id = link.robotics_non_adopter_id
  LEFT JOIN `tough-entry-459108-a4.authors_infos_from_history.robotics_collab_table` adopter
    ON link.robotics_adopter_id = adopter.author_id
  WHERE h.year < adopter.first_robot_use
  GROUP BY h.author_id
),

robotics_adopters AS (
  SELECT 
    1 AS adopter,
    robotics.author_id,
    robotics.profession,
    robotics.first_publication,
    robotics.first_robot_use,
    robotics.nb_cs_robot,
    robotics.nb_cs_nonrobot,
    robotics.nb_doctors_robot,
    robotics.nb_doctors_nonrobot,
    robotics.nb_other_robot,
    robotics.nb_other_nonrobot,
    robotics.total_collaborators,
    robotics.nb_international,
    IFNULL(cits.nb_citations, 0) AS nb_citations,
    IFNULL(cits.nb_articles, 0) AS nb_articles,
    al.link_id  
  FROM `tough-entry-459108-a4.authors_infos_from_history.robotics_collab_table` robotics
  JOIN `tough-entry-459108-a4.authors_infos_from_history.authors_links_robotics` al
    ON robotics.author_id = al.robotics_adopter_id
  LEFT JOIN citations_pre_robotics_adopters cits ON robotics.author_id = cits.author_id
),

non_robotics_adopters AS (
  SELECT 
    0 AS adopter,
    na.author_id,
    na.profession,
    na.first_publication,
    na.adopter_first_robot_use AS first_robot_use,
    na.nb_cs_robot,
    na.nb_cs_nonrobot,
    na.nb_doctors_robot,
    na.nb_doctors_nonrobot,
    na.nb_other_robot,
    na.nb_other_nonrobot,
    na.total_collaborators,
    na.nb_international,
    IFNULL(cits.nb_citations, 0) AS nb_citations,
    IFNULL(cits.nb_articles, 0) AS nb_articles,
    al.link_id
  FROM `tough-entry-459108-a4.authors_infos_from_history.non_robotics_collab_table` na
  JOIN `tough-entry-459108-a4.authors_infos_from_history.authors_links_robotics` al
    ON na.author_id = al.robotics_non_adopter_id
  LEFT JOIN citations_pre_robotics_non_adopters cits ON na.author_id = cits.author_id
),

combined_raw AS (
  SELECT * FROM robotics_adopters
  UNION ALL
  SELECT * FROM non_robotics_adopters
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
  c.first_robot_use,
  
  c.nb_cs_robot,
  c.nb_cs_nonrobot,
  c.nb_doctors_robot,
  c.nb_doctors_nonrobot,
  c.nb_other_robot,
  c.nb_other_nonrobot,

  c.total_collaborators,
  c.nb_international,
  c.nb_citations,
  c.nb_articles,

  LOG(c.nb_cs_robot + 1) AS log_nb_cs_robotics,
  LOG(c.nb_cs_nonrobot + 1) AS log_nb_cs_nonrobotics,
  LOG(c.nb_doctors_robot + 1) AS log_nb_doctors_robotics,
  LOG(c.nb_doctors_nonrobot + 1) AS log_nb_doctors_nonrobotics,
  LOG(c.nb_other_robot + 1) AS log_nb_other_robotics,
  LOG(c.nb_other_nonrobot + 1) AS log_nb_other_nonrobotics, 

  LOG(c.total_collaborators + 1) AS log_total_collaborators,
  LOG(c.nb_international + 1) AS log_nb_international,
  IFNULL(SAFE_DIVIDE(c.nb_international, c.total_collaborators),0) AS share_international,
  LOG(c.nb_citations + 1) AS log_nb_citations,
  LOG(c.nb_articles +1) AS log_nb_articles,
  c.first_robot_use - c.first_publication AS academic_age,
  c.link_id
FROM combined c;

/*
SELECT 
  c.adopter,
  c.author_id,
  c.profession,
  c.first_publication,
  c.first_robot_use,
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
