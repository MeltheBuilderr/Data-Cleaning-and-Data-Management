USE impc_mouse_phenotype_restore2;

-- 1. Check table, constraint, and named index counts.
SELECT
    DATABASE() AS database_name,
    (SELECT COUNT(*)
     FROM information_schema.tables
     WHERE table_schema = DATABASE()
       AND table_type = 'BASE TABLE') AS table_count,
    COUNT(CASE WHEN constraint_type = 'PRIMARY KEY' THEN 1 END) AS primary_key_count,
    COUNT(CASE WHEN constraint_type = 'FOREIGN KEY' THEN 1 END) AS foreign_key_count,
    (SELECT COUNT(*)
     FROM information_schema.statistics
     WHERE table_schema = DATABASE()
       AND LEFT(index_name, 4) = 'idx_'
       AND seq_in_index = 1) AS named_index_count
FROM information_schema.table_constraints
WHERE table_schema = DATABASE();

SELECT
    t.table_name,
    GROUP_CONCAT(k.column_name ORDER BY k.ordinal_position SEPARATOR ', ')
        AS primary_key_columns
FROM information_schema.tables AS t
LEFT JOIN information_schema.key_column_usage AS k
    ON k.table_schema = t.table_schema
   AND k.table_name = t.table_name
   AND k.constraint_name = 'PRIMARY'
WHERE t.table_schema = DATABASE()
  AND t.table_type = 'BASE TABLE'
GROUP BY t.table_name
ORDER BY t.table_name;

SELECT
    table_name AS child_table,
    constraint_name,
    column_name AS child_column,
    referenced_table_name AS parent_table,
    referenced_column_name AS parent_column
FROM information_schema.key_column_usage
WHERE table_schema = DATABASE()
  AND referenced_table_name IS NOT NULL
ORDER BY table_name, constraint_name, ordinal_position;

SELECT
    table_name,
    index_name,
    non_unique,
    GROUP_CONCAT(column_name ORDER BY seq_in_index SEPARATOR ', ') AS index_columns
FROM information_schema.statistics
WHERE table_schema = DATABASE()
GROUP BY table_name, index_name, non_unique
ORDER BY table_name, non_unique, index_name;

-- 2. Compare the row counts of all 13 tables with the Group 9 baseline.
SELECT
    table_name,
    expected_rows,
    actual_rows,
    CASE WHEN actual_rows = expected_rows THEN 'OK' ELSE 'CHECK' END AS status
FROM (
    SELECT 'phenotype_analysis' AS table_name, 27971 AS expected_rows,
           COUNT(*) AS actual_rows FROM phenotype_analysis
    UNION ALL SELECT 'disease_information', 13912, COUNT(*) FROM disease_information
    UNION ALL SELECT 'disease_genotype_links', 7339, COUNT(*) FROM disease_genotype_links
    UNION ALL SELECT 'impc_parameter_description', 5311, COUNT(*) FROM impc_parameter_description
    UNION ALL SELECT 'impc_procedure', 5311, COUNT(*) FROM impc_procedure
    UNION ALL SELECT 'homology_genes', 59792, COUNT(*) FROM homology_genes
    UNION ALL SELECT 'homology_relationships', 50663, COUNT(*) FROM homology_relationships
    UNION ALL SELECT 'mouse_genes', 6905, COUNT(*) FROM mouse_genes
    UNION ALL SELECT 'diseases', 5727, COUNT(*) FROM diseases
    UNION ALL SELECT 'phenotype_parameters', 4626, COUNT(*) FROM phenotype_parameters
    UNION ALL SELECT 'parameter_groups', 6, COUNT(*) FROM parameter_groups
    UNION ALL SELECT 'parameter_group_members', 479, COUNT(*) FROM parameter_group_members
    UNION ALL SELECT 'mouse_gene_ensembl_candidates', 6742, COUNT(*)
        FROM mouse_gene_ensembl_candidates
) AS row_audit
ORDER BY table_name;

-- 3. Check foreign-key coverage, value ranges, and species consistency.
-- All issue counts should be zero.

