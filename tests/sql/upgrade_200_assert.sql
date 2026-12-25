ALTER EXTENSION pglinter UPDATE TO '2.0.1';

DO $$
BEGIN
    IF (SELECT extversion FROM pg_extension WHERE extname = 'pglinter')
        IS DISTINCT FROM '2.0.1' THEN
        RAISE EXCEPTION 'extension version was not updated to 2.0.1';
    END IF;

    IF (SELECT count(*) FROM pglinter.rules
        WHERE code = 'B001' AND NOT enable
          AND message = 'custom migration test message') <> 1 THEN
        RAISE EXCEPTION 'custom B001 configuration was not preserved';
    END IF;

    IF NOT EXISTS (
        SELECT FROM public.pglinter_upgrade_snapshot
        WHERE rules_oid = 'pglinter.rules'::regclass::oid
          AND function_oid = 'pglinter.get_violations()'::regprocedure::oid
          AND view_oid = 'public.pglinter_upgrade_view'::regclass::oid
          AND rule_count = (SELECT count(*) FROM pglinter.rules)
    ) THEN
        RAISE EXCEPTION 'extension objects, view, or rule count changed';
    END IF;

    IF NOT has_function_privilege(
        'pglinter_upgrade_reader', 'pglinter.get_violations()', 'EXECUTE'
    ) OR has_function_privilege(
        'pglinter_upgrade_unprivileged', 'pglinter.get_violations()', 'EXECUTE'
    ) THEN
        RAISE EXCEPTION 'function privileges were not preserved';
    END IF;
END
$$;

SELECT count(*) FROM public.pglinter_upgrade_view;
