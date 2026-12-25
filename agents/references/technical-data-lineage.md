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

<details open id="mermaid"><summary><b><i>Entity Relationship Diagram</b></i></summary>

```mermaid
erDiagram
    direction LR
    
    nbk ||--o{ dst : "defines"
    dst ||--o{ dst : "is cte of"
    dst ||--o| sds : "has source role"
    dst ||--o| tds : "has target role"
    dst ||--o{ att : "has"
    att ||--o| tat : "has target role"
    att ||--o| sat : "has source role"
    tds ||--o{ tfm : "is produced by"
    tfm ||--o{ cls : "contains"
    clt ||--o{ cls : "classifies"
    cls ||--o{ uds : "references"
    sds ||--o{ uds : "is utilized as"
    cls ||--o{ uat : "references"
    uds ||--o{ uat : "exposes"
    sat ||--o{ uat : "is utilized as"
    cls ||--o{ map : "produces"
    tat ||--o{ map : "is produced by"

    nbk["<a href="#notebook"><b>notebook</b></a>"] {
        string notebook_key PK
        string notebook_name
        string notebook_path
    }
    dst["<a href="#dataset"><b>dataset</b></a>"] {
        string dataset_key PK
        string dataset_name
        string dataset_type
        string dataset_nature
        string dataset_table_name
        string dataset_table_catalog
        string dataset_cte_of_dataset_key
    }
    sds["<a href="#source_dataset"><b>source_dataset</b></a><i> (view)</i>"]:::view {
        string dataset_key FK
        string source_dataset_key PK
    }
    tds["<a href="#target_dataset"><b>target_dataset</b></a><i> (view)</i>"]:::view {
        string dataset_key FK
        string target_dataset_key PK
    }
    att["<a href="#attribute"><b>attribute</b></a>"] {
        string dataset_key FK
        string attribute_key PK
        string attribute_column_id
        string attribute_column_name
        int attribute_ordering
    }
    sat["<a href="#source_attribute"><b>source_attribute</b></a><i> (view)</i>"]:::view {
        string attribute_key FK
        string source_attribute_key PK
    }
    tat["<a href="#target_attribute"><b>target_attribute</b></a><i> (view)</i>"]:::view {
        string attribute_key FK
        string target_attribute_key PK
    }
    tfm["<a href="#transformation"><b>transformation</b></a>"] {
        string target_dataset_key FK
        string transformation_key PK
        string transformation_type
        int transformation_order
        string sql_statement
    }
    clt["<a href="#clause_type"><b>clause_type</b></a>"] {
        string clause_type_key PK
        int clause_order
        string clause_type_name
    }
    cls["<a href="#clause"><b>clause</b></a>"] {
        string transformation_key FK
        string clause_key PK
        int clause_order
        string clause_type_key FK
        string clause_sql_text
    }
    uds["<a href="#utilized_dataset"><b>utilized_dataset</b></a>"] {
        string clause_key FK
        string join_type
        string source_dataset_key FK
        string source_dataset_alias
        string utilized_dataset_key PK
    }
    uat["<a href="#utilized_attribute"><b>utilized_attribute</b></a>"] {
        string utilized_attribute_key PK
        string utilized_dataset_key FK
        string clause_key FK
        string source_attribute_key FK
    }
    map["<a href="#attribute_mapping"><b>attribute_mapping</b></a>"] {
        string attribute_mapping_key PK
        string clause_key FK
        string target_attribute_key FK
    }

classDef table stroke-width:3px
classDef view  stroke-width:3px,stroke-dasharray: 1 1
```

</details>

<a id="notebook"/>

### [`notebook`](#mermaid)

