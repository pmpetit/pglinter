SELECT source, target, path
FROM pg_extension_update_paths('pglinter')
WHERE source = '2.0.0' AND target = '2.0.1';

CREATE EXTENSION pglinter;

SELECT pg_get_function_result('pglinter.get_violations()'::regprocedure);

DROP EXTENSION pglinter;
