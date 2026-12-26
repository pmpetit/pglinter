# Rule Reference

Complete reference for all PG Linter rules, organized by category with detailed descriptions, examples, and remediation guidance based on the actual rules defined in `sql/rules.sql`.

Since pglinter v2, rules return lists of violating PostgreSQL objects through
`pglinter.get_violations()`. SARIF output is no longer generated.

## Rule Categories

PG Linter organizes analysis rules into three main categories:

- **[B-series](#base-rules-b-series)**: Database-wide checks including tables, indexes, constraints, and general database analysis
- **[C-series](#cluster-rules-c-series)**: Cluster configuration checks
- **[S-series](#schema-rules-s-series)**: Schema-level checks

## Base Rules (B-series)

Database-wide checks that analyze overall database health and structure.

### B001: Tables Without Primary Keys

**Rule Code**: B001
**Name**: HowManyTableWithoutPrimaryKey
**Severity**: Warning
**Scope**: BASE

**Description**: Reports tables without a primary key.

**Message Template**: `{object} does not have a primary key.`

**Why This Matters**:

- Primary keys ensure data uniqueness and integrity
- Required for logical replication
- Improves query performance and indexing strategies
- Essential for proper foreign key relationships

**How to Fix**:

- Create a primary key where appropriate

**SQL Example**:

```sql
-- Add a surrogate primary key
ALTER TABLE users ADD COLUMN id SERIAL PRIMARY KEY;

-- Add a composite primary key
ALTER TABLE user_roles ADD PRIMARY KEY (user_id, role_id);
```

---

### B002: Redundant Indexes

**Rule Code**: B002
**Name**: HowManyRedudantIndex
**Severity**: Warning
**Scope**: BASE

**Description**: Reports redundant indexes.

**Message Template**: `{object} is a redundant index.`

**Why This Matters**:

- Redundant indexes waste storage space
- Slow down write operations (INSERT/UPDATE/DELETE)
- Increase maintenance overhead
- Can confuse query planner

**How to Fix**:

- Remove duplicated indexes or check whether a constraint creates a redundant index

**SQL Example**:

```sql
-- Inspect the rule findings before deciding whether to drop an index
SELECT * FROM pglinter.get_violations() WHERE rule_code = 'B002';

-- Drop a confirmed redundant index
DROP INDEX idx_users_email_duplicate;
```

---

### B003: Tables Without Index on Foreign Keys

**Rule Code**: B003
**Name**: HowManyTableWithoutIndexOnFk
**Severity**: Warning
**Scope**: BASE

**Description**: Reports foreign key constraints without a matching index.

**Message Template**: `{object} does not have an index on its foreign key.`

**Why This Matters**:

- Foreign key columns without indexes cause slow JOIN operations
- Can lead to lock contention during parent table modifications
- Severely impacts referential integrity check performance

**How to Fix**:

- Create an index on the foreign key

**SQL Example**:

```sql
-- Add index to foreign key column
CREATE INDEX idx_orders_customer_id ON orders (customer_id);

-- Composite index for multi-column foreign keys
CREATE INDEX idx_order_items_order_product ON order_items (order_id, product_id);
```

---

### B004: Unused Indexes

**Rule Code**: B004
**Name**: HowManyUnusedIndex
**Severity**: Warning
**Scope**: BASE

**Description**: Reports indexes with no recorded scans, excluding primary and unique indexes.

**Message Template**: `{object} is an unused index.`

**Why This Matters**:

- Unused indexes waste storage space
- Slow down write operations
- Consume maintenance resources without providing benefit

**How to Fix**:

- Review index usage and remove unnecessary indexes

**SQL Example**:

```sql
-- Find unused indexes
SELECT schemaname, tablename, indexname, idx_scan
FROM pg_stat_user_indexes
WHERE idx_scan = 0;

-- Drop unused index
DROP INDEX idx_unused_column;
```

---

### B005: Objects With Uppercase Names

**Rule Code**: B005
**Name**: HowManyObjectsWithUppercase
**Severity**: Warning
**Scope**: BASE

**Description**: Reports objects with uppercase names, including columns.

**Message Template**: `{object} uses uppercase characters.`

**Why This Matters**:

- Inconsistent with PostgreSQL naming conventions
- Requires quoting in SQL statements
- Can cause portability issues between databases

**How to Fix**:

- Do not use uppercase for any database objects

**SQL Example**:

```sql
-- Rename table to lowercase
ALTER TABLE "UserProfiles" RENAME TO user_profiles;

-- Rename column to lowercase
ALTER TABLE users RENAME COLUMN "FirstName" TO first_name;
```

---

### B006: Tables Never Selected

**Rule Code**: B006
**Name**: HowManyTablesNeverSelected
**Severity**: Warning
**Scope**: BASE

**Description**: Reports tables with recorded inserts but no recorded scans,
updates, or deletes.

**Message Template**: `{object} has never been selected.`

**Why This Matters**:

- Indicates potentially unused or forgotten tables
- Such tables consume storage and maintenance resources
- May contain stale or obsolete data

**How to Fix**:

- Is it necessary to update/delete/insert rows in table(s) that are never selected ?

**SQL Example**:

```sql
-- Check table usage statistics
SELECT schemaname, tablename, seq_scan, idx_scan, n_tup_ins, n_tup_upd
FROM pg_stat_user_tables
WHERE COALESCE(seq_scan, 0) = 0
  AND COALESCE(idx_scan, 0) = 0
  AND n_tup_ins > 0
  AND COALESCE(n_tup_upd, 0) = 0
  AND COALESCE(n_tup_del, 0) = 0;
```

---

### B007: Tables With Foreign Keys Outside Schema

**Rule Code**: B007
**Name**: HowManyTablesWithFkOutsideSchema
**Severity**: Warning
**Scope**: BASE

**Description**: Reports foreign keys referencing a table in another schema.

**Message Template**: `{object} has foreign keys outside its schema.`

**Why This Matters**:

- Can complicate schema migrations and maintenance
- May indicate poor schema organization
- Can create unwanted dependencies between schemas

**How to Fix**:

- Consider restructuring schema design to keep related tables in same schema
- Ask a DBA

**SQL Example**:

```sql
-- Check for foreign keys crossing schema boundaries
SELECT
    tc.table_schema,
    tc.table_name,
    tc.constraint_name,
    ccu.table_schema AS referenced_schema,
    ccu.table_name AS referenced_table
FROM information_schema.table_constraints tc
JOIN information_schema.constraint_column_usage ccu
    ON tc.constraint_name = ccu.constraint_name
WHERE
    tc.constraint_type = 'FOREIGN KEY'
    AND tc.table_schema != ccu.table_schema;
```

---

### B008: Foreign Key Type Mismatches

**Rule Code**: B008
**Name**: HowManyTablesWithFkMismatch
**Severity**: Warning
**Scope**: BASE

**Description**: Reports foreign key columns whose type differs from the referenced column.

**Message Template**: `{object} has a foreign key type mismatch.`

**Why This Matters**:

- Type mismatches between foreign keys and referenced columns can cause performance issues
- May lead to unexpected behavior in joins and constraints
- Can prevent proper use of indexes on foreign key columns
- Indicates potential data modeling issues

**How to Fix**:

- Consider column type adjustments to ensure foreign key matches referenced key type
- Ask a DBA

**SQL Example**:

```sql
-- Find foreign key type mismatches
SELECT
    tc.table_schema,
    tc.table_name,
    tc.constraint_name,
    kcu.column_name,
    col1.data_type AS fk_column_type,
    ccu.table_name AS referenced_table,
    ccu.column_name AS referenced_column,
    col2.data_type AS referenced_column_type
FROM information_schema.table_constraints tc
JOIN information_schema.key_column_usage kcu ON tc.constraint_name = kcu.constraint_name
JOIN information_schema.constraint_column_usage ccu ON tc.constraint_name = ccu.constraint_name
JOIN information_schema.columns col1 ON kcu.table_name = col1.table_name AND kcu.column_name = col1.column_name
JOIN information_schema.columns col2 ON ccu.table_name = col2.table_name AND ccu.column_name = col2.column_name
WHERE tc.constraint_type = 'FOREIGN KEY'
AND col1.data_type != col2.data_type;
```

---

### B009: Tables Using Same Trigger Function

**Rule Code**: B009
**Name**: HowManyTablesWithSameTrigger
**Severity**: Warning
**Scope**: BASE

**Description**: Reports triggers sharing a function across tables.

**Message Template**: `{object} shares a trigger function with other tables.`

**Why This Matters**:

- Sharing trigger functions across tables adds complexity
- Makes debugging and maintenance more difficult
- Can create unexpected side effects when modifying trigger logic
- Reduces code readability and maintainability

**How to Fix**:

- For more readability and other considerations use one trigger function per table
- Sharing the same trigger function add more complexity

**SQL Example**:

```sql
-- Find tables sharing trigger functions
SELECT
    trigger_function,
    array_agg(DISTINCT table_name) AS tables_using_function,
    count(DISTINCT table_name) AS table_count
FROM (
    SELECT
        event_object_table AS table_name,
        substring(action_statement FROM 'EXECUTE FUNCTION ([^()]+)') AS trigger_function
    FROM information_schema.triggers
    WHERE trigger_schema NOT IN ('information_schema', 'pg_catalog')
) t
GROUP BY trigger_function
HAVING count(DISTINCT table_name) > 1;
```

---

### B010: Objects Using Reserved Keywords

**Rule Code**: B010
**Name**: HowManyTablesWithReservedKeywords
**Severity**: Warning
**Scope**: BASE

**Description**: Reports database objects using reserved keywords in their names.

**Message Template**: `{object} uses a reserved SQL keyword as its name.`

**Why This Matters**:

- Reserved keywords require quoting in SQL statements
- Can cause SQL syntax errors and parsing issues
- Makes code less portable between database systems
- Creates maintenance difficulties and confusion

**How to Fix**:

- Rename database objects to avoid using reserved keywords
- Using reserved keywords can lead to SQL syntax errors and maintenance difficulties

**SQL Example**:

```sql
-- Check for objects using reserved keywords (example with 'user' table)
SELECT tablename
FROM pg_tables
WHERE tablename IN ('user', 'table', 'select', 'from', 'where', 'order', 'group');

-- Rename objects that use reserved keywords
ALTER TABLE "user" RENAME TO app_user;
ALTER TABLE "order" RENAME TO customer_order;
```

---

### B011: Multiple Table Owners in Schema

**Rule Code**: B011
**Name**: SeveralTableOwnerInSchema
**Severity**: Warning
**Scope**: BASE

**Description**: In a schema there are several tables owned by different owners.

**Message Template**: `{object} schema has tables with different owners.`

**Why This Matters**:

- Inconsistent ownership makes maintenance difficult
- Can create permission and access control issues
- Complicates backup and restore operations
- Makes schema management more complex

**How to Fix**:

- Change table owners to the same functional role

**SQL Example**:

```sql
-- Find schemas with mixed table ownership
SELECT
    schemaname,
    array_agg(DISTINCT tableowner) AS owners,
    count(DISTINCT tableowner) AS owner_count
FROM pg_tables
WHERE schemaname NOT IN ('information_schema', 'pg_catalog')
GROUP BY schemaname
HAVING count(DISTINCT tableowner) > 1;

-- Standardize table ownership within a schema
ALTER TABLE schema_name.table1 OWNER TO schema_owner_role;
ALTER TABLE schema_name.table2 OWNER TO schema_owner_role;
```

### B012: Composite Primary Key

**Rule Code**: B012
**Name**: CompositePrimaryKeyTooManyColumns
**Severity**: Warning
**Scope**: BASE

**Description** Detect tables with composite primary keys involving more than 4 columns. This rule checks for tables with composite primary keys involving more than 4 columns. Having such a composite key is considered problematic.

**Default status**: Disabled on new installations. B014 already reports all
composite primary keys. Enable B012 for a separate warning specifically about
keys with more than four columns:

```sql
SELECT pglinter.enable_rule('B012');
```

If B012 and B014 are both enabled, a table can produce a finding from each
rule. `pglinter.enable_all_rules()` also enables B012. Existing installations
retain their current rule configuration.

**Message Template**: `{object} has a composite primary key with more than 4 columns.`

**Why This Matters**:

- Performance: Index lookups and maintenance become less efficient as the number of key columns increases.
- Referential Integrity: When a composite primary key is referenced as a foreign key in another table, the foreign key must include all the columns from the composite primary key. A very large foreign key makes the child table significantly wider, slowing down joins and increasing storage.

**How to Fix**:

- Consider redesigning the table to avoid composite primary keys with more than 4 columns.
- Surrogate Key: Introducing a single, simple, auto-incrementing integer (or GUID/UUID) column as the primary key, and defining the large combination of columns as a unique constraint instead to enforce uniqueness.

**SQL Example:**

```sql
SELECT table_schema || '.' || table_name AS table_fullname
FROM information_schema.table_constraints tc
JOIN information_schema.key_column_usage kcu
  ON tc.constraint_name = kcu.constraint_name
 AND tc.table_schema = kcu.table_schema
 AND tc.table_name = kcu.table_name
WHERE tc.constraint_type = 'PRIMARY KEY'
GROUP BY table_schema, table_name, tc.constraint_name
HAVING COUNT(kcu.column_name) > 4;
```

---

### B013: Trigger Functions With Unbounded Cursor (No WHERE Clause)

**Rule Code**: B013
**Name**: HowManyTablesWithRowByRowTriggerWithoutWhereClause
**Severity**: Warning
**Scope**: BASE

**Description**: Uses a source-code pattern to report triggers with a PL/pgSQL
cursor or loop over a SELECT without a WHERE clause. This is a heuristic.

**Message Template**: `{object} uses a trigger function, that uses a cursor and a row by row processing, without any WHERE clause. Fired trigger can cause performance issues.`

**Why This Matters**:

- A trigger function that opens a cursor (or uses a `FOR rec IN SELECT ... LOOP`) without a `WHERE` clause will scan the entire table on every triggered row
- This turns a single DML statement into a potentially massive, unbounded table scan
- Can cause severe performance degradation on large tables, turning fast operations into multi-second or multi-minute waits
- Leads to lock contention and timeout cascades in concurrent workloads

**How to Fix**:

- Prefer set-based operations over row-by-row cursor processing in trigger functions
- If a cursor is necessary, add a `WHERE` clause to limit the rows returned to only those relevant to the triggering row (e.g. filter on the primary key or a foreign key matching `NEW.id`)

**SQL Example**:

```sql
-- Bad: trigger function with unbounded cursor
CREATE OR REPLACE FUNCTION audit_all_rows()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    rec RECORD;
BEGIN
    FOR rec IN SELECT * FROM orders LOOP  -- no WHERE clause: full table scan on every trigger fire
        -- process rec
    END LOOP;
    RETURN NEW;
END;
$$;

-- Good: cursor limited to the affected row only
CREATE OR REPLACE FUNCTION audit_related_rows()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    rec RECORD;
BEGIN
    FOR rec IN SELECT * FROM orders WHERE customer_id = NEW.customer_id LOOP
        -- process only relevant rows
    END LOOP;
    RETURN NEW;
END;
$$;
```

---

### B014: Potentially Non-Surrogate Primary Key

**Rule Code**: B014
**Name**: PotentiallyNonSurrogatePrimaryKey
**Severity**: Warning
**Scope**: TABLE

This rule reports a table when its primary key has multiple columns or its
single primary-key column has type `text`, `varchar`, `char`, `date`, `inet`,
`cidr`, or `numeric`, including domains based on those types. Tables without a
primary key are covered by B001. B012, disabled by default, separately reports
composite primary keys with more than four columns when enabled. Enabling both
rules produces two findings for those tables.

These are indicators, not proof: a composite key may include a synthetic
tenant-local identifier, and an association table or reference table can
appropriately use a natural or composite key. Conversely, an integer named
`order_id` may be a business identifier. Column names and the absence of
`DEFAULT` or `IDENTITY` do not independently trigger this rule: UUID and
integer keys can be generated by an application. A business type is reported
even when it has a default.

Ordinary tables, partitioned tables and their partitions are checked
independently, so a parent and its partitions may each be reported. Review
each finding in the context of the data model rather than automatically
changing the key.

B014 is enabled by default on new installations. This can change CI results.
Disable it if it is not appropriate for your project:

```sql
SELECT pglinter.disable_rule('B014');
```

Existing installations do not acquire this rule automatically through the
current 2.0.0-to-2.0.1 upgrade.

---

### B015: Timestamp Without Time Zone

**Rule Code**: B015
**Name**: TimestampWithoutTimeZone
**Severity**: Warning
**Scope**: TABLE

This rule reports columns declared as `timestamp` or `timestamp without time
zone` on regular and partitioned user tables. Findings can indicate timezone,
DST, or cross-region issues.

The rule excludes system and temporary schemas, the `pglinter`, `_timescaledb`
and `timescaledb` schemas, dropped columns, and tables owned by PostgreSQL
extensions. `timestamptz`, `date`, and other column types are not reported.

B015 is disabled by default on new installations because local wall-clock
timestamps can be intentional. Existing installations do not acquire this rule
through the current 2.0.0-to-2.0.1 upgrade; `enable_rule('B015')` returns false
when the rule is absent.

Where B015 is installed, enable it explicitly if timezone-aware values are
preferred:

```sql
SELECT pglinter.enable_rule('B015');
```

Migration should be reviewed carefully:

```sql
ALTER TABLE application_events
ALTER COLUMN created_at TYPE timestamptz;
```

---

## Cluster Rules (C-series)

The following rule definitions are present in `pglinter.rules`, but their
`q4` queries are `NULL`. They currently report no violations, even when enabled.
Check these settings separately until violation queries are implemented.

### C001: Trust Authentication

**Rule Code**: C001
**Name**: PgHbaEntriesWithMethodTrustShouldNotExists
**Scope**: CLUSTER

Intended to flag `trust` authentication in `pg_hba.conf`. Review such entries
and use an authentication method appropriate for the deployment.

### C002: Trust or Password Authentication

**Rule Code**: C002
**Name**: PgHbaEntriesWithMethodTrustOrPasswordShouldNotExists
**Scope**: CLUSTER

Intended to flag `trust` or `password` authentication in `pg_hba.conf`. Review
such entries and use an authentication method appropriate for the deployment.

### C003: MD5 Password Encryption

**Rule Code**: C003
**Name**: PasswordEncryptionIsMd5
**Scope**: CLUSTER

Intended to flag `password_encryption = 'md5'`. Review migration to
`scram-sha-256`; existing passwords also need to be reset for new SCRAM
verifiers to be stored.

---

## Schema Rules (S-series)

Schema-level checks for functional namespace.

### S001: Schema Without Default Role Grants

**Rule Code**: S001
**Name**: SchemaWithDefaultRoleNotGranted
**Severity**: Warning
**Scope**: SCHEMA

**Description**: The schema has no default role. Means that future table will not be granted through a role. So you will have to re-execute grants on it.

**Message Template**: `Schema {object} has no default role.`

**Why This Matters**:

- Future tables won't automatically inherit proper permissions
- Requires manual grant management for each new table
- Can lead to access control gaps

**How to Fix**:

- Add a default privilege: `ALTER DEFAULT PRIVILEGES IN SCHEMA <schema> FOR USER <schema's owner>`

**SQL Example**:

```sql
-- Set default privileges for future tables
ALTER DEFAULT PRIVILEGES IN SCHEMA myschema
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO myschema_rw;

ALTER DEFAULT PRIVILEGES IN SCHEMA myschema
GRANT SELECT ON TABLES TO myschema_ro;
```

---

### S002: Environment-Named Schemas

**Rule Code**: S002
**Name**: SchemaPrefixedOrSuffixedWithEnvt
**Severity**: Warning
**Scope**: SCHEMA

**Description**: The schema is prefixed with one of staging,stg,preprod,prod,sandbox,sbox string. Means that when you refresh your preprod, staging environments from production, you have to rename the target schema from prod_to stg_ or something like. It is possible, but it is never easy.

**Message Template**: `Schema {object} is prefixed or suffixed with an environment name.`

**Why This Matters**:

- Environment-specific schemas complicate environment management
- Makes database refreshes and migrations more complex
- Can lead to deployment and configuration issues

**How to Fix**:

- Keep the same schema name across environments. Prefer prefix or suffix the database name

**Example**:

```sql
-- Instead of: myapp_prod.users, myapp_stg.users
-- Use: myapp.users in databases: myapp_prod, myapp_stg
```

---

### S003: Unsecured Public Schema Access

**Rule Code**: S003
**Name**: UnsecuredPublicSchema
**Severity**: Warning
**Scope**: SCHEMA

**Description**: Only authorized users should be allowed to create objects.

**Message Template**: `Schema {object} is unsecured: PUBLIC can create objects.`

**Why This Matters**:

- Allows any user to create objects in schemas
- Can lead to security vulnerabilities and unauthorized access
- Makes access control management difficult
- May result in unexpected objects being created by unprivileged users

**How to Fix**:

- `REVOKE CREATE ON SCHEMA <schema_name> FROM PUBLIC`

**SQL Example**:

```sql
-- Check which schemas allow public creation
SELECT nspname
FROM pg_namespace
WHERE HAS_SCHEMA_PRIVILEGE('public', nspname, 'CREATE')
AND nspname NOT IN ('information_schema', 'pg_catalog');

-- Secure a schema by revoking public creation privileges
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
REVOKE CREATE ON SCHEMA myschema FROM PUBLIC;

-- Grant creation privileges to specific roles only
GRANT CREATE ON SCHEMA myschema TO app_role;
```

---

### S004: Schema Owned by Internal/System Roles

**Rule Code**: S004
**Name**: OwnerSchemaIsInternalRole
**Severity**: Warning
**Scope**: SCHEMA

**Description**: Owner of schema should not be any internal pg roles, or owner is a superuser (not sure it is necesary).

**Message Template**: `Schema {object} is owned by an internal role or superuser.`

**Why This Matters**:

- Schemas owned by system roles or superusers can create security risks
- Makes proper role separation and access control difficult
- Can lead to privilege escalation issues
- Complicates backup and restore operations

**How to Fix**:

- Change schema owner to a functional role

**SQL Example**:

```sql
-- Find schemas owned by system roles or superusers
SELECT
    n.nspname AS schema_name,
    r.rolname AS owner_name,
    r.rolsuper AS is_superuser
FROM pg_namespace n
JOIN pg_roles r ON n.nspowner = r.oid
WHERE (
    r.rolsuper IS TRUE
    OR r.rolname LIKE 'pg_%'
    OR r.rolname = 'postgres'
)
AND n.nspname NOT IN ('information_schema', 'pg_catalog');

-- Change schema ownership to a functional role
ALTER SCHEMA myschema OWNER TO app_owner_role;
```

---

### S005: Schema and Table Owner Mismatch

**Rule Code**: S005
**Name**: SchemaOwnerDoNotMatchTableOwner
**Severity**: Warning
**Scope**: SCHEMA

**Description**: The schema owner and tables in the schema do not match.

**Message Template**: `Schema {object} and its tables have different owners.`

**Why This Matters**:

- Inconsistent ownership complicates maintenance and permissions
- Can create access control and security issues
- Makes backup, restore, and migration operations more complex
- Reduces administrative efficiency and clarity

**How to Fix**:

- For maintenance facilities, schema and tables owners should be the same

**SQL Example**:

```sql
-- Find schemas where table owners don't match schema owner
SELECT
    n.nspname AS schema_name,
    r_schema.rolname AS schema_owner,
    c.relname AS table_name,
    r_table.rolname AS table_owner
FROM pg_namespace n
JOIN pg_class c ON c.relnamespace = n.oid
JOIN pg_roles r_schema ON n.nspowner = r_schema.oid
JOIN pg_roles r_table ON c.relowner = r_table.oid
WHERE
    c.relkind = 'r'  -- regular tables only
    AND n.nspowner <> c.relowner  -- owners are different
    AND n.nspname NOT IN ('information_schema', 'pg_catalog');

-- Align table ownership with schema ownership
ALTER TABLE myschema.table1 OWNER TO schema_owner_role;
ALTER TABLE myschema.table2 OWNER TO schema_owner_role;

-- Or change all tables in a schema at once
DO $$
DECLARE
    rec RECORD;
BEGIN
    FOR rec IN
        SELECT tablename
        FROM pg_tables
        WHERE schemaname = 'myschema'
    LOOP
        EXECUTE 'ALTER TABLE myschema.' || rec.tablename || ' OWNER TO schema_owner_role';
    END LOOP;
END $$;
```

---

## Rule Management

### Viewing Rules

```sql
-- Show all available rules and their status
SELECT pglinter.show_rules();

-- Show only enabled rules
SELECT * FROM pglinter.rules WHERE enable = true;

-- Show rules by category
SELECT * FROM pglinter.rules WHERE code LIKE 'B%';

-- Get rule details
SELECT pglinter.explain_rule('B001');
```

### Enabling/Disabling Rules

```sql
-- Disable a specific rule
SELECT pglinter.disable_rule('B001');

-- Enable a specific rule
SELECT pglinter.enable_rule('B001');

-- Disable all rules
SELECT pglinter.disable_all_rules();

-- Enable all rules
SELECT pglinter.enable_all_rules();

-- Check if rule is enabled
SELECT pglinter.is_rule_enabled('B001');
```

### Rule Configuration

```sql
-- Check current rule settings
SELECT code, enable, scope
FROM pglinter.rules
WHERE code = 'B001';

-- Show q4 violation-location query used by a rule (for debugging)
SELECT pglinter.show_rule_queries('B001');
```

### Rule Execution

```sql
-- Get all violations for enabled rules
SELECT * FROM pglinter.get_violations();

-- Filter violations for a specific rule
SELECT * FROM pglinter.get_violations() WHERE rule_code = 'B001';
SELECT * FROM pglinter.get_violations() WHERE rule_code = 'S003';

-- Count violations per rule
SELECT rule_code, count(*) AS violation_count
FROM pglinter.get_violations()
GROUP BY rule_code
ORDER BY rule_code;
```

---

## Rule Import/Export

### YAML Configuration

Rules can be imported and exported in YAML format for version control and configuration management:

```sql
-- Export current rules to YAML
SELECT pglinter.export_rules_to_yaml();

-- Import rules from YAML content
SELECT pglinter.import_rules_from_yaml('
metadata:
  export_timestamp: "2024-01-01T00:00:00Z"
  total_rules: 25
  format_version: "1.0"
rules:
  - id: 1
    name: "HowManyTableWithoutPrimaryKey"
    code: "B001"
    enable: true
    scope: "BASE"
    message: "table without primary."
    fixes:
      - "create a primary key"
');

-- Import rules from YAML file
SELECT pglinter.import_rules_from_file('/path/to/rules.yaml');
```

---

## Best Practices

### Rule Selection by Environment

**Development Environment**:

- Enable applicable rules to catch issues early
- Focus on structural issues (B001, B008, B014)

**Staging Environment**:

- Enable applicable rules
- Focus on performance rules (B002, B003, B004)
- Test rule configurations before production

**Production Environment**:

- Enable applicable critical rules
- Monitor continuously for performance degradation
- Focus on security and performance rules

### Rule Prioritization

**High Priority** (Fix immediately):

- B008: Foreign key type mismatches
- S003: Schemas allowing public object creation
- B001: Missing primary keys on critical tables

**Medium Priority** (Plan fixes):

- B001: Missing primary keys (database-wide)
- B004: Unused indexes
- B003: Missing foreign key indexes

**Low Priority** (Improve over time):

- B005: Uppercase object names
- B010: Reserved keyword usage
- S002: Environment-named schemas

### Integration Strategies

**CI/CD Integration**:

```bash
# Get all violations as part of deployment pipeline
psql -c "SELECT * FROM pglinter.get_violations()"

# Check for violations from specific critical rules
psql -c "SELECT * FROM pglinter.get_violations() WHERE rule_code IN ('B001', 'S003')"
```

**Regular Monitoring**:

```sql
-- Get current violations for all enabled rules
SELECT * FROM pglinter.get_violations();
```

**Custom Rule Sets**:

```sql
-- Create environment-specific rule sets
-- Disable noisy rules in development
SELECT pglinter.disable_rule('B004');
SELECT pglinter.disable_rule('B005');
```

---

## Troubleshooting

### Common Issues

**Rule not triggering as expected**:

1. Check if rule is enabled: `SELECT enable FROM pglinter.rules WHERE code = 'B001';`
2. Inspect the q4 violation-location query for the rule: `SELECT pglinter.show_rule_queries('B001');`
3. Check whether the rule has a q4 query; C001–C003 do not currently report violations.

**Performance impact**:

1. Rules analyze system catalogs and statistics
2. Run during maintenance windows for large databases
3. Consider disabling resource-intensive rules if needed
4. Monitor execution time with `\timing` in psql

**False positives**:

1. Disable rules that don't apply to your use case
2. Document exceptions and reasoning

### Getting Help

- Review rule descriptions and examples in this documentation
- Check the violation locations for a rule: `SELECT pglinter.show_rule_queries('B001');`
- Use `pglinter.explain_rule('B001')` for detailed rule information
- Report issues and contribute improvements on GitHub

---

This documentation covers all currently implemented rules based on the actual `sql/rules.sql` definitions. New rules and features are added regularly - check the Functions Reference for the latest capabilities.
