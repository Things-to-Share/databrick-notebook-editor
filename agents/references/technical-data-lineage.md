# Datamodel : Technical Data Lineage

## Unity Catalog Dedicated Tables

To be able determine the technical data lineage, it is essential to have a clear understanding of the relationships between the source datasets, the transformations applied, and the resulting target datasets. The data model of Unity Catalog dedicated tables provides the necessary structure to capture and represent these relationships effectively.

| Table Name | Description |
|------------|-------------|
| `transformation` | A single data transformation (insert, update, delete, merge, or CTE) that populates a target dataset. A dataset can have multiple transformations (e.g. unions, CTEs, separate insert/update statements). |
| `clause_type` | Lookup table of SQL clause types (e.g. `select`, `from`, `where`, `group by`, `having`) that can be assigned to a `clause`. |
| `clause` | An individual SQL clause (select/from/where/group by/having) belonging to a `transformation`. |
| `target_dataset` | Role entity that marks a `dataset` as the target (output) of one or more transformations. |
| `utilized_dataset` | A dataset used as input (from/join) within a `clause`, including the join type and alias used. |
| `source_dataset` | Role entity that marks a `dataset` as a source (input) used by one or more transformations. |
| `dataset` | Generic registry of every dataset (table/view) known to the lineage model, holding its catalog, schema/table name, type, and nature. |
| `utilized_attribute` | An attribute (column) used within a `clause`, linked to the `utilized_dataset` that supplies it. |
| `source_attribute` | Role entity that marks an `attribute` as a source (input) column used in transformations. |
| `attribute` | Generic registry of every attribute (column) belonging to a `dataset`. |
| `attribute_mapping` | The mapping between a `clause` (e.g. a select item) and the `target_attribute` it populates. |
| `target_attribute` | Role entity that marks an `attribute` as a target (output) column produced by transformations. |

```mermaid
erDiagram
    notebook ||--o{ dataset : "defines"
    dataset ||--o{ dataset : "is cte of"
    dataset ||--o| source_dataset : "has source role"
    dataset ||--o| target_dataset : "has target role"
    dataset ||--o{ attribute : "has"
    attribute ||--o| target_attribute : "has target role"
    attribute ||--o| source_attribute : "has source role"
    target_dataset ||--o{ transformation : "is produced by"
    transformation ||--o{ clause : "contains"
    clause_type ||--o{ clause : "classifies"
    clause ||--o{ utilized_dataset : "references"
    source_dataset ||--o{ utilized_dataset : "is utilized as"
    clause ||--o{ utilized_attribute : "references"
    utilized_dataset ||--o{ utilized_attribute : "exposes"
    source_attribute ||--o{ utilized_attribute : "is utilized as"
    clause ||--o{ attribute_mapping : "produces"
    target_attribute ||--o{ attribute_mapping : "is produced by"

    notebook {
        string notebook_key PK
        string notebook_name
        string notebook_path
    }
    dataset {
        string dataset_key PK
        string dataset_name
        string dataset_type
        string dataset_nature
        string dataset_table_name
        string dataset_table_catalog
        string dataset_cte_of_dataset_key
    }
    source_dataset {
        string dataset_key FK
        string source_dataset_key PK
    }
    target_dataset {
        string dataset_key FK
        string target_dataset_key PK
    }
    attribute {
        string dataset_key FK
        string attribute_key PK
        string attribute_column_id
        string attribute_column_name
        int attribute_ordering
    }
    source_attribute {
        string attribute_key FK
        string source_attribute_key PK
    }
    target_attribute {
        string attribute_key FK
        string target_attribute_key PK
    }
    transformation {
        string target_dataset_key FK
        string transformation_key PK
        string transformation_type
        int transformation_order
        string sql_statement
    }
    clause_type {
        string clause_type_key PK
        int clause_order
        string clause_type_name
    }
    clause {
        string transformation_key FK
        string clause_key PK
        int clause_order
        string clause_type_key FK
        string clause_sql_text
    }
    utilized_dataset {
        string clause_key FK
        string join_type
        string source_dataset_key FK
        string source_dataset_alias
        string utilized_dataset_key PK
    }
    utilized_attribute {
        string utilized_attribute_key PK
        string utilized_dataset_key FK
        string clause_key FK
        string source_attribute_key FK
    }
    attribute_mapping {
        string attribute_mapping_key PK
        string clause_key FK
        string target_attribute_key FK
    }
```
***Entity Relationship Diagram***

