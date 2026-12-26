<p aling="center">
<img src="images/pglinter_logo.png" alt="PGLinter Logo" width="300">
</p>

# PG Linter Documentation

In recent years, DBAs were more involved with the database engine itself: creating instances, configuring backups, and monitoring systems and also, overseeing developers' activities.
Today, in the DBRE world where databases are cloud-managed, developers and operations teams often work independently, without a dedicated DBA.

So databases objects lives their own life, created by persons that do their best. It can be usefull to be able to detect some wrong design creation (for example foreign keys created accross differents schemas...). That's what pglinter was created for.

This extension is not designed for DBAs who often have their own tools and scripts to detect those potential problems, but for developers, operations teams, or CI pipelines that do not have deep knowledge on database best practices.

Database linting and analysis for PostgreSQL
===============================================================================

`pglinter` is a PostgreSQL extension that analyzes your database for potential issues, performance problems, and best practice violations. Written in Rust using pgrx, it provides deep integration with PostgreSQL for efficient database analysis.

Since v2, pglinter does not generate SARIF output. It returns the violating
PostgreSQL objects and their rule codes through `pglinter.get_violations()`.

The project has a **rule-based approach** to database analysis. You can enable or disable specific rules to match your organization's requirements.

The main goal of this extension is to offer **database quality by design**. We believe that database analysis should be integrated into your development workflow, allowing teams to catch potential issues early in the development cycle.

## Key Features

* **Performance Analysis**: Detect unused indexes, missing indexes.
* **Schema Validation**: Check for proper primary keys, foreign key indexing, and schema design
* **Security Auditing**: Identify potential schema privilege issues
* **Violation Objects**: Lists PostgreSQL objects reported by enabled rules
* **Configurable Rules**: Enable or disable rules based on your needs

## Rule Categories

PG Linter organizes its analysis rules into three main categories:

### Base Rules (B-series)

Database-wide checks that report affected tables, indexes, columns and other objects:

* **B001**: Tables without primary keys
* **B002**: Redundant indexes
* **B003**: Tables without indexes on foreign keys
* **B004**: Unused indexes
* **B005**: Objects with uppercase names
* **B006**: Tables never selected
* **B007**: Foreign keys outside their schema
* **B008**: Foreign key type mismatches
* **B009**: Tables sharing a trigger function
* **B010**: Objects using reserved keywords
* **B011**: Multiple table owners in a schema
* **B012**: Primary keys with more than four columns
* **B013**: Trigger functions with unbounded cursors
* **B014**: Potentially non-surrogate primary keys
* **B015**: Columns using timestamp without time zone

### Cluster Rules (C-series)

PostgreSQL cluster configuration rule definitions. They currently have no
violation query and do not report findings:

* **C001**: `trust` authentication in `pg_hba.conf`
* **C002**: `trust` or `password` authentication in `pg_hba.conf`
* **C003**: `password_encryption` set to `md5`

### Schema Rules (S-series)

Schema-level checks:

* **S001**: Schemas without default role grants
* **S002**: Environment-prefixed or suffixed schemas
* **S003**: Schemas with public CREATE privileges
* **S004**: Schemas owned by internal roles or superusers
* **S005**: Schema and table owner mismatches

## Quick Start

### **Installation**

```sql
  CREATE EXTENSION pglinter;
```

### **Run Analysis**

```sql
   -- Get all violations for enabled rules
   SELECT * FROM pglinter.get_violations();

   -- Filter violations for a specific rule
   SELECT * FROM pglinter.get_violations() WHERE rule_code = 'B001';
```

### **Manage Rules**

```sql
   -- Show all rules
   SELECT pglinter.show_rules();

   -- Disable a specific rule
   SELECT pglinter.disable_rule('B001');

   -- Get rule explanation
   SELECT pglinter.explain_rule('B002');
```

## Documentation Structure

* **[Configuration](configure.md)**: How to configure rules
* **[Functions Reference](functions/README.md)**: Complete function reference
* **[Rule Reference](rules/README.md)**: Detailed description of all rules
* **[How-To Guides](how-to/README.md)**: Practical guides for common scenarios

## Integration

pglinter is designed to integrate seamlessly into your development workflow:

* **CI/CD Pipelines**: Query `pglinter.get_violations()` and consume the returned rule/object list
* **Database Migrations**: Run checks after schema changes
* **Monitoring**: Schedule regular database health checks
* **Code Reviews**: Include database analysis in your review process

## Support

* **Issues**: [GitHub Issues](https://github.com/pmpetit/pglinter/issues)
* **Discussions**: [GitHub Discussions](https://github.com/pmpetit/pglinter/discussions)
