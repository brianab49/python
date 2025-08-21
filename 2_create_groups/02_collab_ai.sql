CREATE OR REPLACE TABLE `tough-entry-459108-a4.authors_infos_from_history.AI_collab_table` AS
# On va venir créer un tableau du réseau de collaboration à partir de collaboration_results, history et coauthor_infos

# d'abord pour AI

# is_strasbourg_health = TRUE
# is_ai = TRUE

WITH ai_authors AS (
    SELECT author_id, first_publication, first_ai_use, profession
    FROM `tough-entry-459108-a4.authors_infos_from_history.coauthor_infos`
    WHERE is_strasbourg_health = TRUE AND is_ai = TRUE
),

# pour chaque auteur on vient chercher l'année de first_ai_use
# on calcule combien d'auteurs ont collaboré entre 1980 et first_ai_use
# combien d'auteurs Docteurs, combien d'auteurs computer science, combien d'auteurs ingénieurs
  # - on vient faire la liste des gens qui ont collaboré avec collaboration_results
  # - on fait appel à coauthor_infos pour savoir c'est quoi leur métier à ces auteurs
  # - on vient aggréger l'information du réseau de collaboration de chaque auteur jusqu'à l'adoption

collaborations AS (
    SELECT 
        ci.author_id AS ai_author_id,  -- Add the AI author's ID
        cr.article_id,
        CASE 
            WHEN cr.author_id_1 = ci.author_id THEN cr.author_id_2 
            ELSE cr.author_id_1 
        END AS co_author_id,
        cr.year,
        co.profession,
        co.first_ai_use AS collaborator_ai_use
    FROM `tough-entry-459108-a4.authors_infos_from_history.collaboration_results` cr
    JOIN ai_authors ci ON ci.author_id IN (cr.author_id_1, cr.author_id_2)
    JOIN `tough-entry-459108-a4.authors_infos_from_history.coauthor_infos` co 
        ON co.author_id = CASE 
            WHEN cr.author_id_1 = ci.author_id THEN cr.author_id_2 
            ELSE cr.author_id_1 
        END
    WHERE cr.year BETWEEN 1980 AND ci.first_ai_use - 1 # on regarde le passé de notre auteur
),

international_collaborators AS (
  SELECT DISTINCT 
    ai.author_id,
    CASE 
      WHEN cr.author_id_1 = ai.author_id THEN cr.author_id_2 
      ELSE cr.author_id_1 
    END AS co_author_id
  FROM `tough-entry-459108-a4.authors_infos_from_history.collaboration_results` cr
  JOIN ai_authors ai ON ai.author_id IN (cr.author_id_1, cr.author_id_2)
  JOIN `tough-entry-459108-a4.authors_infos_from_history.history` h 
    ON h.article_id = cr.article_id
  WHERE h.is_international = TRUE
    AND cr.year BETWEEN 1980 AND ai.first_ai_use - 1
),

international_counts AS (
  SELECT author_id, COUNT(DISTINCT co_author_id) AS nb_international
  FROM international_collaborators
  GROUP BY author_id
)

# liste des colonnes:

SELECT
    ai.author_id,
    ai.profession,
    ai.first_publication,
    ai.first_ai_use,
    COALESCE(icount.nb_international, 0) AS nb_international,
    COUNT(DISTINCT CASE 
        WHEN c.profession IN ('Computer Scientist', 'Engineer') AND c.collaborator_ai_use < ai.first_ai_use THEN c.co_author_id 
        END) AS nb_cs_ai,
    COUNT(DISTINCT CASE 
        WHEN c.profession IN ('Computer Scientist', 'Engineer') AND (c.collaborator_ai_use >= ai.first_ai_use OR c.collaborator_ai_use IS NULL) THEN c.co_author_id 
        END) AS nb_cs_nonai,
    COUNT(DISTINCT CASE 
        WHEN c.profession = 'Doctor' AND c.collaborator_ai_use < ai.first_ai_use THEN c.co_author_id 
        END) AS nb_doctors_ai,
    COUNT(DISTINCT CASE 
        WHEN c.profession = 'Doctor' AND (c.collaborator_ai_use >= ai.first_ai_use OR c.collaborator_ai_use IS NULL) THEN c.co_author_id 
        END) AS nb_doctors_nonai,
    COUNT(DISTINCT CASE 
        WHEN c.profession = 'Other' AND c.collaborator_ai_use < ai.first_ai_use THEN c.co_author_id 
        END) AS nb_other_ai,
    COUNT(DISTINCT CASE 
        WHEN c.profession = 'Other' AND (c.collaborator_ai_use >= ai.first_ai_use OR c.collaborator_ai_use IS NULL) THEN c.co_author_id 
        END) AS nb_other_nonai,
    COUNT(DISTINCT c.co_author_id) AS total_collaborators 

FROM ai_authors ai
LEFT JOIN collaborations c ON ai.author_id = c.ai_author_id
LEFT JOIN international_counts icount ON ai.author_id = icount.author_id
    WHERE ai.first_publication >= 1980
GROUP BY ai.author_id, ai.profession, ai.first_publication, ai.first_ai_use, icount.nb_international;
