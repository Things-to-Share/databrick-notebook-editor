/* ================================================================ */
/* Technical Data Lineage - Unity Catalog Data Model                */
/* Catalog: psdl                                                    */
/* schema:  information_schema_extented                              */
/* ================================================================ */
use schema psdl.information_schema_extented;

/* ---------------- */
/* Notebook         */
/* ---------------- */

create table if not exists notebook (

    /* Data Attributes */
    notebook_key        string not null,
    notebook_path       string not null,
    notebook_name       string,
    notebook_extension  string,
    notebook_language   string,

    /* Metadata Attributes */
    meta_valid_from     timestamp not null,
    meta_valid_to       timestamp not null,
    meta_is_actula      boolean   not null,
    meta_rowhash        string    not null,
    meta_bk             string    not null,
    meta_pk             string    not null

);

/* ---------------- */
/* Dataset          */
/* ---------------- */

create table if not exists dataset (

    /* Data Attributes */
    dataset_key                    string not null,
    dataset_name                   string not null,
    dataset_type                   string,
    dataset_nature                 string,
    dataset_table_name             string,
    dataset_table_catalog          string,
    dataset_table_schema           string,
    dataset_cte_of_dataset_key     string,
    is_target_dataset              boolean,
    is_source_dataset              boolean,

    /* Metadata Attributes */
    meta_valid_from     timestamp not null,
    meta_valid_to       timestamp not null,
    meta_is_actula      boolean   not null,
    meta_rowhash        string    not null,
    meta_bk             string    not null,
    meta_pk             string    not null

);

/* ---------------- */
/* Attribute        */
/* ---------------- */

create table if not exists attribute (

    /* Data Attributes */
    dataset_key             string not null,
    attribute_key           string not null,
    attribute_column_name   string not null,
    attribute_ordering      int,
    is_target_attribute     boolean,
    is_source_attribute     boolean,

    /* Metadata Attributes */
    meta_valid_from     timestamp not null,
    meta_valid_to       timestamp not null,
    meta_is_actula      boolean   not null,
    meta_rowhash        string    not null,
    meta_bk             string    not null,
    meta_pk             string    not null

);

/* ---------------- */
/* Role entities    */
/* ---------------- */

create or replace view source_dataset as

    select 
        /* Data Attributes */
            dst.dataset_key     as dataset_key
        ,   dst.dataset_key     as source_dataset_key

        /* Metadata Attributes */
        ,   dst.meta_valid_from as meta_valid_from
        ,   dst.meta_valid_to   as meta_valid_to
        ,   dst.meta_is_actula  as meta_is_actula
        ,   dst.meta_rowhash    as meta_rowhash
        ,   dst.meta_bk         as meta_bk
        ,   dst.meta_pk         as meta_pk

    from dataset as dst

    /* filter on `Source`-datasets */
    where dst.is_source_dataset = true;

create or replace view target_dataset as
    select 
        /* Data Attributes */
            dst.dataset_key     as dataset_key
        ,   dst.dataset_key     as target_dataset_key

        /* Metadata Attributes */
        ,   dst.meta_valid_from as meta_valid_from
        ,   dst.meta_valid_to   as meta_valid_to
        ,   dst.meta_is_actula  as meta_is_actula
        ,   dst.meta_rowhash    as meta_rowhash
        ,   dst.meta_bk         as meta_bk
        ,   dst.meta_pk         as meta_pk

    from dataset as dst

    /* filter on `Target`-datasets */
    where dst.is_target_dataset = true;

create or replace view source_attribute as
    select 
        /* Data Attributes */
            att.attribute_key     as attribute_key
        ,   att.attribute_key     as source_attribute_key

        /* Metadata Attributes */
        ,   att.meta_valid_from as meta_valid_from
        ,   att.meta_valid_to   as meta_valid_to
        ,   att.meta_is_actula  as meta_is_actula
        ,   att.meta_rowhash    as meta_rowhash
        ,   att.meta_bk         as meta_bk
        ,   att.meta_pk         as meta_pk
        
    from attribute as att

    /* filter on `Source`-attributes */
    where att.is_source_attribute = true;

