USE impc_mouse_phenotype_repro_test;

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
LEFT JOIN parameter_group_members AS pgm
    ON pgm.parameter_id = p.parameter_id
LEFT JOIN parameter_groups AS pg
    ON pg.parameter_group_id = pgm.parameter_group_id
LEFT JOIN impc_parameter_description AS ipd
    ON ipd.parameter_id = p.parameter_id
LEFT JOIN impc_procedure AS ip
    ON ip.impc_parameter_orig_id = ipd.impc_parameter_orig_id
WHERE p.gene_accession_id IN (
    'MGI:88041',     -- Apeh
    'MGI:1889619',   -- Cts6
    'MGI:88599',     -- Cyp2b13
    'MGI:1916608',   -- Lrrc51
    'MGI:2138319'    -- Trp53bp2
)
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


-- 2. Disease associations for the five query genes
SELECT DISTINCT
    p.gene_symbol,
    p.gene_accession_id AS mgi_mouse_gene_id,
    CASE
        WHEN di.disease_information_id IS NULL
            THEN 'No disease association found'
        ELSE 'Disease association found'
    END AS disease_link_status,
    di.hgnc_id,
    d.*
FROM (
    SELECT DISTINCT gene_symbol, gene_accession_id
    FROM phenotype_analysis
    WHERE gene_accession_id IN (
        'MGI:88041',
        'MGI:1889619',
        'MGI:88599',
        'MGI:1916608',
        'MGI:2138319'
    )
) AS p
LEFT JOIN disease_information AS di
    ON di.mgi_mouse_gene_id = p.gene_accession_id
LEFT JOIN diseases AS d
    ON d.doid = di.doid
ORDER BY p.gene_symbol;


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



