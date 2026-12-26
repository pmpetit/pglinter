-- B015 detects timestamp (timestamp without time zone) columns.
CREATE EXTENSION pglinter;

SELECT code, scope, enable
FROM pglinter.rules
WHERE code = 'B015';

SELECT pglinter.disable_all_rules() AS all_rules_disabled;
SELECT pglinter.enable_rule('B015') AS b015_enabled;

CREATE SCHEMA b015_test;
CREATE SCHEMA _timescaledb;

CREATE TABLE b015_test.naive_columns (
    id integer,
    created_at timestamp,
    updated_at timestamp without time zone,
    zoned_at timestamptz,
    date_only date
);

CREATE TABLE b015_test.partitioned (
    created_at timestamp,
    region text,
    PRIMARY KEY (created_at, region)
) PARTITION BY LIST (region);

CREATE TABLE b015_test.partition_one
PARTITION OF b015_test.partitioned
FOR VALUES IN ('one');

CREATE TABLE b015_test.dropped_column (
    old_value timestamp,
    current_value integer
);
ALTER TABLE b015_test.dropped_column DROP COLUMN old_value;

CREATE TABLE _timescaledb.excluded_table (
    created_at timestamp
);

SELECT
    (pg_identify_object(classid, objid, objsubid)).type AS object_type,
    (pg_identify_object(classid, objid, objsubid)).identity COLLATE "C" AS object_identity,
    message::jsonb -> 'rule_msg' ->> 'severity' AS severity,
    message::jsonb -> 'rule_msg' ->> 'message' LIKE '%uses timestamp without time zone.%' AS expected_message
FROM pglinter.get_violations()
WHERE rule_code = 'B015'
ORDER BY object_identity;

DROP SCHEMA b015_test CASCADE;
DROP SCHEMA _timescaledb CASCADE;
DROP EXTENSION pglinter;