Registry of notebooks where datasets, clauses, and transformations are defined.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `notebook_id`        | Unique identifier of the notebook. | PK | - |
| `notebook_path`      | The path of the notebook. | - | - |
| `notebook_name`      | The name of the notebook (without the file extension). | - | - |
| `notebook_extension` | The file extension of the notebook (e.g., `.sql`, `.py`). | - | - |
| `notebook_language` `| The list of the programming language used in the notebook. | - | - |

#### Approach for creating a temporary view for a `Notebook`

1. **Identify the notebook.** Determine the notebook that is being parsed.

2. **Extract the notebook path.** Capture the complete path of the notebook file.

3. **Extract the notebook name.** Capture the notebook file name without the file extension.

4. **Extract the notebook metadata.** Determine the file extension and the programming language used by the notebook.

5. **Generate the temporary view.** Create or replace `tmp_notebook` with the extracted `notebook_path`, `notebook_name`, `notebook_extension`, and `notebook_language` values.

    <details><summary><b><i>code snippet</b></i>: <i>for creating a temporary view for a notebook:</i></summary>

    ```sql
        /* -------- */
        /* Notebook */
        /* -------- */
        create or replace temporary view tmp_notebook AS select nbk.notebook_path, nbk.notebook_name, nbk.notebook_extension, nbk.notebook_language from ( values 
            -------------------------------------------------------------------
            (   /* Property name      -- Property Value */
                /* notebook_path      */ '/path/to/notebook1',
                /* notebook_name      */ 'notebook1',
                /* notebook_extension */ '.sql',
                /* notebook_language  */ 'SQL'
            )
            -------------------------------------------------------------------
        ) AS nbk (notebook_path, notebook_name, notebook_extension, notebook_language);

    ```

    </details>

### [`dataset`](#mermaid)

Generic registry of every dataset (table/view) known to the lineage model, regardless of whether it is used as a source, a target, or both. A dataset is not just only the physical table or view, but also a logical entity that can participate in multiple transformations, think of the temporal views, derived tables that are temporary created in a notebook and later dropped, yet still maintaining their transformation. Transformation/Queries themselves may have complext logic that is defined in CTEs (Common Table Expressions) or sub-queries in the FROM/JOIN clauses. Basically everthing that starts with `SELECT` is considered a dataset in the lineage model. This approach ensures that all intermediate and derived datasets are tracked, providing a complete picture of the data flow and dependencies within the system. This comprehensive tracking allows for better impact analysis, debugging, and optimization of data pipelines, as well as ensuring compliance with data governance policies. It also facilitates the identification of redundant or obsolete datasets, enabling more efficient resource management and data lifecycle governance. In essence, the `dataset` entity serves as the cornerstone of the technical data lineage model, capturing both the physical and logical aspects of data assets across the entire data ecosystem. By maintaining this level of granularity, organizations can achieve a high degree of transparency and control over their data assets, ultimately leading to more reliable and trustworthy data-driven decision-making.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `dataset_key` | Unique identifier of the dataset. | PK | - |
| `dataset_table_id` | The Table ID used to uniquely identify the underlying Unity Catalog table/view. | - | - |
| `dataset_name` | The descriptive name of the dataset. | - | - |
| `dataset_type` | The type of dataset, e.g. `table`, `view`, `cte` or `sub-query`.<br><br>***table***: If the dataset is a physical table, if this cannot be directly de-duced from the notebook, and also not from notebooks with in the same src-folder structure, utilized Unity Catalog `system.information_schema.table`;<br><br>***view***: If the dataset is a physical view, if this cannot be directly de-duced from the notebook, and also not from notebooks with in the same src-folder structure, utilized Unity Catalog `system.information_schema.table`; | - | - |
| `dataset_nature` | The nature of the dataset, e.g. whether it is a `Inbound`, `Temporary` or `Persistent` dataset.<br><br>***inbound***: if dataset is used as source only, mean it is NOT populated or updated in the notebook being parsed. Next to being directly referenced, if is commen pattern to `create or replace (temporary) view` or `create or replace table` in the notebook, these `temporary`-table/view object are dropped in the notebook self or in a related notebook as being part of a job. If naming convention are followed these start with `get_` or `inb_` as prefix. This practice lead to shorter names, catalog and schema can then be omitted, with clean queries as a result, especialy when `inbound`-dataset are referenced multiple times in the notebook. The `inbound`-datasets are typically used as source datasets for transformations, and they are not modified or created within the notebook itself. Filtering is allowed and `temporary` persisting them as well perfomance improvements;<br><br>***persistent***: is a table or view that should remain after the processing is done, these datasets should NOT start with `get_`, `inb_`, `tmp_` or `cte_`, for these prefixes have other purposes. Next these should be created or updated in the notebook, e.g. they are target `datasets`. If dataset with previously mentioned prefixes, have NOT clean clean up operation to remove them, then add warning record to modelling warnings;<br><br>***temporary***: These are dataset with the prefix `tmp_` or `cte_`, regardsless if it is a table or (temporary) view. should a `temporary view` be created without this prefix, then add warning record to modelling warnings. Should a `view` or `table` be created with this prefix and NOT be removed in clean up operation, then add warning record to modelling warnings. These datasets are typically used as intermediate datasets in transformations, and they are not intended to persist beyond the scope of the notebook execution. Dataset that start with `cte` should always be part of a `with`-statement and thus only exist during runtime of the notebook. Should a table or view be created with the prefix `cte_` and NOT be part of a `with`-statement, then add warning record to modelling warnings.| - | - |
| `dataset_table_name` | The physical catalog table/view name.  | - | - |
| `dataset_table_scehma` | The physical catalog schema name; The schema of the table associated with the dataset, IF non is found directly determine it from the `use schema` statement; alternatively use sql statment `select current_schema()` to determine the schema. Should the `dataset_type` be `cte` of `sub-query` not value is required.  | - | - |
| `dataset_table_catalog` | The Unity Catalog catalog name of the dataset; The catalog of the table associated with the dataset, IF non is found directly determine it from the `use catalog` statement. alternatively use sql statment `select current_catalog()` to determine the catalog. Should the `dataset_type` be `cte` of `sub-query` not value is required. | - | - |
| `dataset_cte_of_dataset_key` | Identifies the dataset that this dataset is a CTE of. | FK | `dataset.dataset_key` |
| `is_target_dataset` | Indicates whether this dataset is used as a target in any transformation. | - | - |
| `is_source_dataset` | Indicates whether this dataset is used as a source in any transformation. | - | - |

#### Approach for creating a temporary view for a `datasets`

1. **Inventory the datasets.** Identify every table and view referenced by the notebook and create a dataset entry for each one. Record the dataset name and retain it for the lineage analysis.

2. **Analyze transformations.** Review all SQL statements that create, populate, update, insert into, merge into, or otherwise transform datasets. Use the transformations to determine how data flows between source and target datasets.

3. **Add CTE datasets.** For every `WITH` statement, add each defined CTE to the dataset list. Set `dataset_cte_of_dataset_key` to the key of the parent dataset when the CTE is derived from that dataset.

4. **Add sub-query datasets.** For every sub-query used by a transformation, add it to the dataset list. Set `dataset_cte_of_dataset_key` to the key of the parent dataset when the sub-query is derived from that dataset.

5. **Classify each dataset.** Determine `dataset_type` as `table`, `view`, `cte`, or `sub-query`. Determine `dataset_nature` from the dataset's naming convention and usage, such as `inbound`, `temporary`, or `persistent`.

6. **Resolve the physical location.** Populate `dataset_table_name`, `dataset_table_schema`, and `dataset_table_catalog` for each physical table or view. Use explicit catalog and schema declarations first, and fall back to the notebook context or Unity Catalog defaults only when necessary.

7. **Set dataset roles.** Determine whether each dataset is used as a source or target in a transformation. Populate `is_source_dataset` and `is_target_dataset` accordingly.

8. **Create the temporary view.** Generate a SQL statement that creates a temporary view containing all datasets with their metadata. This view will serve as the basis for lineage analysis and further processing.

    <details><summary><b><i>code snippet</b></i>: <i>for creating a temporary view for a notebook:</i></summary>

    ```sql
        /* -------- */
        /* Datasets */
        /* -------- */
        create or replace temporary view tmp_dataset AS select dst.dataset_key, dst.dataset_name, dst.dataset_type, dst.dataset_nature, dst.dataset_table_name, dst.dataset_table_catalog, dst.dataset_table_schema, dst.dataset_cte_of_dataset_key, dst.is_target_dataset, dst.is_source_dataset from ( values 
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
            ) AS dst (dataset_key, dataset_name, dataset_type, dataset_nature, dataset_table_name, dataset_table_catalog, dataset_table_schema, dataset_cte_of_dataset_key, is_target_dataset, is_source_dataset);
    ```

    </details>

#### [`source_dataset`](#mermaid)

View where `is_source_dataset` is true, representing a role entity that marks a `dataset` as a source (input) used by one or more transformations. This is modeled as a separate role entity to allow for the possibility of a dataset being both a source and a target in different transformations, enabling more complex lineage tracking. bye having a separate column named `target_dataset_key` relationship with the model can maintain naming conventions, giving columns clean purpose and meaning.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `dataset_key` | Identifies the underlying generic dataset. | FK | `dataset.dataset_key` |
| `source_dataset_key` | Unique identifier of this source-dataset role record. | PK | - |

#### [`target_dataset`](#mermaid)

View where `is_target_dataset` is true, representing a role entity that marks a `dataset` as the target (output) of one or more transformations. A dataset used as a target can later also be used as a source in subsequent transformations (represented separately via `source_dataset`). This is modeled as a separate role entity to allow for the possibility of a dataset being both a source and a target in different transformations, enabling more complex lineage tracking. bye having a separate column named `target_dataset_key` relationship with the model can maintain naming conventions, giving columns clean purpose and meaning.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `dataset_key` | Identifies the underlying generic dataset. | FK | `dataset.dataset_key` |
| `target_dataset_key` | Unique identifier of this target-dataset role record. | PK | - |

### [`attribute`](#mermaid)

Generic registry of every attribute (column) belonging to a `dataset`, regardless of whether it is used as a source, a target, or both.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `dataset_key` | Identifies the dataset this attribute belongs to. | FK | `dataset.dataset_key` |
| `attribute_key` | Unique identifier of the attribute. | PK | - |
| `attribute_column_name` | The physical column name. | - | - |
| `attribute_ordering` | The ordering position of the attribute/column within its dataset. | - | - |
| `is_target_attribute` | Indicates whether this attribute is used as a target in any transformation. | - | - |
| `is_source_attribute` | Indicates whether this attribute is used as a source in any transformation. | - | - |

#### Approach for creating a temporary view for `attributes`

1. **Identify the attributes.** Review every dataset in `tmp_dataset` and identify the columns used or produced by its SQL transformations.

2. **Map attributes to datasets.** Create one attribute record for every physical or derived column and set `dataset_key` to the key of its parent dataset.

3. **Assign attribute keys.** Generate a unique `attribute_key` for each attribute record.

4. **Resolve physical column metadata.** Populate `attribute_column_name` with its physical column name.

5. **Set attribute ordering.** Populate `attribute_ordering` with the column's position in the dataset, starting with the first column in the desired ordering sequence.

6. **Determine source attributes.** Set `is_source_attribute` to `true` when the column is read by a transformation, such as in a `FROM`, `JOIN`, `WHERE`, `SELECT`, `GROUP BY`, or `HAVING` clause.

7. **Determine target attributes.** Set `is_target_attribute` to `true` when the column is created or updated by a transformation, such as in an `INSERT`, `UPDATE`, `MERGE`, CTE output, sub-query output or the `SELECT`-clause of a `create table/view as select`-statement.

8. **Generate the temporary view.** Create or replace `tmp_attribute` with all attribute metadata and source/target indicators.

    <details><summary><b><i>code snippet</b></i>: <i>for creating a temporary view for attributes:</i></summary>

    ```sql
        /* ---------- */
        /* Attributes */
        /* ---------- */
        create or replace temporary view tmp_attribute AS
        select
            att.dataset_key,
            att.attribute_key,
            att.attribute_column_name,
            att.attribute_ordering,
            att.is_target_attribute,
            att.is_source_attribute
        from (
            values
                (
                    /* dataset_key          */ 1,
                    /* attribute_key        */ 1001,
                    /* attribute_column_name*/ 'customer_id',
                    /* attribute_ordering   */ 1,
                    /* is_target_attribute  */ false,
                    /* is_source_attribute  */ true
                ),
                (
                    /* dataset_key          */ 2,
                    /* attribute_key        */ 2001,
                    /* attribute_column_name*/ 'customer_id',
                    /* attribute_ordering   */ 1,
                    /* is_target_attribute  */ true,
                    /* is_source_attribute  */ true
                )
        ) AS att (
            dataset_key,
            attribute_key,
            attribute_column_id,
            attribute_column_name,
            attribute_ordering,
            is_target_attribute,
            is_source_attribute
        );
    ```

    </details>

#### [`source_attribute`](#mermaid)

View where is_source_attribute is true, representing a role entity that marks an `attribute` as a source (input) column used in transformations. This is modeled as a separate role entity to allow for the possibility of a dataset being both a source and a target in different transformations, enabling more complex lineage tracking. bye having a separate column named `source_attribute_key` relationship with the model can maintain naming conventions, giving columns clean purpose and meaning.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `attribute_key` | Identifies the underlying generic attribute. | FK | `attribute.attribute_key` |
| `source_attribute_key` | Unique identifier of this source-attribute role record. | PK | - |

#### [`target_attribute`](mermaid)

View where is_target_attribute is true, representing a role entity that marks an `attribute` as a target (output) column produced by transformations. This is modeled as a separate role entity to allow for the possibility of a dataset being both a source and a target in different transformations, enabling more complex lineage tracking. bye having a separate column named `target_attribute_key` relationship with the model can maintain naming conventions, giving columns clean purpose and meaning.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `attribute_key` | Identifies the underlying generic attribute. | FK | `attribute.attribute_key` |
| `target_attribute_key` | Unique identifier of this target-attribute role record. | PK | - |

### [`transformation`](#mermaid)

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

#### Approach for creating a temporary view for `transformations`

1. **Identify target transformations.** Review every SQL statement that creates, inserts, updates, deletes, merges, or otherwise populates a target dataset.

2. **Map transformations to target datasets.** Resolve the target table or view and set `target_dataset_key` to the key of the corresponding target-dataset role record.

3. **Assign transformation keys.** Generate a unique `transformation_key` for each identified transformation.

4. **Determine the transformation type.** Set `transformation_type` to `create`, `insert`, `update`, `delete`, `merge`, `cte`, or another value supported by the lineage model. Preserve the original SQL statement type.

5. **Set processing order.** Assign `transformation_order` according to the transformation's execution or processing position for the target dataset. Start at `1` unless another existing sequence is required.

6. **Identify unions.** Set `is_part_of_union` to `true` when the transformation belongs to a `UNION` or `UNION ALL` operation. Set `union_type` to `union` or `union all` for those transformations and leave it as `null` otherwise.

7. **Set the transformation group.** Assign `transformation_group` to transformations that belong to the same SQL statement or logical group, such as CTE branches, union branches, or `MERGE` `WHEN` clauses. Otherwise set it to `null`.

8. **Preserve the transformation SQL.** Populate `sql_part_of_transformation` with the exact SQL fragment that implements the transformation, while preserving important formatting and identifiers.

9. **Generate the temporary view.** Create or replace `tmp_transformation` with the target dataset, key, type, order, union metadata, group, and SQL text fields.

    <details><summary><b><i>code snippet</b></i>: <i>for creating a temporary view for transformations:</i></summary>

    ```sql
        /* --------------- */
        /* Transformations */
        /* --------------- */
        create or replace temporary view tmp_transformation AS
        select
            trn.target_dataset_key,
            trn.transformation_key,
            trn.transformation_type,
            trn.transformation_order,
            trn.is_part_of_union,
            trn.union_type,
            trn.transformation_group,
            trn.sql_part_of_transformation
        from (
            values
            -------------------------------------------------------------------
                (
                    /* target_dataset_key         */ 1,
                    /* transformation_key         */ 1001,
                    /* transformation_type        */ 'insert',
                    /* transformation_order       */ 1,
                    /* is_part_of_union           */ false,
                    /* union_type                 */ null,
                    /* transformation_group       */ null,
                    /* sql_part_of_transformation */ 'SELECT * FROM dataset2'
                ),
                (
                    /* target_dataset_key         */ 2,
                    /* transformation_key         */ 1002,
                    /* transformation_type        */ 'insert',
                    /* transformation_order       */ 1,
                    /* is_part_of_union           */ false,
                    /* union_type                 */ null,
                    /* transformation_group       */ null,
                    /* sql_part_of_transformation */ 'SELECT * FROM dataset3'
                ),
                (
                    /* target_dataset_key         */ 3,
                    /* transformation_key         */ 1003,
                    /* transformation_type        */ 'insert',
                    /* transformation_order       */ 1,
                    /* is_part_of_union           */ true,
                    /* union_type                 */ 'union all',
                    /* transformation_group       */ 'group1',
                    /* sql_part_of_transformation */ 'SELECT * FROM dataset4'
                ),
                (
                    /* target_dataset_key         */ 3,
                    /* transformation_key         */ 1004,
                    /* transformation_type        */ 'insert',
                    /* transformation_order       */ 2,
                    /* is_part_of_union           */ true,
                    /* union_type                 */ 'union all',
                    /* transformation_group       */ 'group1',
                    /* sql_part_of_transformation */ 'SELECT * FROM dataset6'
                ),
                (
                    /* target_dataset_key         */ 5,
                    /* transformation_key         */ 1005,
                    /* transformation_type        */ 'cte',
                    /* transformation_order       */ 1,
                    /* is_part_of_union           */ false,
                    /* union_type                 */ null,
                    /* transformation_group       */ null,
                    /* sql_part_of_transformation */ 'SELECT * FROM dataset8'
                ),
                (
                    /* target_dataset_key         */ 6,
                    /* transformation_key         */ 1006,
                    /* transformation_type        */ 'cte',
                    /* transformation_order       */ 2,
                    /* is_part_of_union           */ false,
                    /* union_type                 */ null,
                    /* transformation_group       */ null,
                    /* sql_part_of_transformation */ 'SELECT * FROM dataset9'
                ),
                (
                    /* target_dataset_key         */ 7,
                    /* transformation_key         */ 1007,
                    /* transformation_type        */ 'update',
                    /* transformation_order       */ 1,
                    /* is_part_of_union           */ false,
                    /* union_type                 */ null,
                    /* transformation_group       */ null,
                    /* sql_part_of_transformation */ 'UPDATE dataset7 SET status = dataset10.status FROM dataset10 WHERE dataset7.id = dataset10.id'
                ),
                (
                    /* target_dataset_key         */ 8,
                    /* transformation_key         */ 1008,
                    /* transformation_type        */ 'merge',
                    /* transformation_order       */ 1,
                    /* is_part_of_union           */ false,
                    /* union_type                 */ null,
                    /* transformation_group       */ 'merge_group1',
                    /* sql_part_of_transformation */ 'MERGE INTO dataset8 AS target USING dataset11 AS source ON target.id = source.id WHEN MATCHED THEN UPDATE SET status = source.status'
                )
            -------------------------------------------------------------------
        ) AS trn (
            target_dataset_key,
            transformation_key,
            transformation_type,
            transformation_order,
            is_part_of_union,
            union_type,
            transformation_group,
            sql_part_of_transformation
        );
    ```

    </details>

### [`clause`](#mermaid)

Represents an individual SQL clause (select/from/where/group by/having) belonging to a `transformation`. Other clause types such as `delete`, `update`, and `merge` are also represented. The `FROM` clause is treated specially because it can reference multiple source datasets. `SELECT` clauses are split into individual columns or expressions for more granular lineage tracking. `WHERE`, `GROUP BY`, and `HAVING` clauses are stored as single records.

For `UPDATE` statements, each individual column assignment in the `SET` clause is stored as a separate record, while the `WHERE` clause is stored as a single record.

For `MERGE` statements, the `ON` clause is stored as a single record. Each `WHEN ... UPDATE` clause is stored as a single record, and each individual column assignment within it is stored as a separate record. Each `WHEN ... INSERT` clause is stored as a single record, while the individual expressions in its `VALUES` clause are stored as separate records.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `transformation_key` | Identifies the transformation this clause belongs to. | FK | `transformation.transformation_key` |
| `clause_key` | Unique identifier of the clause. | PK | - |
| `clause_order` | The ordering of this clause within its transformation, this is based on their appreance in the SQL statement, i.e., the sequence in which the clauses appear in the SQL query. This helps in reconstructing the logical flow of the SQL statement. | - | - |
| `clause_type_key` | Identifies the type of this clause. | FK | `clause_type.clause_type_key` |
| `clause_sql_text` | The raw SQL text of the clause or clause component. `SELECT` items are split individually. `FROM` and join clauses are split per join source and join type. `WHERE`, `GROUP BY`, and `HAVING` clauses receive one record each. `UPDATE` `SET` assignments, `MERGE` `ON` and `WHEN` components, and `MERGE` `VALUES` expressions are split according to the rules above. | - | - |

#### Approach for creating a temporary view for `clauses`

1. **Read the transformations.** Review every row in `tmp_transformation` and parse the SQL in `sql_part_of_transformation`.

2. **Assign clause keys.** Generate a unique `clause_key` for every extracted clause or clause component.

3. **Resolve the clause type.** Match each clause to a record in `tmp_clause_type`, such as `select`, `from`, join, `where`, `group by`, `having`, `update`, `set`, `merge`, `delete`, or `insert`.

4. **Set clause ordering.** Assign `clause_order` based on the clause's appearance in the transformation or the clause type's default order when a canonical order is required.

5. **Split `SELECT` expressions.** Create one clause record per selected column or expression. Store only the individual select item in `clause_sql_text`.

6. **Split `FROM` and joins.** Create separate records for the `FROM` source and each `INNER`, `LEFT`, `RIGHT`, `FULL`, or `CROSS` join. Preserve the complete join text needed for later creation of `utilized_dataset` records.

7. **Keep filtering and grouping clauses whole.** Create one record for each complete `WHERE`, `GROUP BY`, or `HAVING` clause.

8. **Split `UPDATE` assignments.** Create individual clause records for each column assignment in the `SET` clause. Store the complete `WHERE` clause as one record.

9. **Split `MERGE` components.** Store the `ON` clause as one record and store each `WHEN ... UPDATE` clause as one record. Store every individual assignment within a `WHEN ... UPDATE` clause as one additional record. Store each `WHEN ... INSERT` clause as one record and split its `VALUES` expressions into individual records.

10. **Preserve delete and insert clauses.** Store a `DELETE` clause as a complete clause record and split an `INSERT` target or `VALUES` list according to the individual target or source columns.

11. **Preserve clause SQL.** Populate `clause_sql_text` with the raw SQL fragment belonging to the clause without changing its meaning or identifiers.

12. **Generate the temporary view.** Create or replace `tmp_clause` with the transformation key, clause key, ordering, clause type, and clause SQL text fields.

    <details><summary><b><i>code snippet</b></i>: <i>for creating a temporary view for clauses:</i></summary>

    ```sql
        /* ------- */
        /* Clauses */
        /* ------- */
        create or replace temporary view tmp_clause AS
        select
            cl.transformation_key,
            cl.clause_key,
            cl.clause_order,
            cl.clause_type_key,
            cl.clause_sql_text
        from (
            values
                (
                    /* transformation_key */ 1002,
                    /* clause_key         */ 2001,
                    /* clause_order       */ 1,
                    /* clause_type_key    */ 1,
                    /* clause_sql_text    */ 'INSERT INTO dataset2'
                ),
                (
                    /* transformation_key */ 1002,
                    /* clause_key         */ 2002,
                    /* clause_order       */ 2,
                    /* clause_type_key    */ 2,
                    /* clause_sql_text    */ 'FROM dataset3'
                ),
                (
                    /* transformation_key */ 1002,
                    /* clause_key         */ 2003,
                    /* clause_order       */ 3,
                    /* clause_type_key    */ 1,
                    /* clause_sql_text    */ '*'
                ),
                (
                    /* transformation_key */ 1007,
                    /* clause_key         */ 2004,
                    /* clause_order       */ 1,
                    /* clause_type_key    */ 7,
                    /* clause_sql_text    */ 'UPDATE dataset7'
                ),
                (
                    /* transformation_key */ 1007,
                    /* clause_key         */ 2005,
                    /* clause_order       */ 2,
                    /* clause_type_key    */ 9,
                    /* clause_sql_text    */ 'status = dataset10.status'
                ),
                (
                    /* transformation_key */ 1007,
                    /* clause_key         */ 2006,
                    /* clause_order       */ 3,
                    /* clause_type_key    */ 3,
                    /* clause_sql_text    */ 'dataset7.id = dataset10.id'
                ),
                (
                    /* transformation_key */ 1008,
                    /* clause_key         */ 2007,
                    /* clause_order       */ 1,
                    /* clause_type_key    */ 8,
                    /* clause_sql_text    */ 'MERGE INTO dataset8 AS target USING dataset11 AS source'
                ),
                (
                    /* transformation_key */ 1008,
                    /* clause_key         */ 2008,
                    /* clause_order       */ 2,
                    /* clause_type_key    */ 10,
                    /* clause_sql_text    */ 'ON target.id = source.id'
                ),
                (
                    /* transformation_key */ 1008,
                    /* clause_key         */ 2009,
                    /* clause_order       */ 3,
                    /* clause_type_key    */ 11,
                    /* clause_sql_text    */ 'WHEN MATCHED THEN UPDATE'
                ),
                (
                    /* transformation_key */ 1008,
                    /* clause_key         */ 2010,
                    /* clause_order       */ 4,
                    /* clause_type_key    */ 9,
                    /* clause_sql_text    */ 'status = source.status'
                )
        ) AS cl (
            transformation_key,
            clause_key,
            clause_order,
            clause_type_key,
            clause_sql_text
        );
    ```

    </details>

### [`utilized_dataset`](#mermaid)

Represents a dataset used as input (via `from`/join) within a `clause`, including the join type and alias used in the transformation.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `clause_key` | Identifies the clause (typically a `from` clause) in which this dataset is utilized. | FK | `clause.clause_key` |
| `join_type` | The type of join used for this dataset, e.g. `from`, `inner`, `left`, `right`, `full`, `cross`. | - | - |
| `source_dataset_key` | Identifies the source-dataset role record being utilized. | FK | `source_dataset.source_dataset_key` |
| `source_dataset_alias` | The alias used for this dataset in the transformation. | - | - |
| `utilized_dataset_key` | Unique identifier of this utilized-dataset record. | PK | - |

#### Approach for creating a temporary view for `utilized_dataset`

1. **Identify source references.** Review every `FROM` and join clause in `tmp_clause`.

2. **Resolve each source dataset.** Match the referenced physical or derived dataset to a source-dataset role record and set `source_dataset_key`.

3. **Assign join types.** Set `join_type` to `from`, `inner`, `left`, `right`, `full`, or `cross`, based on the SQL clause.

4. **Capture aliases.** Populate `source_dataset_alias` with the alias declared for the dataset. Use `null` when no alias is present.

5. **Link the clause.** Set `clause_key` to the clause record that contains the dataset reference.

6. **Assign utilized-dataset keys.** Generate a unique `utilized_dataset_key` for each source-dataset use.

7. **Generate the temporary view.** Create or replace `tmp_utilized_dataset` with the clause, join type, source-dataset role, alias, and utilized-dataset key fields.

    <details><summary><b><i>code snippet</b></i>: <i>for creating a temporary view for utilized datasets:</i></summary>

    ```sql
        /* ----------------- */
        /* Utilized Datasets */
        /* ----------------- */
        create or replace temporary view tmp_utilized_dataset AS
        select
            ud.clause_key,
            ud.join_type,
            ud.source_dataset_key,
            ud.source_dataset_alias,
            ud.utilized_dataset_key
        from (
            values
                (
                    /* clause_key          */ 2002,
                    /* join_type           */ 'from',
                    /* source_dataset_key  */ 3001,
                    /* source_dataset_alias*/ 'src',
                    /* utilized_dataset_key*/ 4001
                ),
                (
                    /* clause_key          */ 2006,
                    /* join_type           */ 'inner',
                    /* source_dataset_key  */ 3002,
                    /* source_dataset_alias*/ 'source',
                    /* utilized_dataset_key*/ 4002
                )
        ) AS ud (
            clause_key,
            join_type,
            source_dataset_key,
            source_dataset_alias,
            utilized_dataset_key
        );
    ```

    </details>

### [`utilized_attribute`](#mermaid)

Represents an attribute (column) used within a `clause` (e.g. a join condition), linked to the `utilized_dataset` that supplies it.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `utilized_attribute_key` | Unique identifier of this utilized-attribute record. | PK | - |
| `utilized_dataset_key` | Identifies the utilized dataset that supplies this attribute. | FK | `utilized_dataset.utilized_dataset_key` |
| `clause_key` | Identifies the clause in which this attribute is used. | FK | `clause.clause_key` |
| `source_attribute_key` | Identifies the source-attribute role record being utilized. | FK | `source_attribute.source_attribute_key` |

#### Approach for creating a temporary view for `utilized_attribute`

1. **Identify attribute references.** Review joins and expressions in `FROM`, `WHERE`, `GROUP BY`, `HAVING`, `UPDATE`, and `MERGE` clauses.

2. **Resolve source attributes.** Match each referenced column to a source-attribute role record and set `source_attribute_key`.

3. **Resolve the utilized dataset.** Set `utilized_dataset_key` to the source-dataset use that supplies the attribute.

4. **Link the clause.** Set `clause_key` to the clause in which the attribute is referenced.

5. **Assign utilized-attribute keys.** Generate a unique `utilized_attribute_key` for each attribute use.

6. **Generate the temporary view.** Create or replace `tmp_utilized_attribute` with the utilized-dataset, clause, source-attribute, and utilized-attribute key fields.

    <details><summary><b><i>code snippet</b></i>: <i>for creating a temporary view for utilized attributes:</i></summary>

    ```sql
        /* ------------------- */
        /* Utilized Attributes */
        /* ------------------- */
        create or replace temporary view tmp_utilized_attribute AS
        select
            ua.utilized_attribute_key,
            ua.utilized_dataset_key,
            ua.clause_key,
            ua.source_attribute_key
        from (
            values
                (
                    /* utilized_attribute_key */ 5001,
                    /* utilized_dataset_key   */ 4001,
                    /* clause_key             */ 2005,
                    /* source_attribute_key   */ 6001
                ),
                (
                    /* utilized_attribute_key */ 5002,
                    /* utilized_dataset_key   */ 4002,
                    /* clause_key             */ 2006,
                    /* source_attribute_key   */ 6002
                )
        ) AS ua (
            utilized_attribute_key,
            utilized_dataset_key,
            clause_key,
            source_attribute_key
        );
    ```

    </details>

### [`attribute_mapping`](#mermaid)

Represents the mapping between a `clause` (e.g. a select item) and the `target_attribute` it populates.

| Column | Description | Key | References |
|--------|-------------|-----|------------|
| `attribute_mapping_key` | Unique identifier of this attribute-mapping record. | PK | - |
| `clause_key` | Identifies the clause (typically a `select` clause) that defines this mapping. | FK | `clause.clause_key` |
| `target_attribute_key` | Identifies the target-attribute role record being populated. | FK | `target_attribute.target_attribute_key` |

#### Approach for creating a temporary view for `attribute_mapping`

1. **Identify output mappings.** Review each `SELECT` item, CTE output column, `INSERT` target column, and `MERGE` or `UPDATE` assignment.

2. **Resolve target attributes.** Match each output column or assignment to a target-attribute role record and set `target_attribute_key`.

3. **Link the defining clause.** Set `clause_key` to the `SELECT`, CTE, update, insert, or merge clause that defines the mapping.

4. **Assign mapping keys.** Generate a unique `attribute_mapping_key` for every target-attribute mapping.

5. **Preserve one row per mapping.** Create a separate mapping record for each target attribute, including expressions that combine multiple source attributes.

6. **Generate the temporary view.** Create or replace `tmp_attribute_mapping` with the mapping key, clause key, and target-attribute key fields.

    <details><summary><b><i>code snippet</b></i>: <i>for creating a temporary view for attribute mappings:</i></summary>

    ```sql
        /* ------------------ */
        /* Attribute Mappings */
        /* ------------------ */
        create or replace temporary view tmp_attribute_mapping AS
        select
            am.attribute_mapping_key,
            am.clause_key,
            am.target_attribute_key
        from (
            values
                (
                    /* attribute_mapping_key */ 7001,
                    /* clause_key            */ 2003,
                    /* target_attribute_key  */ 8001
                ),
                (
                    /* attribute_mapping_key */ 7002,
                    /* clause_key            */ 2004,
                    /* target_attribute_key  */ 8002
                ),
                (
                    /* attribute_mapping_key */ 7003,
                    /* clause_key            */ 2006,
                    /* target_attribute_key  */ 8003
                )
        ) AS am (
            attribute_mapping_key,
            clause_key,
            target_attribute_key
        );
    ```

    </details>

### [`clause_type`](#mermaid)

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

## Utilization of Technical Data Lineage

The queries below demonstrate how to utilize the technical data lineage model to track dependencies and changes in attributes and transformations. These could help in understanding the impact of changes in the data lineage and identifying potential issues in data transformations.

### Tracking Upstream Dependencies of Attribute 

Tracking which attributes are used upstream to populate a target attribute. The recursive CTE starts from a target attribute and follows mappings in the reverse data-flow direction:

1. Start from `target_attribute_key`.
2. Find the `attribute_mapping` records that populate that target attribute.
3. Resolve the `clause` and `transformation` that own each mapping.
4. Find `utilized_attribute` records in the clauses of that transformation.
5. Repeat from each source attribute until no upstream mappings are found.

Set `target_attribute_key` in the `seed` CTE to the attribute role whose upstream dependencies should be inspected.

```sql
/* Replace information_schema_extented with the Unity Catalog
   schema where the lineage tables are implemented. */