### `notebook`

Registry of notebooks where datasets, clauses, and transformations are defined.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `notebook_id`        | Unique identifier of the notebook. | PK | - |
| `notebook_path`      | The path of the notebook. | - | - |
| `notebook_name`      | The name of the notebook (without the file extension). | - | - |
| `notebook_extension` | The file extension of the notebook (e.g., `.sql`, `.py`). | - | - |
| `notebook_language` `| The list of the programming language used in the notebook. | - | - |

#### approach for creating a temporary view for a notebook

Determine the notebook that is being parsed and extract its metadata, including the notebook path, name, extension, and programming language used. This information is crucial for tracking the source of transformations and datasets within the technical data lineage model.

<details><summary><b><i>code snippet</b></i>: <i>for creating a temporary view for a notebook:</i></summary>

```sql
    /* -------- */
    /* Notebook */
    /* -------- */
    create or replace temporary view tmp_notebook as select nbk.notebook_path, nbk.notebook_name, nbk.notebook_extension, nbk.notebook_language from ( values 
        -------------------------------------------------------------------
        (   /* Property name      -- Property Value */
            /* notebook_path      */ '/path/to/notebook1',
            /* notebook_name      */ 'notebook1',
            /* notebook_extension */ '.sql',
            /* notebook_language  */ 'SQL'
        )
        -------------------------------------------------------------------
    ) as nbk (notebook_path, notebook_name, notebook_extension, notebook_language);

