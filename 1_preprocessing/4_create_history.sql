CREATE OR REPLACE TABLE `tough-entry-459108-a4.authors_infos_from_history.history` AS
WITH robotics_terms AS (
    SELECT STRING_AGG(robotics_terms, '|') AS robotics_pattern
    FROM `tough-entry-459108-a4.authors_infos_from_history.big_query_doc`
),
ai_terms AS (
    SELECT STRING_AGG(ai_terms, '|') AS ai_pattern
    FROM `tough-entry-459108-a4.authors_infos_from_history.big_query_doc`
)
SELECT 
    SUBSTR(auth.author.id, -11) AS author_id,
    SUBSTR(w.id, 22) AS article_id, 
    w.publication_year AS year, 

    -- NEW: is_international column based on whether FR is present in author.countries
    CASE 
        WHEN 'FR' IN UNNEST(auth.countries) THEN FALSE
        ELSE TRUE
    END AS is_international,

    -- Identify robotics-related articles
    CASE 
        WHEN REGEXP_CONTAINS(LOWER(w.title), (SELECT robotics_pattern FROM robotics_terms))
        OR REGEXP_CONTAINS(LOWER(CAST(w.abstract_inverted_index AS STRING)), (SELECT robotics_pattern FROM robotics_terms)) 
        THEN TRUE ELSE FALSE 
    END AS is_robotics,

    -- Identify AI-related articles
    CASE 
        WHEN REGEXP_CONTAINS(LOWER(w.title), (SELECT ai_pattern FROM ai_terms))
        OR REGEXP_CONTAINS(LOWER(CAST(w.abstract_inverted_index AS STRING)), (SELECT ai_pattern FROM ai_terms)) 
        THEN TRUE ELSE FALSE 
    END AS is_ai,

    CASE 
        WHEN institution.ror IS NOT NULL 
        AND institution.ror IN (
            SELECT DISTINCT institutions_Strasbourg 
            FROM `tough-entry-459108-a4.authors_infos_from_history.big_query_doc`
        ) THEN TRUE ELSE FALSE 
    END AS is_strasbourg,

    CASE 
        WHEN institution.ror IN (
            SELECT DISTINCT hospitals_Strasbourg 
            FROM `tough-entry-459108-a4.authors_infos_from_history.big_query_doc`
        ) THEN TRUE ELSE FALSE 
    END AS is_strasbourg_health,

    -- Assign profession based on raw affiliation strings
    CASE 
        WHEN REGEXP_CONTAINS(LOWER(ARRAY_TO_STRING(auth.raw_affiliation_strings, ' ')), r"(?i)\b(computer science|computer scientist|informaticien|informatique|information|technologie de l'information|artificial intelligence|AI|ICube)\b") THEN 'Computer Scientist'
        WHEN REGEXP_CONTAINS(LOWER(ARRAY_TO_STRING(auth.raw_affiliation_strings, ' ')), r"(?i)\b(ingénieur|ingénierie|engineer|engineering|robotics|robotique|génie)\b") THEN 'Engineer'
        WHEN REGEXP_CONTAINS(LOWER(ARRAY_TO_STRING(auth.raw_affiliation_strings, ' ')), r"(?i)\b(surgery|operation|opération|chirurgie|hospitalier|hôpital|hospital|CHU|medicine|medical|médical|médecine)\b") THEN 'Doctor'
        ELSE 'Other'
    END AS profession,

    -- Extract Level 1 and Level 2 concepts
    ARRAY_AGG(CASE WHEN concept.level = 1 THEN concept.display_name END IGNORE NULLS) AS level_1_concepts,
    ARRAY_AGG(CASE WHEN concept.level = 2 THEN concept.display_name END IGNORE NULLS) AS level_2_concepts,
    w.cited_by_count AS citations

FROM `nber-i3.openalex.works_241125` AS w
JOIN UNNEST(w.authorships) AS auth
JOIN UNNEST(auth.institutions) AS institution
JOIN UNNEST(w.concepts) AS concept

WHERE w.publication_year >= 1925  
AND w.type = "article"
AND SUBSTR(auth.author.id, -11) IN (
    SELECT author_id  
    FROM `tough-entry-459108-a4.authors_infos_from_history.authors_infos`
)

GROUP BY author_id, article_id, year, w.title, w.abstract_inverted_index, institution.ror, auth.raw_affiliation_strings, auth.countries, w.cited_by_count;

#    LIMIT 100  -- Apply limit here
#)

#SELECT * FROM limited_data;
