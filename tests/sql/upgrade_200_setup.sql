CREATE EXTENSION pglinter VERSION '2.0.0';

UPDATE pglinter.rules
SET enable = false, message = 'custom migration test message'
WHERE code = 'B001';

DO $$
BEGIN
    IF (SELECT count(*) FROM pglinter.rules
        WHERE code = 'B001' AND NOT enable
          AND message = 'custom migration test message') <> 1 THEN
        RAISE EXCEPTION 'could not customize B001 in version 2.0.0';
    END IF;
END
$$;

CREATE VIEW public.pglinter_upgrade_view AS
SELECT * FROM pglinter.get_violations();

CREATE ROLE pglinter_upgrade_reader;
CREATE ROLE pglinter_upgrade_unprivileged;
REVOKE ALL ON FUNCTION pglinter.get_violations() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION pglinter.get_violations() TO pglinter_upgrade_reader;

CREATE TABLE public.pglinter_upgrade_snapshot AS
SELECT
    'pglinter.rules'::regclass::oid AS rules_oid,
    'pglinter.get_violations()'::regprocedure::oid AS function_oid,
    'public.pglinter_upgrade_view'::regclass::oid AS view_oid,
    (SELECT count(*) FROM pglinter.rules) AS rule_count;
