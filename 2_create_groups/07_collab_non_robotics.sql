# On veut faire le même tableau que collab_robotics, mais cette fois collab_non_robotics

CREATE OR REPLACE TABLE `tough-entry-459108-a4.authors_infos_from_history.non_robotics_collab_table` AS

WITH non_robotics_authors AS (
  SELECT 
    al.robotics_non_adopter_id AS author_id,
    ci.first_publication,
    al.first_robot_use AS adopter_first_robot_use,
    ci.profession
  FROM `tough-entry-459108-a4.authors_infos_from_history.authors_links_robotics` al
  JOIN `tough-entry-459108-a4.authors_infos_from_history.coauthor_infos` ci
    ON al.robotics_non_adopter_id = ci.author_id
  WHERE ci.is_strasbourg_health = TRUE
),

collaborations AS (
  SELECT 
    na.author_id AS non_robotics_author_id,
    cr.article_id,
    CASE 
      WHEN cr.author_id_1 = na.author_id THEN cr.author_id_2 
      ELSE cr.author_id_1 
    END AS co_author_id,
    cr.year,
    co.profession,
    co.first_robot_use AS collaborator_robot_use
  FROM `tough-entry-459108-a4.authors_infos_from_history.collaboration_results` cr
  JOIN non_robotics_authors na ON na.author_id IN (cr.author_id_1, cr.author_id_2)
  JOIN `tough-entry-459108-a4.authors_infos_from_history.coauthor_infos` co 
    ON co.author_id = CASE 
      WHEN cr.author_id_1 = na.author_id THEN cr.author_id_2 
      ELSE cr.author_id_1 
    END
  WHERE cr.year BETWEEN 1980 AND na.adopter_first_robot_use - 1
),

international_collabs AS (
  SELECT DISTINCT 
    na.author_id,
    CASE 
      WHEN cr.author_id_1 = na.author_id THEN cr.author_id_2 
      ELSE cr.author_id_1 
    END AS co_author_id
  FROM `tough-entry-459108-a4.authors_infos_from_history.collaboration_results` cr
  JOIN non_robotics_authors na ON na.author_id IN (cr.author_id_1, cr.author_id_2)
  JOIN `tough-entry-459108-a4.authors_infos_from_history.history` h 
    ON h.article_id = cr.article_id
  WHERE h.is_international = TRUE
    AND cr.year BETWEEN 1980 AND na.adopter_first_robot_use - 1
),

international_counts AS (
  SELECT author_id, COUNT(DISTINCT co_author_id) AS nb_international
  FROM international_collabs
  GROUP BY author_id
)

SELECT
  na.author_id,
  na.profession,
  na.first_publication,
  na.adopter_first_robot_use,

  COALESCE(icount.nb_international, 0) AS nb_international,

  COUNT(DISTINCT CASE 
    WHEN c.profession IN ('Computer Scientist', 'Engineer') AND c.collaborator_robot_use < na.adopter_first_robot_use THEN c.co_author_id 
  END) AS nb_cs_robot,

  COUNT(DISTINCT CASE 
    WHEN c.profession IN ('Computer Scientist', 'Engineer') AND (c.collaborator_robot_use >= na.adopter_first_robot_use OR c.collaborator_robot_use IS NULL) THEN c.co_author_id 
  END) AS nb_cs_nonrobot,

  COUNT(DISTINCT CASE 
    WHEN c.profession = 'Doctor' AND c.collaborator_robot_use < na.adopter_first_robot_use THEN c.co_author_id 
  END) AS nb_doctors_robot,

  COUNT(DISTINCT CASE 
    WHEN c.profession = 'Doctor' AND (c.collaborator_robot_use >= na.adopter_first_robot_use OR c.collaborator_robot_use IS NULL) THEN c.co_author_id 
  END) AS nb_doctors_nonrobot,

  COUNT(DISTINCT CASE 
    WHEN c.profession = 'Other' AND c.collaborator_robot_use < na.adopter_first_robot_use THEN c.co_author_id 
  END) AS nb_other_robot,

  COUNT(DISTINCT CASE 
    WHEN c.profession = 'Other' AND (c.collaborator_robot_use >= na.adopter_first_robot_use OR c.collaborator_robot_use IS NULL) THEN c.co_author_id 
  END) AS nb_other_nonrobot,

  COUNT(DISTINCT c.co_author_id) AS total_collaborators

FROM non_robotics_authors na
LEFT JOIN collaborations c ON na.author_id = c.non_robotics_author_id
LEFT JOIN international_counts icount ON na.author_id = icount.author_id
WHERE na.first_publication >= 1980
GROUP BY na.author_id, na.profession, na.first_publication, na.adopter_first_robot_use, icount.nb_international
ORDER BY na.author_id;
