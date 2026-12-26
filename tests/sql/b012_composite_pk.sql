-- Test for B012: Composite primary keys with more than 4 columns
CREATE EXTENSION IF NOT EXISTS pglinter;

\pset format unaligned

SELECT code, enable
FROM pglinter.rules
WHERE code IN ('B012', 'B014')
ORDER BY code;

CREATE TABLE test_composite_pk_4 (
    a INT, b INT, c INT, d INT,
    PRIMARY KEY (a, b, c, d)
);
CREATE TABLE test_composite_pk_5 (
    a INT, b INT, c INT, d INT, e INT,
    PRIMARY KEY (a, b, c, d, e)
);
CREATE TABLE test_composite_pk (
    a INT,
    b INT,
    c INT,
    d INT,
    e INT,
    f INT,
    PRIMARY KEY (a, b, c, d, e, f)
);

-- B014 reports each composite key by default; B012 is disabled.
SELECT rule_code, objid::oid::regclass AS table_name
FROM pglinter.get_violations()
WHERE rule_code IN ('B012', 'B014')
  AND objid::oid IN ('test_composite_pk_4'::regclass, 'test_composite_pk_5'::regclass, 'test_composite_pk'::regclass)
ORDER BY rule_code, (objid::oid::regclass::text) COLLATE "C";

SELECT pglinter.enable_rule('B012') AS b012_enabled;

-- B012 reports five- and six-column keys alongside B014.
SELECT rule_code, objid::oid::regclass AS table_name
FROM pglinter.get_violations()
WHERE rule_code IN ('B012', 'B014')
  AND objid::oid IN ('test_composite_pk_4'::regclass, 'test_composite_pk_5'::regclass, 'test_composite_pk'::regclass)
ORDER BY rule_code, (objid::oid::regclass::text) COLLATE "C";

SELECT pglinter.disable_rule('B012') AS b012_disabled;
SELECT pglinter.enable_all_rules() AS rules_enabled;
SELECT pglinter.is_rule_enabled('B012') AS b012_enabled_by_enable_all;

-- Isolate B012 and verify its original threshold.
SELECT pglinter.disable_all_rules() AS all_rules_disabled;
SELECT pglinter.enable_rule('B012') AS b012_enabled;
SELECT count(*) AS violation_count
FROM pglinter.get_violations()
WHERE rule_code = 'B012';

SELECT
    (pg_identify_object(classid, objid, objsubid)).type AS object_type,
    (pg_identify_object(classid, objid, objsubid)).schema AS object_schema,
    (pg_identify_object(classid, objid, objsubid)).name AS object_name,
    (pg_identify_object(classid, objid, objsubid)).identity AS object_identity
FROM pglinter.get_violations()
WHERE rule_code = 'B012'
ORDER BY object_identity;

DROP TABLE test_composite_pk CASCADE;
DROP TABLE test_composite_pk_4;
DROP TABLE test_composite_pk_5;

DROP EXTENSION pglinter CASCADE;
