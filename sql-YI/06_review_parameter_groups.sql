-- Read-only. Select the rebuilt or restored Group 9 schema first.
-- One row per current membership. Export this grid for manual review.
WITH parameter_metadata AS (
    SELECT d.parameter_id,
           GROUP_CONCAT(DISTINCT d.parameter_name ORDER BY d.parameter_name) AS names,
           GROUP_CONCAT(DISTINCT p.procedure_name ORDER BY p.procedure_name) AS procedures
    FROM impc_parameter_description AS d
    LEFT JOIN impc_procedure AS p
      ON p.impc_parameter_orig_id = d.impc_parameter_orig_id
    GROUP BY d.parameter_id
),
phenotype_coverage AS (
    SELECT parameter_id, COUNT(*) AS analysis_rows,
           GROUP_CONCAT(DISTINCT parameter_name ORDER BY parameter_name) AS observed_names
    FROM phenotype_analysis
    WHERE parameter_id IS NOT NULL
    GROUP BY parameter_id
)
SELECT g.group_name, m.parameter_id, d.names AS catalogue_names,
       d.procedures, a.observed_names, COALESCE(a.analysis_rows, 0) AS analysis_rows,
       CASE WHEN d.parameter_id IS NULL THEN 'CHECK DESCRIPTION'
            WHEN a.parameter_id IS NULL THEN 'NO GROUP 9 ANALYSES'
            ELSE 'REVIEW GROUP FIT'
       END AS review_queue
FROM parameter_group_members AS m
JOIN parameter_groups AS g USING (parameter_group_id)
LEFT JOIN parameter_metadata AS d USING (parameter_id)
LEFT JOIN phenotype_coverage AS a USING (parameter_id)
ORDER BY g.group_name, analysis_rows DESC, m.parameter_id;

-- Image-like observed names outside Images are candidates for human review.
-- Confirm that a parameter represents an image before changing membership.
SELECT p.parameter_id, p.parameter_name, COUNT(*) AS analysis_rows
FROM phenotype_analysis AS p
WHERE p.parameter_id IS NOT NULL
  AND LOWER(p.parameter_name) REGEXP
      '(^|[^[:alpha:]])(images?|imaging|x[- ]?ray|radiograph|micro[- ]?ct)([^[:alpha:]]|$)'
  AND NOT EXISTS (
      SELECT 1 FROM parameter_group_members AS m
      JOIN parameter_groups AS g USING (parameter_group_id)
      WHERE g.group_name = 'Images' AND m.parameter_id = p.parameter_id
  )
GROUP BY p.parameter_id, p.parameter_name
ORDER BY analysis_rows DESC, p.parameter_id;
