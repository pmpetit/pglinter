-- B014 detects indicators of natural or composite primary keys, not proof.
CREATE EXTENSION pglinter;

SELECT code, scope, enable
FROM pglinter.rules
WHERE code = 'B014';

SELECT pglinter.disable_all_rules() AS all_rules_disabled;
SELECT pglinter.enable_rule('B014') AS b014_enabled;

CREATE SCHEMA b014_test;
CREATE SCHEMA _timescaledb;
CREATE DOMAIN b014_test.business_code AS varchar(32);
CREATE DOMAIN b014_test.nested_code AS b014_test.business_code;

CREATE TABLE b014_test.composite_pk (tenant_id integer, id uuid, PRIMARY KEY (tenant_id, id));
CREATE TABLE b014_test.text_pk (id text PRIMARY KEY);
CREATE TABLE b014_test.varchar_pk (id varchar(32) PRIMARY KEY);
CREATE TABLE b014_test.char_pk (id char(2) PRIMARY KEY);
CREATE TABLE b014_test.date_pk (id date PRIMARY KEY);
CREATE TABLE b014_test.inet_pk (id inet PRIMARY KEY);
CREATE TABLE b014_test.cidr_pk (id cidr PRIMARY KEY);
CREATE TABLE b014_test.numeric_pk (id numeric PRIMARY KEY);
CREATE TABLE b014_test.domain_pk (id b014_test.nested_code PRIMARY KEY);
CREATE TABLE b014_test.default_business_pk (id text DEFAULT 'code' PRIMARY KEY);

CREATE TABLE b014_test.serial_pk (id serial PRIMARY KEY);
CREATE TABLE b014_test.identity_pk (id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY);
CREATE TABLE b014_test.app_uuid_pk (id uuid PRIMARY KEY);
CREATE TABLE b014_test.default_uuid_pk (id uuid DEFAULT gen_random_uuid() PRIMARY KEY);
CREATE TABLE b014_test.app_integer_pk (id integer PRIMARY KEY);
CREATE TABLE b014_test.business_name_only (email integer PRIMARY KEY);
CREATE TABLE b014_test.no_pk (id text);
CREATE TABLE _timescaledb.excluded_pk (id text PRIMARY KEY);

CREATE TABLE b014_test.partitioned_pk (id text PRIMARY KEY) PARTITION BY LIST (id);
CREATE TABLE b014_test.partition_pk PARTITION OF b014_test.partitioned_pk
    FOR VALUES IN ('one');

SELECT
    (pg_identify_object(classid, objid, objsubid)).type AS object_type,
    (pg_identify_object(classid, objid, objsubid)).identity COLLATE "C" AS object_identity,
    message::jsonb -> 'rule_msg' ->> 'severity' AS severity,
    message::jsonb -> 'rule_msg' ->> 'message' LIKE '%potentially non-surrogate primary key.%' AS expected_message
FROM pglinter.get_violations()
WHERE rule_code = 'B014'
ORDER BY object_identity;

DROP SCHEMA b014_test CASCADE;
DROP SCHEMA _timescaledb CASCADE;
DROP EXTENSION pglinter;