```

</details>

### `dataset`

Generic registry of every dataset (table/view) known to the lineage model, regardless of whether it is used as a source, a target, or both. A dataset is not just only the physical table or view, but also a logical entity that can participate in multiple transformations, think of the temporal views, derived tables that are temporary created in a notebook and later dropped, yet still maintaining their transformation. Transformation/Queries themselves may have complext logic that is defined in CTEs (Common Table Expressions) or sub-queries in the FROM/JOIN clauses. Basically everthing that starts with `SELECT` is considered a dataset in the lineage model. This approach ensures that all intermediate and derived datasets are tracked, providing a complete picture of the data flow and dependencies within the system. This comprehensive tracking allows for better impact analysis, debugging, and optimization of data pipelines, as well as ensuring compliance with data governance policies. It also facilitates the identification of redundant or obsolete datasets, enabling more efficient resource management and data lifecycle governance. In essence, the `dataset` entity serves as the cornerstone of the technical data lineage model, capturing both the physical and logical aspects of data assets across the entire data ecosystem. By maintaining this level of granularity, organizations can achieve a high degree of transparency and control over their data assets, ultimately leading to more reliable and trustworthy data-driven decision-making.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `dataset_key` | Unique identifier of the dataset. | PK | - |
| `dataset_table_id` | The Table ID used to uniquely identify the underlying Unity Catalog table/view. | - | - |
| `dataset_name` | The descriptive name of the dataset. | - | - |
| `dataset_type` | The type of dataset, e.g. `table`, `view`, `CTE` or `sub-query`. | - | - |
| `dataset_nature` | The nature of the dataset, e.g. whether it is a `Temporary` or `Persistent` dataset. | - | - |
| `dataset_table_name` | The physical catalog table/view name. | - | - |
| `dataset_table_catalog` | The Unity Catalog catalog name of the dataset. | - | - |
| `dataset_cte_of_dataset_key` | Identifies the dataset that this dataset is a CTE of. | FK | `dataset.dataset_key` |
| `is_target_dataset` | Indicates whether this dataset is used as a target in any transformation. | - | - |
| `is_source_dataset` | Indicates whether this dataset is used as a source in any transformation. | - | - |

#### `source_dataset`

View where `is_source_dataset` is true, representing a role entity that marks a `dataset` as a source (input) used by one or more transformations. This is modeled as a separate role entity to allow for the possibility of a dataset being both a source and a target in different transformations, enabling more complex lineage tracking. bye having a separate column named `target_dataset_key` relationship with the model can maintain naming conventions, giving columns clean purpose and meaning.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `dataset_key` | Identifies the underlying generic dataset. | FK | `dataset.dataset_key` |
| `source_dataset_key` | Unique identifier of this source-dataset role record. | PK | - |

#### `target_dataset`

View where `is_target_dataset` is true, representing a role entity that marks a `dataset` as the target (output) of one or more transformations. A dataset used as a target can later also be used as a source in subsequent transformations (represented separately via `source_dataset`). This is modeled as a separate role entity to allow for the possibility of a dataset being both a source and a target in different transformations, enabling more complex lineage tracking. bye having a separate column named `target_dataset_key` relationship with the model can maintain naming conventions, giving columns clean purpose and meaning.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `dataset_key` | Identifies the underlying generic dataset. | FK | `dataset.dataset_key` |
| `target_dataset_key` | Unique identifier of this target-dataset role record. | PK | - |

### `attribute`

Generic registry of every attribute (column) belonging to a `dataset`, regardless of whether it is used as a source, a target, or both.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `dataset_key` | Identifies the dataset this attribute belongs to. | FK | `dataset.dataset_key` |
| `attribute_key` | Unique identifier of the attribute. | PK | - |
| `attribute_column_id` | The ordinal/technical ID of the column in the underlying table/view. | - | - |
| `attribute_column_name` | The physical column name. | - | - |
| `attribute_ordering` | The ordering position of the attribute/column within its dataset. | - | - |
| `is_target_attribute` | Indicates whether this attribute is used as a target in any transformation. | - | - |
| `is_source_attribute` | Indicates whether this attribute is used as a source in any transformation. | - | - |

#### `source_attribute`

View where is_source_attribute is true, representing a role entity that marks an `attribute` as a source (input) column used in transformations. This is modeled as a separate role entity to allow for the possibility of a dataset being both a source and a target in different transformations, enabling more complex lineage tracking. bye having a separate column named `source_attribute_key` relationship with the model can maintain naming conventions, giving columns clean purpose and meaning.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `attribute_key` | Identifies the underlying generic attribute. | FK | `attribute.attribute_key` |
| `source_attribute_key` | Unique identifier of this source-attribute role record. | PK | - |

#### `target_attribute`

View where is_target_attribute is true, representing a role entity that marks an `attribute` as a target (output) column produced by transformations. This is modeled as a separate role entity to allow for the possibility of a dataset being both a source and a target in different transformations, enabling more complex lineage tracking. bye having a separate column named `target_attribute_key` relationship with the model can maintain naming conventions, giving columns clean purpose and meaning.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `attribute_key` | Identifies the underlying generic attribute. | FK | `attribute.attribute_key` |
| `target_attribute_key` | Unique identifier of this target-attribute role record. | PK | - |

### `transformation`

Represents a single data transformation statement (insert, update, delete, merge, or a CTE) that (de-)populates a target dataset. A target dataset can be populated by multiple transformations (e.g. unions or separate CTEs), the transformations can be related to each other through `transformation_parent_key`, forming a hierarchical structure, allowing for the representation of complex SQL logic such as nested CTEs. Every transformation is uniquely related to a target dataset and can have one and only one dataset as its target. However a target dataset can have one or more transformations populating if unions, merges, updates or deletes are involved.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `target_dataset_key`   | Identifies the `target_dataset` that this transformation populates. | FK | `target_dataset.target_dataset_key` |
| `transformation_key`   | Unique identifier of the transformation. | PK | - |
| `transformation_type`  | The type of transformation, e.g. `create`, `insert`, `update`, `delete`, `merge` or `CTE`. | - | - |
| `transformation_order` | The execution/processing order of the transformation relative to others on the same target dataset. | - | - |
| `is_part_of_union`     | Indicates whether this transformation is part of a union operation. | - | - |
| `union_type`           | If part of a union, specifies the type of union operation (e.g., `union`, `union all`). | - | - |
| `transformation_group` | If transformation belongs to a single SQL statement which contains multiple transformations, this column will contain the group identifier. Think of `unions`, `ctes` or the `when`-clauses of `merge`-statements. | - | - |
| `sql_part_of_transformation` | The raw SQL text of the transformation. | - | - |

### `clause`

Represents an individual SQL clause (select/from/where/group by/having) belonging to a `transformation`. Other clause types like `delete`, `update`, and `merge` are also represented here. But also the FROM clause is treated specially as it can reference multiple source datasets. SELECT clauses are split into individual columns for more granular lineage tracking. `WHERE`, `GROUP BY` and `HAVING` clauses are separated in individuals records.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `transformation_key` | Identifies the transformation this clause belongs to. | FK | `transformation.transformation_key` |
| `clause_key` | Unique identifier of the clause. | PK | - |
| `clause_order` | The ordering of this clause within its transformation, this is based on their appreance in the SQL statement, i.e., the sequence in which the clauses appear in the SQL query. This helps in reconstructing the logical flow of the SQL statement. | - | - |
| `clause_type_key` | Identifies the type of this clause. | FK | `clause_type.clause_type_key` |
| `clause_sql_text` | The raw SQL text of the clause. `Select`-clauses are to be split into individual columns for more granular lineage tracking. `From`-clauses are treated specially as they can reference multiple source datasets, thus are to be split per join type (from, inner-, left-, right- cross- and full- join). `WHERE`-, `GROUP BY` and `HAVING` will get single entries for the `claues`-tablec. | - | - |

### `utilized_dataset`

Represents a dataset used as input (via `from`/join) within a `clause`, including the join type and alias used in the transformation.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `clause_key` | Identifies the clause (typically a `from` clause) in which this dataset is utilized. | FK | `clause.clause_key` |
| `join_type` | The type of join used for this dataset, e.g. `from`, `inner`, `left`, `right`, `full`, `cross`. | - | - |
| `source_dataset_key` | Identifies the source-dataset role record being utilized. | FK | `source_dataset.source_dataset_key` |
| `source_dataset_alias` | The alias used for this dataset in the transformation. | - | - |
| `utilized_dataset_key` | Unique identifier of this utilized-dataset record. | PK | - |

### `utilized_attribute`

Represents an attribute (column) used within a `clause` (e.g. a join condition), linked to the `utilized_dataset` that supplies it.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `utilized_attribute_key` | Unique identifier of this utilized-attribute record. | PK | - |
| `utilized_dataset_key` | Identifies the utilized dataset that supplies this attribute. | FK | `utilized_dataset.utilized_dataset_key` |
| `clause_key` | Identifies the clause in which this attribute is used. | FK | `clause.clause_key` |
| `source_attribute_key` | Identifies the source-attribute role record being utilized. | FK | `source_attribute.source_attribute_key` |

### `attribute_mapping`

Represents the mapping between a `clause` (e.g. a select item) and the `target_attribute` it populates.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `attribute_mapping_key` | Unique identifier of this attribute-mapping record. | PK | - |
| `clause_key` | Identifies the clause (typically a `select` clause) that defines this mapping. | FK | `clause.clause_key` |
| `target_attribute_key` | Identifies the target-attribute role record being populated. | FK | `target_attribute.target_attribute_key` |

### `clause_type`

Lookup table that classifies the kind of SQL clause represented by a `clause` row.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `clause_type_key` | Unique identifier of the clause type. | PK | - |
| `clause_order` | The default/expected ordering of this clause type within a transformation (e.g. from before where before group by). | - | - |
| `clause_type_name` | The name of the clause type, e.g. `select`, `from`, `where`, `group by`, `having`, howerver other clause like `delete`, `update`, `merge` can also exist. | - | - |

## Implementation of Unity Catalog Tables in Databricks

### `information_schema_extented`-schema

The `information_schema_extented`-schema in Unity Catalog contains tables that store metadata about datasets, clauses, attributes, and their relationships. Below are the implementations of these tables in Databricks.

### historical-information

Historical lineage tables are stored in the `information_schema_extented`-schema and are identified by the `_his` postfix on the base table name, for example `dataset_his` and `transformation_his`. These tables store historical changes and versions of datasets, clauses, and attributes. This allows tracking the evolution of the technical data lineage over time. For this purpose the `meta`-columns `meta_valid_from`, `meta_valid_to`, and `meta_is_actual` are used to indicate the validity period and the current status of each record.

The historical table set follows the current-state model one to one: `notebook_his`, `dataset_his`, `source_dataset_his`, `target_dataset_his`, `attribute_his`, `source_attribute_his`, `target_attribute_his`, `clause_type_his`, `transformation_his`, `clause_his`, `utilized_dataset_his`, `utilized_attribute_his`, and `attribute_mapping_his`.

## AI Guidelines

These are the guidelines for the AI agent to follow when parsing SQL statements and extracting technical data lineage information from notebooks.

### 1. Notebook

Determine the notebook that is being parsed and extract its metadata, including the notebook path, name, extension, and programming language used. This information is crucial for tracking the source of transformations and datasets within the technical data lineage model.

example SQL statement for creating a temporary view for a notebook:

```sql
    /* -------- */
    /* Notebook */
    /* -------- */
    create or replace temporary view tmp_notebook as select nbk.notebook_path, nbk.notebook_name, nbk.notebook_extension, nbk.notebook_language from ( values 
        -------------------------------------------------------------------
        (
            /* notebook_path      */ '/path/to/notebook1',
            /* notebook_name      */ 'notebook1',
            /* notebook_extension */ '.sql',
            /* notebook_language  */ 'SQL'
        )
        -------------------------------------------------------------------
    ) as nbk (notebook_path, notebook_name, notebook_extension, notebook_language);