SELECT 'phenotype_analysis -> mouse_genes' AS check_name,
       COUNT(*) AS issue_count
FROM phenotype_analysis AS p
LEFT JOIN mouse_genes AS g
       ON g.mgi_mouse_gene_id = p.gene_accession_id
WHERE g.mgi_mouse_gene_id IS NULL

UNION ALL

SELECT 'phenotype_analysis -> phenotype_parameters', COUNT(*)
FROM phenotype_analysis AS p
LEFT JOIN phenotype_parameters AS c
       ON c.parameter_id = p.parameter_id
WHERE p.parameter_id IS NOT NULL
  AND c.parameter_id IS NULL

UNION ALL

SELECT 'disease_information -> mouse_genes', COUNT(*)
FROM disease_information AS d
LEFT JOIN mouse_genes AS g
       ON g.mgi_mouse_gene_id = d.mgi_mouse_gene_id
WHERE g.mgi_mouse_gene_id IS NULL

UNION ALL

SELECT 'disease_information -> diseases', COUNT(*)
FROM disease_information AS d
LEFT JOIN diseases AS c
       ON c.doid = d.doid
WHERE c.doid IS NULL

UNION ALL

SELECT 'disease_genotype_links -> diseases', COUNT(*)
FROM disease_genotype_links AS l
LEFT JOIN diseases AS c
       ON c.doid = l.doid
WHERE c.doid IS NULL

UNION ALL

SELECT 'impc_parameter_description -> phenotype_parameters', COUNT(*)
FROM impc_parameter_description AS d
LEFT JOIN phenotype_parameters AS c
       ON c.parameter_id = d.parameter_id
WHERE c.parameter_id IS NULL

UNION ALL

SELECT 'impc_procedure -> impc_parameter_description', COUNT(*)
FROM impc_procedure AS p
LEFT JOIN impc_parameter_description AS d
       ON d.impc_parameter_orig_id = p.impc_parameter_orig_id
WHERE d.impc_parameter_orig_id IS NULL

UNION ALL

SELECT 'homology_relationships.query_gene_id -> homology_genes', COUNT(*)
FROM homology_relationships AS r
LEFT JOIN homology_genes AS g
       ON g.ensembl_gene_id = r.query_gene_id
WHERE g.ensembl_gene_id IS NULL

UNION ALL

SELECT 'homology_relationships.target_gene_id -> homology_genes', COUNT(*)
FROM homology_relationships AS r
LEFT JOIN homology_genes AS g
       ON g.ensembl_gene_id = r.target_gene_id
WHERE g.ensembl_gene_id IS NULL

UNION ALL

SELECT 'mouse_gene_ensembl_candidates -> mouse_genes', COUNT(*)
FROM mouse_gene_ensembl_candidates AS c
LEFT JOIN mouse_genes AS g
       ON g.mgi_mouse_gene_id = c.mgi_mouse_gene_id
WHERE g.mgi_mouse_gene_id IS NULL

UNION ALL

SELECT 'mouse_gene_ensembl_candidates -> homology_genes', COUNT(*)
FROM mouse_gene_ensembl_candidates AS c
LEFT JOIN homology_genes AS g
       ON g.ensembl_gene_id = c.ensembl_gene_id
WHERE g.ensembl_gene_id IS NULL

UNION ALL

SELECT 'parameter_group_members -> parameter_groups', COUNT(*)
FROM parameter_group_members AS m
LEFT JOIN parameter_groups AS g
       ON g.parameter_group_id = m.parameter_group_id
WHERE g.parameter_group_id IS NULL

UNION ALL

SELECT 'parameter_group_members -> phenotype_parameters', COUNT(*)
FROM parameter_group_members AS m
LEFT JOIN phenotype_parameters AS c
       ON c.parameter_id = m.parameter_id
WHERE c.parameter_id IS NULL

UNION ALL

SELECT 'pvalue_outside_0_1', COUNT(*)
FROM phenotype_analysis
WHERE pvalue < 0 OR pvalue > 1

