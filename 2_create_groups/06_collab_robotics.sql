# comme AI, mais avec robotics

CREATE OR REPLACE TABLE `tough-entry-459108-a4.authors_infos_from_history.robotics_collab_table` AS
WITH robotics_authors AS (
  SELECT author_id, first_publication, first_robot_use, profession
  FROM `tough-entry-459108-a4.authors_infos_from_history.coauthor_infos`
  WHERE is_strasbourg_health = TRUE AND is_robotics = TRUE
),

collaborations AS (
  SELECT 
    ra.author_id AS robotics_author_id,
    cr.article_id,
    CASE 
      WHEN cr.author_id_1 = ra.author_id THEN cr.author_id_2 
      ELSE cr.author_id_1 
    END AS co_author_id,
    cr.year,
    co.profession,
    co.first_robot_use AS collaborator_robot_use
  FROM `tough-entry-459108-a4.authors_infos_from_history.collaboration_results` cr
  JOIN robotics_authors ra ON ra.author_id IN (cr.author_id_1, cr.author_id_2)
  JOIN `tough-entry-459108-a4.authors_infos_from_history.coauthor_infos` co 
    ON co.author_id = CASE 
      WHEN cr.author_id_1 = ra.author_id THEN cr.author_id_2 
      ELSE cr.author_id_1 
    END
  WHERE cr.year BETWEEN 1980 AND ra.first_robot_use -1
),

international_collabs AS (
  SELECT DISTINCT 
    ra.author_id,
    CASE 
      WHEN cr.author_id_1 = ra.author_id THEN cr.author_id_2 
      ELSE cr.author_id_1 
    END AS co_author_id
  FROM `tough-entry-459108-a4.authors_infos_from_history.collaboration_results` cr
  JOIN robotics_authors ra ON ra.author_id IN (cr.author_id_1, cr.author_id_2)
  JOIN `tough-entry-459108-a4.authors_infos_from_history.history` h 
    ON h.article_id = cr.article_id
  WHERE h.is_international = TRUE
    AND cr.year BETWEEN 1980 AND ra.first_robot_use - 1
),

international_counts AS (
  SELECT author_id, COUNT(DISTINCT co_author_id) AS nb_international
  FROM international_collabs
  GROUP BY author_id
)

SELECT
  ra.author_id,
  ra.profession,
  ra.first_publication,
  ra.first_robot_use,

  COALESCE(icount.nb_international, 0) AS nb_international,

  COUNT(DISTINCT CASE 
    WHEN c.profession IN ('Computer Scientist', 'Engineer') AND c.collaborator_robot_use < ra.first_robot_use THEN c.co_author_id
  END) AS nb_cs_robot,

  COUNT(DISTINCT CASE 
    WHEN c.profession IN ('Computer Scientist', 'Engineer') AND (c.collaborator_robot_use >= ra.first_robot_use OR c.collaborator_robot_use IS NULL) THEN c.co_author_id
  END) AS nb_cs_nonrobot,

  COUNT(DISTINCT CASE 
    WHEN c.profession = 'Doctor' AND c.collaborator_robot_use < ra.first_robot_use THEN c.co_author_id
  END) AS nb_doctors_robot,

  COUNT(DISTINCT CASE 
    WHEN c.profession = 'Doctor' AND (c.collaborator_robot_use >= ra.first_robot_use OR c.collaborator_robot_use IS NULL) THEN c.co_author_id
  END) AS nb_doctors_nonrobot,

  COUNT(DISTINCT CASE 
    WHEN c.profession = 'Other' AND c.collaborator_robot_use < ra.first_robot_use THEN c.co_author_id
  END) AS nb_other_robot,

  COUNT(DISTINCT CASE 
    WHEN c.profession = 'Other' AND (c.collaborator_robot_use >= ra.first_robot_use OR c.collaborator_robot_use IS NULL) THEN c.co_author_id
  END) AS nb_other_nonrobot,

  COUNT(DISTINCT c.co_author_id) AS total_collaborators

FROM robotics_authors ra
LEFT JOIN collaborations c ON ra.author_id = c.robotics_author_id
LEFT JOIN international_counts icount ON ra.author_id = icount.author_id
WHERE ra.first_publication >= 1980
GROUP BY ra.author_id, ra.profession, ra.first_publication, ra.first_robot_use, icount.nb_international
ORDER BY ra.author_id;
