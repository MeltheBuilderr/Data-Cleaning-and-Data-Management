USE impc_mouse_phenotype_restore2;

-- Use 'gene' when the Group 9 brief specifies MGI IDs only.
-- Use 'genotype' after filling in the assigned allele and strain for all five targets.
-- In genotype mode, a NULL strain leaves that target unconfigured.
-- Set the allele to SQL NULL only when the assigned record has a NULL allele.
SET @query_scope = 'gene';

DROP TEMPORARY TABLE IF EXISTS tmp_group9_query_targets;
CREATE TEMPORARY TABLE tmp_group9_query_targets (
    mgi_id VARCHAR(20) NOT NULL PRIMARY KEY,
    gene_symbol VARCHAR(32) NOT NULL,
    allele_symbol VARCHAR(128) NULL,
    strain_name VARCHAR(100) NULL,
    mouse_genotype_id VARCHAR(20) NULL
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Fill allele_symbol and strain_name if the brief specifies a genotype by allele and strain.
-- Fill mouse_genotype_id only if the assigned ID is known for the disease lookup in 2b.
INSERT INTO tmp_group9_query_targets (
    mgi_id, gene_symbol, allele_symbol, strain_name, mouse_genotype_id
)
VALUES
    ('MGI:88041',   'Apeh',     NULL, NULL, NULL),
    ('MGI:1889619', 'Cts6',     NULL, NULL, NULL),
    ('MGI:88599',   'Cyp2b13',  NULL, NULL, NULL),
    ('MGI:1916608', 'Lrrc51',   NULL, NULL, NULL),
    ('MGI:2138319', 'Trp53bp2', NULL, NULL, NULL);

-- 0a. List all observed allele/strain combinations for the assigned MGI IDs.
SELECT
    target.gene_symbol,
    target.mgi_id AS mgi_mouse_gene_id,
    p.allele_symbol,
    p.strain_name,
    COUNT(p.analysis_id) AS phenotype_rows,
    COUNT(p.pvalue) AS rows_with_pvalue
FROM tmp_group9_query_targets AS target
LEFT JOIN phenotype_analysis AS p
    ON p.gene_accession_id = target.mgi_id
GROUP BY target.gene_symbol, target.mgi_id, p.allele_symbol, p.strain_name
ORDER BY target.gene_symbol, p.allele_symbol, p.strain_name;

-- 0b. Check the active selection, including targets with no matching rows.
SELECT
    @query_scope AS query_scope,
    target.gene_symbol,
    target.mgi_id AS mgi_mouse_gene_id,
    target.allele_symbol AS configured_allele,
    target.strain_name AS configured_strain,
    COUNT(p.analysis_id) AS matched_phenotype_rows,
    CASE
        WHEN @query_scope = 'genotype' AND target.strain_name IS NULL THEN 'CONFIGURE TARGET'
        WHEN COUNT(p.analysis_id) = 0 THEN 'NO MATCH'
        ELSE 'MATCHED'
    END AS match_status
FROM tmp_group9_query_targets AS target
LEFT JOIN phenotype_analysis AS p
    ON p.gene_accession_id = target.mgi_id
   AND (
       @query_scope = 'gene'
       OR (
           @query_scope = 'genotype'
           AND p.allele_symbol <=> target.allele_symbol
           AND p.strain_name = target.strain_name
       )
   )
GROUP BY target.gene_symbol, target.mgi_id, target.allele_symbol, target.strain_name
ORDER BY target.gene_symbol;


-- 1. Phenotype results, p-values, parameter groups, and procedures
SELECT
    p.gene_symbol,
    p.gene_accession_id AS mgi_mouse_gene_id,
    p.allele_symbol,
    p.strain_name,
    p.analysis_id,
    p.parameter_id,
    p.parameter_name,
    p.pvalue,
    p.mouse_life_stage,
    GROUP_CONCAT(
        DISTINCT pg.group_name
        ORDER BY pg.group_name SEPARATOR ', '
    ) AS parameter_groups,
    GROUP_CONCAT(
        DISTINCT ip.procedure_name
        ORDER BY ip.procedure_name SEPARATOR ', '
    ) AS procedures
FROM phenotype_analysis AS p
INNER JOIN tmp_group9_query_targets AS target
    ON p.gene_accession_id = target.mgi_id
   AND (
       @query_scope = 'gene'
       OR (
           @query_scope = 'genotype'
           AND p.allele_symbol <=> target.allele_symbol
           AND p.strain_name = target.strain_name
       )
   )
LEFT JOIN parameter_group_members AS pgm
    ON pgm.parameter_id = p.parameter_id
LEFT JOIN parameter_groups AS pg
    ON pg.parameter_group_id = pgm.parameter_group_id
LEFT JOIN impc_parameter_description AS ipd
    ON ipd.parameter_id = p.parameter_id
LEFT JOIN impc_procedure AS ip
    ON ip.impc_parameter_orig_id = ipd.impc_parameter_orig_id
GROUP BY
    p.gene_symbol,
    p.gene_accession_id,
    p.allele_symbol,
    p.strain_name,
    p.analysis_id,
    p.parameter_id,
    p.parameter_name,
    p.pvalue,
    p.mouse_life_stage
ORDER BY
    p.gene_symbol,
    p.allele_symbol,
    p.strain_name,
    p.parameter_name;


-- 2a. Gene-level disease associations for all five targets.
SELECT
    target.gene_symbol,
    target.mgi_id AS mgi_mouse_gene_id,
    'gene' AS association_scope,
    CASE
        WHEN di.disease_information_id IS NULL THEN 'No gene-level association found'
        ELSE 'Gene-level association found'
    END AS disease_link_status,
    di.human_gene_symbol,
    di.hgnc_id,
    di.doid,
    di.disease_ontology_term
FROM tmp_group9_query_targets AS target
LEFT JOIN disease_information AS di
    ON di.mgi_mouse_gene_id = target.mgi_id
ORDER BY target.gene_symbol, di.doid, di.hgnc_id;

-- 2b. Direct genotype-level disease links when an exact genotype ID is supplied.
-- Disease labels are looked up by DOID from the supplied disease information.
SELECT
    target.gene_symbol,
    target.mgi_id AS mgi_mouse_gene_id,
    target.mouse_genotype_id,
    'genotype' AS association_scope,
    CASE
        WHEN target.mouse_genotype_id IS NULL THEN 'Genotype ID not supplied'
        WHEN links.doid IS NULL THEN 'No direct genotype link found'
        ELSE 'Direct genotype link found'
    END AS disease_link_status,
    links.doid,
    labels.disease_ontology_terms
FROM tmp_group9_query_targets AS target
LEFT JOIN disease_genotype_links AS links
    ON links.mouse_genotype_id = target.mouse_genotype_id
LEFT JOIN (
    SELECT
        doid,
        GROUP_CONCAT(
            DISTINCT disease_ontology_term
            ORDER BY disease_ontology_term SEPARATOR ', '
        ) AS disease_ontology_terms
    FROM disease_information
    GROUP BY doid
) AS labels
    ON labels.doid = links.doid
ORDER BY target.gene_symbol, links.doid;


-- 3. Bespoke homology relationships
SELECT
    p.gene_symbol,
    p.gene_accession_id AS mgi_mouse_gene_id,
    mg.ensembl_gene_id AS mouse_ensembl_gene_id,
    r.query_gene_id,
    q.gene_name AS query_gene_name,
    r.query_species,
    r.target_gene_id,
    t.gene_name AS target_gene_name,
    r.target_species,
    r.last_common_ancestor,
    r.homology_type,
    r.target_identity_percent
FROM (
    SELECT 'Apeh' AS gene_symbol, 'MGI:88041' AS gene_accession_id
    UNION ALL SELECT 'Cts6', 'MGI:1889619'
    UNION ALL SELECT 'Cyp2b13', 'MGI:88599'
    UNION ALL SELECT 'Lrrc51', 'MGI:1916608'
    UNION ALL SELECT 'Trp53bp2', 'MGI:2138319'
) AS p
LEFT JOIN homology_genes AS mg
    ON mg.gene_name = p.gene_symbol
   AND mg.species = 'mouse'
LEFT JOIN homology_relationships AS r
    ON mg.ensembl_gene_id = r.query_gene_id
    OR mg.ensembl_gene_id = r.target_gene_id
LEFT JOIN homology_genes AS q
    ON q.ensembl_gene_id = r.query_gene_id
LEFT JOIN homology_genes AS t
    ON t.ensembl_gene_id = r.target_gene_id
ORDER BY p.gene_symbol, r.homology_type;


-- 4. Diagnostic counts for mouse gene entries and homology rows
SELECT
    target.gene_symbol,
    (
        SELECT COUNT(*)
        FROM homology_genes AS h
        WHERE h.gene_name = target.gene_symbol
          AND h.species = 'mouse'
    ) AS mouse_gene_entries,
    (
        SELECT COUNT(*)
        FROM homology_relationships AS r
        JOIN homology_genes AS q
            ON q.ensembl_gene_id = r.query_gene_id
        WHERE q.gene_name = target.gene_symbol
          AND q.species = 'mouse'
    ) +
    (
        SELECT COUNT(*)
        FROM homology_relationships AS r
        JOIN homology_genes AS t
            ON t.ensembl_gene_id = r.target_gene_id
        WHERE t.gene_name = target.gene_symbol
          AND t.species = 'mouse'
    ) AS homology_rows
FROM (
    SELECT 'Apeh' AS gene_symbol
    UNION ALL SELECT 'Cts6'
    UNION ALL SELECT 'Cyp2b13'
    UNION ALL SELECT 'Lrrc51'
    UNION ALL SELECT 'Trp53bp2'
) AS target
ORDER BY target.gene_symbol;

DROP TEMPORARY TABLE tmp_group9_query_targets;
