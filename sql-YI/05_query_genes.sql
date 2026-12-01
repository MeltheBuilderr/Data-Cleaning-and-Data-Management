-- Choose the rebuilt or restored Group 9 database in the SQL editor.

-- The five configurations below are observed nonmissing alleles from the
-- Group 9 CSV. They demonstrate the query. Confirm the four official report cases.
-- 'gene' previews all analyses for the five symbols in group9_query_genes.csv.
-- Use 'genotype' with the confirmed MGI ID, allele and strain for each target.
-- A NULL strain marks an unconfigured target. Leave the allele NULL only when
-- the assigned record has a missing allele. A genotype ID (when available)
-- is a separate identifier used only for the exact disease lookup in section 2b.
SET @query_scope = 'genotype';
SET @nominal_p_threshold = 0.05;

DROP TEMPORARY TABLE IF EXISTS tmp_group9_query_targets;
CREATE TEMPORARY TABLE tmp_group9_query_targets (
    target_id SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    mgi_id VARCHAR(20) NOT NULL,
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
    ('MGI:88041',   'Apeh',     'Apeh<tm2b(EUCOMM)Hmgu>',     'C57BL/6N',    NULL),
    ('MGI:1889619', 'Cts6',     'Cts6<tm1b(KOMP)Wtsi>',       'C57BL/6N',    NULL),
    ('MGI:88599',   'Cyp2b13',  'Cyp2b13<tm1b(KOMP)Wtsi>',   'C57BL/6N',    NULL),
    ('MGI:1916608', 'Lrrc51',   'Lrrc51<tm1b(EUCOMM)Hmgu>',  'C57BL/6N',    NULL),
    ('MGI:2138319', 'Trp53bp2', 'Trp53bp2<tm1b(EUCOMM)Hmgu>', 'C57BL/6NTac', NULL);


-- 0a. List all observed allele/strain combinations for the assigned MGI IDs.
SELECT
    target.target_id,
    target.gene_symbol,
    target.mgi_id AS mgi_mouse_gene_id,
    p.allele_symbol,
    p.strain_name,
    COUNT(p.analysis_id) AS phenotype_rows,
    COUNT(p.pvalue) AS rows_with_pvalue
FROM tmp_group9_query_targets AS target
LEFT JOIN phenotype_analysis AS p
    ON p.gene_accession_id = target.mgi_id
GROUP BY target.target_id, target.gene_symbol, target.mgi_id, p.allele_symbol, p.strain_name
ORDER BY target.target_id, p.allele_symbol, p.strain_name;

-- 0b. Check the active selection, including targets with no matching rows.
SELECT
    @query_scope AS query_scope,
    target.target_id,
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
GROUP BY target.target_id, target.gene_symbol, target.mgi_id,
         target.allele_symbol, target.strain_name
ORDER BY target.target_id;


-- 1. Phenotype results, p-values, parameter groups, and procedures
SELECT
    target.target_id,
    p.gene_symbol,
    p.gene_accession_id AS mgi_mouse_gene_id,
    p.allele_symbol,
    p.strain_name,
    p.analysis_id,
    p.parameter_id,
    p.parameter_name,
    p.pvalue,
    CASE
        WHEN p.pvalue IS NULL THEN 'NOT SCORED'
        WHEN p.pvalue < @nominal_p_threshold THEN 'NOMINALLY SIGNIFICANT'
        ELSE 'NOT SIGNIFICANT AT NOMINAL THRESHOLD'
    END AS nominal_significance,
    p.mouse_life_stage,
    GROUP_CONCAT(
        DISTINCT pg.group_name
        ORDER BY pg.group_name SEPARATOR ', '
    ) AS parameter_groups,
    GROUP_CONCAT(
        DISTINCT ip.procedure_name
        ORDER BY ip.procedure_name SEPARATOR ', '
    ) AS procedures,
    CASE
        WHEN p.parameter_id IS NULL THEN 'PARAMETER_ID_MISSING'
        WHEN COUNT(ipd.impc_parameter_orig_id) = 0 THEN 'PARAMETER_METADATA_NOT_FOUND'
        WHEN COUNT(ip.impc_parameter_orig_id) = 0 THEN 'PROCEDURE_NOT_FOUND'
        WHEN COUNT(DISTINCT ip.procedure_name) > 1 THEN 'MULTIPLE_PROCEDURE_NAMES'
        ELSE 'MATCHED'
    END AS metadata_status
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
    target.target_id,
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
    target.target_id,
    p.pvalue IS NULL,
    p.pvalue,
    p.analysis_id;


-- 2a. Gene-level disease associations for the configured targets.
SELECT
    target.target_id,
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
ORDER BY target.target_id, di.doid, di.hgnc_id;

-- 2b. Direct genotype-level disease links when an exact genotype ID is supplied.
-- Disease labels are looked up by DOID from the supplied disease information.
SELECT
    target.target_id,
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
ORDER BY target.target_id, links.doid;


-- 3. Bespoke homology through MGI -> candidate mouse Ensembl ID.
-- A pending symbol match is provisional. Always show the mapping review status.
SELECT
    target.target_id,
    target.gene_symbol,
    target.mgi_id AS mgi_mouse_gene_id,
    mapping.ensembl_gene_id AS mouse_ensembl_gene_id,
    mapping.match_method,
    mapping.review_status,
    CASE
        WHEN mapping.ensembl_gene_id IS NULL THEN 'NO STORED MOUSE ENSEMBL MAPPING'
        WHEN r.query_gene_id IS NULL THEN 'NO HOMOLOGY ROW IN SUPPLIED DATA'
        ELSE 'HOMOLOGY ROW FOUND'
    END AS homology_status,
    r.query_gene_id,
    q.gene_name AS query_gene_name,
    r.query_species,
    r.target_gene_id,
    t.gene_name AS target_gene_name,
    r.target_species,
    r.last_common_ancestor,
    r.homology_type,
    r.target_identity_percent
FROM tmp_group9_query_targets AS target
LEFT JOIN mouse_gene_ensembl_candidates AS mapping
    ON mapping.mgi_mouse_gene_id = target.mgi_id
LEFT JOIN homology_relationships AS r
    ON mapping.ensembl_gene_id = r.query_gene_id
    OR mapping.ensembl_gene_id = r.target_gene_id
LEFT JOIN homology_genes AS q
    ON q.ensembl_gene_id = r.query_gene_id
LEFT JOIN homology_genes AS t
    ON t.ensembl_gene_id = r.target_gene_id
ORDER BY target.target_id, r.homology_type, r.query_gene_id, r.target_gene_id;


-- 4. Distinguish symbols present in the dataset from stored candidate mappings.
SELECT
    target.target_id,
    target.gene_symbol,
    (
        SELECT COUNT(*)
        FROM homology_genes AS h
        WHERE h.gene_name = target.gene_symbol
          AND h.species = 'mouse'
    ) AS mouse_entries_with_same_symbol,
    (
        SELECT COUNT(*)
        FROM mouse_gene_ensembl_candidates AS c
        WHERE c.mgi_mouse_gene_id = target.mgi_id
    ) AS stored_mappings,
    (
        SELECT COUNT(*)
        FROM homology_relationships AS r
        WHERE EXISTS (
            SELECT 1
            FROM mouse_gene_ensembl_candidates AS c
            WHERE c.mgi_mouse_gene_id = target.mgi_id
              AND c.ensembl_gene_id IN (r.query_gene_id, r.target_gene_id)
        )
    ) AS homology_rows
FROM tmp_group9_query_targets AS target
ORDER BY target.target_id;

-- 5. Tissue reporting for the same analysis selection from section 1.
SELECT target.target_id, p.gene_accession_id, p.gene_symbol,
       p.allele_symbol, p.strain_name, p.analysis_id,
       tissue.tissue_name, l.lacz_status
FROM tmp_group9_query_targets AS target
JOIN phenotype_analysis AS p
  ON p.gene_accession_id = target.mgi_id
 AND (
     @query_scope = 'gene'
     OR (@query_scope = 'genotype'
         AND p.allele_symbol <=> target.allele_symbol
         AND p.strain_name = target.strain_name)
 )
JOIN phenotype_lacz AS l ON l.analysis_id = p.analysis_id
JOIN lacz_tissues AS tissue ON tissue.tissue_code = l.tissue_code
ORDER BY target.target_id, p.analysis_id, l.tissue_code;

DROP TEMPORARY TABLE tmp_group9_query_targets;
