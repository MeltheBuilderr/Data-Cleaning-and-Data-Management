# Group 9 parameter grouping and review

The coursework requires Weight, Images, and Brain plus at least three groups chosen by the team. Group 9 selected Heart, Blood, and Eye.

## How the groups are stored

The database build populated `parameter_groups` with six groups and `parameter_group_members` with the links between each group and its parameter IDs. A parameter can be assigned to more than one group. The released backup includes both tables.

[03_review_parameter_groups.sql](03_review_parameter_groups.sql) reads these tables after the database has been restored or rebuilt. The script joins each membership to the supplied parameter descriptions, procedure names, and phenotype results using the parameter ID. It produces two results for manual review and leaves the database data unchanged.

## Group assignments and release counts

| Group | Assignment rule | Parameter memberships | Linked phenotype analyses |
| --- | --- | ---: | ---: |
| Weight | Body weight and body mass measurements, including before and after measurements | 12 | 82 |
| Images | Explicit list of imaging parameter IDs from the supplied catalogue | 29 | 0 |
| Brain | Brain-region terms and selected brain-related parameter IDs | 87 | 312 |
| Heart | Cardiac terms and selected ECG and echocardiography parameter IDs | 108 | 1,481 |
| Blood | Haematology measurements, including blood cell counts and related indices | 42 | 1,635 |
| Eye | Selected ophthalmic parameter IDs and terms for the eye, optic nerve, and related structures | 201 | 3,135 |

The six groups contain **479 memberships**. An analysis may appear in more than one group, so the group counts describe coverage within each group.

## Review the results in DBeaver

1. Select the restored Group 9 database as the active schema. Open [03_review_parameter_groups.sql](03_review_parameter_groups.sql) and press **Alt+X** to run both queries.
2. Read the first result grid. It shows one row per membership with the group, parameter ID, catalogue name, procedure, observed phenotype name, and the number of Group 9 analyses that share the parameter ID. Export this grid for manual review.
3. Use the review labels to decide what to check.

   | Review label | Meaning |
   | --- | --- |
   | `CHECK DESCRIPTION` | The supplied parameter description catalogue has no match for that parameter ID. |
   | `NO GROUP 9 ANALYSES` | No Group 9 analysis uses the parameter ID. |
   | `REVIEW GROUP FIT` | Catalogue and analysis information are available for checking whether the membership fits the group. |

   The released backup produced 122 `CHECK DESCRIPTION`, 216 `NO GROUP 9 ANALYSES`, and 141 `REVIEW GROUP FIT` rows. Each membership receives one label.

4. Read the second result grid. It looks for names such as `image`, `imaging`, `X-ray`, and `micro-CT` among observed parameters outside Images. Check the catalogue definition and procedure for any candidate before adding it.
5. For manual review, record the group, parameter ID, decision, reason, and reviewer. Use decisions such as Keep, Remove, Add, or Needs evidence. Apply accepted changes in the database build, then rerun [01_validate_data.sql](01_validate_data.sql) with the updated baseline and export a new backup.

In this release, **Images has 29 catalogue memberships and 0 analyses with those exact parameter IDs**. The second query returned no additional candidates for the terms it searches. The release counts record what the SQL found. Manual sign-off remains a separate step. See the [release validation record](validation/VALIDATION.md) for the restore and integrity checks.