with recursive
seed AS (
    select
        8001 AS target_attribute_key
),
upstream_lineage (
    depth,
    from_attribute_key,
    attribute_key,
    source_attribute_key,
    attribute_mapping_key,
    clause_key,
    transformation_key
) AS (
    /* Seed: start at the requested target attribute. */
    select
        0 AS depth,
        null AS from_attribute_key,
        tat.attribute_key,
        null AS source_attribute_key,
        null AS attribute_mapping_key,
        null AS clause_key,
        null AS transformation_key
    from seed AS s
    join information_schema_extented.target_attribute AS tat
      on tat.target_attribute_key = s.target_attribute_key

    union all

    /* Follow the target attribute back through attribute mappings,
       then find all attributes utilized by that transformation. */
    select
        ul.depth + 1,
        ul.attribute_key AS from_attribute_key,
        att.attribute_key,
        uat.source_attribute_key,
        map.attribute_mapping_key,
        map.clause_key,
        tfm.transformation_key
    from upstream_lineage AS ul
    join information_schema_extented.target_attribute AS tat
      on tat.attribute_key = ul.attribute_key
    join information_schema_extented.attribute_mapping AS map
      on map.target_attribute_key = tat.target_attribute_key
    join information_schema_extented.clause AS cls
      on cls.clause_key = map.clause_key
    join information_schema_extented.transformation AS tfm
      on tfm.transformation_key = cls.transformation_key
    join information_schema_extented.clause AS cls_use
      on cls_use.transformation_key = tfm.transformation_key
    join information_schema_extented.utilized_attribute AS uat
      on uat.clause_key = cls_use.clause_key
    join information_schema_extented.source_attribute AS sat
      on sat.source_attribute_key = uat.source_attribute_key
    join information_schema_extented.attribute AS att
      on att.attribute_key = sat.attribute_key
    where ul.depth < 100
      and att.attribute_key is not null
      and att.attribute_key <> ul.attribute_key
)
select
    ul.depth,
    ul.depth = 0 AS is_target_attribute,
    ul.attribute_mapping_key,
    ul.transformation_key,
    ul.clause_key,
    ul.source_attribute_key,
    att.attribute_column_name AS attribute_name,
    dst.dataset_table_catalog,
    dst.dataset_table_schema,
    dst.dataset_table_name,
    dst.dataset_name,
    dst.dataset_type,
    dst.dataset_nature,
    att_from.attribute_column_name AS mapped_from_attribute_name,
    dst_from.dataset_name AS mapped_from_dataset_name
from upstream_lineage AS ul
join information_schema_extented.attribute AS att
  on att.attribute_key = ul.attribute_key
join information_schema_extented.dataset AS dst
  on dst.dataset_key = att.dataset_key
left join information_schema_extented.attribute AS att_from
  on att_from.attribute_key = ul.from_attribute_key
left join information_schema_extented.dataset AS dst_from
  on dst_from.dataset_key = att_from.dataset_key
order by ul.depth, ul.attribute_mapping_key, ul.attribute_key;
```

### Tracking Downstream Dependencies of Attribute

```sql

```

### Determining changes would break a transformation downstream.

```sql

```

### Determiing what changed upstram that broke a transformation downstream.

```sql

```