UNION ALL

SELECT 'target_identity_percent_outside_0_100', COUNT(*)
FROM homology_relationships
WHERE target_identity_percent < 0
   OR target_identity_percent > 100

UNION ALL

SELECT 'homology_species_mismatch', COUNT(*)
FROM homology_relationships AS r
JOIN homology_genes AS q
     ON q.ensembl_gene_id = r.query_gene_id
JOIN homology_genes AS t
     ON t.ensembl_gene_id = r.target_gene_id
WHERE r.query_species <> q.species
   OR r.target_species <> t.species;

-- 4. Check missing values and column definitions in the phenotype data.
SELECT
    COUNT(*) AS total_rows,
    COUNT(*) - COUNT(parameter_id) AS parameter_nulls,
    193 AS expected_parameter_nulls,
    COUNT(CASE WHEN UPPER(TRIM(parameter_id)) IN ('', 'NA') THEN 1 END)
        AS parameter_blank_or_na,
    COUNT(*) - COUNT(pvalue) AS pvalue_nulls,
    341 AS expected_pvalue_nulls,
    COUNT(CASE WHEN UPPER(TRIM(CAST(pvalue AS CHAR))) = 'NA' THEN 1 END)
        AS pvalue_literal_na
FROM phenotype_analysis;

SELECT column_name, column_type, is_nullable
FROM information_schema.columns
WHERE table_schema = DATABASE()
  AND table_name = 'phenotype_analysis'
  AND column_name IN ('parameter_id', 'pvalue')
ORDER BY ordinal_position;

-- 5. Check candidate mapping counts and identify MGI IDs with multiple candidates.
-- The baseline has 6742 pending mappings across 6742 distinct MGI IDs.
SELECT
    review_status,
    COUNT(*) AS mapping_rows,
    COUNT(DISTINCT mgi_mouse_gene_id) AS distinct_mgi_ids
FROM mouse_gene_ensembl_candidates
GROUP BY review_status
ORDER BY review_status;

-- An empty result is expected for this dataset.
SELECT
    mgi_mouse_gene_id,
    COUNT(DISTINCT ensembl_gene_id) AS ensembl_count,
    GROUP_CONCAT(ensembl_gene_id ORDER BY ensembl_gene_id SEPARATOR ', ')
        AS ensembl_candidates
FROM mouse_gene_ensembl_candidates
GROUP BY mgi_mouse_gene_id
HAVING COUNT(DISTINCT ensembl_gene_id) > 1
ORDER BY mgi_mouse_gene_id;

-- 6. Check the parameter membership and analysis counts for all six groups.
SELECT
    expected.group_name,
    expected.parameter_count AS expected_parameters,
    COUNT(DISTINCT m.parameter_id) AS actual_parameters,
    expected.analysis_count AS expected_analyses,
    COUNT(DISTINCT p.analysis_id) AS actual_analyses,
    CASE
        WHEN g.parameter_group_id IS NULL THEN 'MISSING GROUP'
        WHEN COUNT(DISTINCT m.parameter_id) = expected.parameter_count
         AND COUNT(DISTINCT p.analysis_id) = expected.analysis_count THEN 'OK'
        ELSE 'CHECK'
    END AS status
FROM (
    SELECT 'Blood' AS group_name, 42 AS parameter_count, 1635 AS analysis_count
    UNION ALL SELECT 'Brain', 87, 312
    UNION ALL SELECT 'Eye', 201, 3135
    UNION ALL SELECT 'Heart', 108, 1481
    UNION ALL SELECT 'Images', 29, 0
    UNION ALL SELECT 'Weight', 12, 82
) AS expected
LEFT JOIN parameter_groups AS g ON g.group_name = expected.group_name
LEFT JOIN parameter_group_members AS m ON m.parameter_group_id = g.parameter_group_id
LEFT JOIN phenotype_analysis AS p ON p.parameter_id = m.parameter_id
GROUP BY expected.group_name, expected.parameter_count, expected.analysis_count,
         g.parameter_group_id
ORDER BY expected.group_name;