create or replace view target_attribute as
    select 
        /* Data Attributes */
            att.attribute_key     as attribute_key
        ,   att.attribute_key     as target_attribute_key

        /* Metadata Attributes */
        ,   att.meta_valid_from as meta_valid_from
        ,   att.meta_valid_to   as meta_valid_to
        ,   att.meta_is_actula  as meta_is_actula
        ,   att.meta_rowhash    as meta_rowhash
        ,   att.meta_bk         as meta_bk
        ,   att.meta_pk         as meta_pk
        
    from attribute as att

    /* filter on `Target`-attributes */
    where att.is_target_attribute = true;

/* ---------------- */
/* Clause type      */
/* ---------------- */

create table if not exists clause_type as 
    select src.clause_type_key
         , src.clause_order
         , src.clause_type_name
        
    from (values
        ('1',  1,  'select'),
        ('2',  2,  'from'),
        ('3',  3,  'where'),
        ('4',  4,  'group by'),
        ('5',  5,  'having'),
        ('6',  6,  'join'),
        ('7',  7,  'inner join'),
        ('8',  8,  'left join'),
        ('9',  9,  'right join'),
        ('10', 10, 'full join'),
        ('11', 11, 'cross join'),
        ('12', 12, 'insert'),
        ('13', 13, 'update'),
        ('14', 14, 'set'),
        ('15', 15, 'delete'),
        ('16', 16, 'merge'),
        ('17', 17, 'order by')
    ) as src (clause_type_key, clause_order, clause_type_name)
;

/* ---------------- */
/* Transformation   */
/* ---------------- */

create table if not exists transformation (

    /* Data Attributes */
    target_dataset_key          string not null,
    transformation_key          string not null,
    transformation_type         string,
    transformation_order        int,
    is_part_of_union            boolean,
    union_type                  string,
    transformation_group        string,
    sql_part_of_transformation  string,

    /* Metadata Attributes */
    meta_valid_from     timestamp not null,
    meta_valid_to       timestamp not null,
    meta_is_actula      boolean   not null,
    meta_rowhash        string    not null,
    meta_bk             string    not null,
    meta_pk             string    not null

);

/* ---------------- */
/* Clause           */
/* ---------------- */

create table if not exists clause (

    /* Data Attributes */
    transformation_key  string not null,
    clause_key          string not null,
    clause_order        int,
    clause_type_key     string not null,
    clause_sql_text     string,

    /* Metadata Attributes */
    meta_valid_from     timestamp not null,
    meta_valid_to       timestamp not null,
    meta_is_actula      boolean   not null,
    meta_rowhash        string    not null,
    meta_bk             string    not null,
    meta_pk             string    not null

);

/* ---------------- */
/* Utilized dataset */
/* ---------------- */

create table if not exists utilized_dataset (

    /* Data Attributes */
    clause_key             string not null,
    join_type              string,
    source_dataset_key     string not null,
    source_dataset_alias   string,
    utilized_dataset_key   string not null,

    /* Metadata Attributes */
    meta_valid_from     timestamp not null,
    meta_valid_to       timestamp not null,
    meta_is_actula      boolean   not null,
    meta_rowhash        string    not null,
    meta_bk             string    not null,
    meta_pk             string    not null

);

/* ---------------- */
/* Utilized attribute */
/* ---------------- */

create table if not exists utilized_attribute (

    /* Data Attributes */
    utilized_attribute_key  string not null,
    utilized_dataset_key    string not null,
    clause_key              string not null,
    source_attribute_key    string not null,

    /* Metadata Attributes */
    meta_valid_from     timestamp not null,
    meta_valid_to       timestamp not null,
    meta_is_actula      boolean   not null,
    meta_rowhash        string    not null,
    meta_bk             string    not null,
    meta_pk             string    not null

);

/* ---------------- */
/* Attribute mapping */
/* ---------------- */

create table if not exists attribute_mapping (

    /* Data Attributes */
    attribute_mapping_key  string not null,
    clause_key             string not null,
    target_attribute_key   string not null,

    /* Metadata Attributes */
    meta_valid_from     timestamp not null,
    meta_valid_to       timestamp not null,
    meta_is_actula      boolean   not null,
    meta_rowhash        string    not null,
    meta_bk             string    not null,
    meta_pk             string    not null

);