```

### 1. Dataset(s)

This includes their catalog, schema, and table names. Also identify CTEs (Common Table Expressions) and their relationships to the source datasets. for each dataset, determine whether it is a source and/or target dataset in the transformations. for CTEs the catalog and schema are left empty, for the CTE only is avialable in runtime. the goes for `temporary view`-objects, they are only available in runtime and thus have no catalog or schema. The following attributes are to be determined for each dataset:
    - ***dataset_nature***:<br>**inbound** (if dataset is used as source only and not from other schema then default to source),<br>**persistent** (if populated in  notebook and does not start with `tmp_` or `cte_`. If it starts with `tmp_` or `cte_` add warning record to modelling warnings, if table and is not removed in the notebook or later notebook that is part of same job, add modeling warning),<br>**temporary** (if populated in notebook and starts with `tmp_` or is defined as `temporary view`),<br>**cte** (if defined in as part of `with`-statement, should start with `cte_`. If not start with `cte_` then add warning record to modelling warnings. have a `dataset_cte_of_dataset_key` pointing to the source dataset).
    - ***dataset_type***:<br>**table** (if dataset is a table),<br>**view** (if dataset is a view),<br>**cte** (if dataset is a CTE).
    - ***dataset_table_name***: The name of the table associated with the dataset.
    - ***dataset_table_catalog***: The catalog of the table associated with the dataset, IF non is found directly determine it from the `use catalog` statement. alternatively use sql statment `select current_catalog()` to determine the catalog.
    - ***dataset_table_schema***: The schema of the table associated with the dataset, IF non is found directly determine it from the `use schema` statement; alternatively use sql statment `select current_schema()` to determine the schema.
    - ***dataset_cte_of_dataset_key***: If the dataset is a CTE, this column will contain the `dataset_key` of the source dataset that the CTE is derived from. If the dataset is not a CTE, this column will be null.
    - ***is_target_dataset***: A boolean indicating whether the dataset is used as a target in any transformation.
    - ***is_source_dataset***: A boolean indicating whether the dataset is used as a source in any transformation.

Generate SQL statement:

```sql
    /* -------- */
    /* Datasets */
    /* -------- */
    create or replace temporary view tmp_dataset as select dst.dataset_key, dst.dataset_name, dst.dataset_type, dst.dataset_nature, dst.dataset_table_name, dst.dataset_table_catalog, dst.dataset_table_schema, dst.dataset_cte_of_dataset_key, dst.is_target_dataset, dst.is_source_dataset from ( values 
            -------------------------------------------------------------------
            (
                /* dataset_key                */ 1,
                /* dataset_name               */ 'dataset1',
                /* dataset_type               */ 'table',
                /* dataset_nature             */ 'inbound',
                /* dataset_table_name         */ 'table1',
                /* dataset_table_catalog      */ 'catalogx',
                /* dataset_table_schema       */ 'schemax',
                /* dataset_cte_of_dataset_key */ null,
                /* is_target_dataset          */ false,
                /* is_source_dataset          */ true
            ),
            (
                /* dataset_key                */ 2,
                /* dataset_name               */ 'dataset2',
                /* dataset_type               */ 'view',
                /* dataset_nature             */ 'persistent',
                /* dataset_table_name         */ 'view2',
                /* dataset_table_catalog      */ 'catalog2',
                /* dataset_table_schema       */ 'schema2',
                /* dataset_cte_of_dataset_key */ null,
                /* is_target_dataset          */ true,
                /* is_source_dataset          */ true
            ),
            (
                /* dataset_key                */ 3,
                /* dataset_name               */ 'dataset3',
                /* dataset_type               */ 'view',
                /* dataset_nature             */ 'temporary',
                /* dataset_table_name         */ 'tmp_view3',
                /* dataset_table_catalog      */ 'catalog2',
                /* dataset_table_schema       */ 'schema2',
                /* dataset_cte_of_dataset_key */ null,
                /* is_target_dataset          */ true,
                /* is_source_dataset          */ true
            ),
            (
                /* dataset_key                */ 4,
                /* dataset_name               */ 'dataset4',
                /* dataset_type               */ 'cte',
                /* dataset_nature             */ 'cte',
                /* dataset_table_name         */ 'cte_dataset4',
                /* dataset_table_catalog      */ 'catalog1',
                /* dataset_table_schema       */ 'schema1',
                /* dataset_cte_of_dataset_key */ 1,
                /* is_target_dataset          */ false,
                /* is_source_dataset          */ false
            ),
            (
                /* dataset_key                */ 5,
                /* dataset_name               */ 'dataset5',
                /* dataset_type               */ 'cte',
                /* dataset_nature             */ 'cte',
                /* dataset_table_name         */ 'cte_dataset5',
                /* dataset_table_catalog      */ 'catalog2',
                /* dataset_table_schema       */ 'schema2',
                /* dataset_cte_of_dataset_key */ 2,
                /* is_target_dataset          */ false,
                /* is_source_dataset          */ false
            ),
            (
                /* dataset_key                */ 6,
                /* dataset_name               */ 'dataset6',
                /* dataset_type               */ 'table',
                /* dataset_nature             */ 'persistent',
                /* dataset_table_name         */ 'table6',
                /* dataset_table_catalog      */ 'catalog3',
                /* dataset_table_schema       */ 'schema3',
                /* dataset_cte_of_dataset_key */ null,
                /* is_target_dataset          */ true,
                /* is_source_dataset          */ true
            )
            -------------------------------------------------------------------
        ) as dst (dataset_key, dataset_name, dataset_type, dataset_nature, dataset_table_name, dataset_table_catalog, dataset_table_schema, dataset_cte_of_dataset_key, is_target_dataset, is_source_dataset);
