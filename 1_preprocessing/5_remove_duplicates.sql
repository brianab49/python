-- Step 1: Print the number of duplicates in the terminal
SELECT COUNT(*) - COUNT(DISTINCT CONCAT(author_id, article_id, year, profession)) AS duplicate_count
FROM `tough-entry-459108-a4.authors_infos_from_history.history`;

-- Step 2: Remove duplicates and overwrite the table
CREATE OR REPLACE TABLE `tough-entry-459108-a4.authors_infos_from_history.history` AS
SELECT DISTINCT * 
FROM `tough-entry-459108-a4.authors_infos_from_history.history`;