```

### 3. Attributes

For each dataset, determine the attributes (columns) that belong to it. This includes their names, types, and ordering within the dataset. Additionally, identify whether each attribute is used as a source or target in any transformation. This information is crucial for understanding how data flows through the transformations and how individual columns are utilized in the lineage model.

### 2. transformations

For each dataset that is populated in the notebook, should be maked as a target dataset. Determine the transformations that populate the target dataset, including the type of transformation (create, insert, update, delete, merge, or CTE) and the SQL statement associated with it. Additionally, determine the execution order of transformations relative to others on the same target dataset. This information is crucial for understanding how data flows through the notebook and how different transformations interact with each other.
If transformation can be spilt up into multiple parts like for an union (all), a transformation is add per union part. A identifier is added to the transformation to group them together. The `transformation_group` column will be used for this purpose. The `is_part_of_union` and `union_type` must also be utilized. Should the transformation be a CTE, the `transformation_group` will be used to group the CTE with its parent transformation. The `transformation_order` will be used to indicate the order of execution of transformations relative to others on the same target dataset. This is particularly relevant for complex SQL statements that involve unions, CTEs, or the `when`-clauses of `merge` statements. The `sql_part_of_transformation` column will contain the raw SQL text of the transformation, allowing for a complete understanding of the logic and operations being performed.

Generate SQL statement:

```sql
    /* --------------- */
    /* Transformations */
    /* --------------- */
    create or replace temporary view tmp_transformation as select  trn.target_dataset_key, trn.transformation_key, trn.transformation_type, trn.transformation_order, trn.is_part_of_union, trn.union_type, trn.transformation_group, trn.sql_part_of_transformation from ( values 
        -------------------------------------------------------------------
            (
                /* target_dataset_key         */ 1,
                /* transformation_key         */ 'transf1',
                /* transformation_type        */ 'insert',
                /* transformation_order       */ 1,
                /* is_part_of_union           */ false,
                /* union_type                 */ null,
                /* transformation_group       */ null,
                /* sql_part_of_transformation */ 'SELECT * FROM dataset2'
            ),
            (   /* target_dataset_key         */ 2,
                /* transformation_key         */ 'transf2',
                /* transformation_type        */ 'insert',
                /* transformation_order       */ 1,
                /* is_part_of_union           */ false,
                /* union_type                 */ null,
                /* transformation_group       */ null,
                /* sql_part_of_transformation */ 'INSERT INTO dataset2 SELECT * FROM dataset3'
            ),
            (   /* target_dataset_key         */ 3,
                /* transformation_key         */ 'transf3',
                /* transformation_type        */ 'insert',
                /* transformation_order       */ 1,
                /* is_part_of_union           */ true,
                /* union_type                 */ 'union all',
                /* transformation_group       */ 'group1',
                /* sql_part_of_transformation */ 'SELECT * FROM dataset4'
            ),
            (   /* target_dataset_key         */ 3,
                /* transformation_key         */ 'transf4',
                /* transformation_type        */ 'insert',
                /* transformation_order       */ 2,
                /* is_part_of_union           */ true,
                /* union_type                 */ 'union all',
                /* transformation_group       */ 'group1',
                /* sql_part_of_transformation */ 'SELECT * FROM dataset6'
            ),
            (   /* target_dataset_key         */ 5,
                /* transformation_key         */ 'transf5',
                /* transformation_type        */ 'cte',
                /* transformation_order       */ 1,
                /* is_part_of_union           */ false,
                /* union_type                 */ null,
                /* transformation_group       */ null,
                /* sql_part_of_transformation */ 'WITH cte_dataset4 AS (SELECT * FROM dataset8) INSERT INTO dataset4 SELECT * FROM cte_dataset4'
            ),
            (   /* target_dataset_key         */ 6,
                /* transformation_key         */ 'transf6',
                /* transformation_type        */ 'cte',
                /* transformation_order       */ 2,
                /* is_part_of_union           */ false,
                /* union_type                 */ null,
                /* transformation_group       */ null,
                /* sql_part_of_transformation */ 'WITH cte_dataset5 AS (SELECT * FROM dataset9) INSERT INTO dataset5 SELECT * FROM cte_dataset5'
            )
        -------------------------------------------------------------------
        ) as trn (target_dataset_key, transformation_key, transformation_type, transformation_order, is_part_of_union, union_type, transformation_group, sql_part_of_transformation);
```
