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

The project has a **rule-based approach** to database analysis. This means you can enable or disable specific rules and configure thresholds to match your organization's standards and requirements.

The main goal of this extension is to offer **database quality by design**. We believe that database analysis should be integrated into your development workflow, allowing teams to catch potential issues early in the development cycle.

## Key Features

* **Performance Analysis**: Detect unused indexes, missing indexes.
* **Schema Validation**: Check for proper primary keys, foreign key indexing, and schema design
* **Security Auditing**: Identify potential security risks and configuration issues
* **Violation Objects**: Lists PostgreSQL objects reported by enabled rules
* **Configurable Rules**: Enable/disable rules and adjust thresholds based on your needs

## Rule Categories

PG Linter organizes its analysis rules into four main categories:

### Base Rules (B-series)

Database-wide checks that analyze overall database health and structure. This type of overview is intended more for non-developers and provides a comprehensive perspective on the database as a whole.
Individual object names are not important in this context.

* **B001**: Tables without primary keys
* **B002**: Redundant indexes
* **B003**: Tables without indexes on foreign keys
* **B004**: Unused indexes
* **B005**: Unsecured public schema
* **B006**: Tables with uppercase names/columns

### Cluster Rules (C-series)

PostgreSQL cluster configuration checks:

* **C001**: Memory configuration issues (max_connections * work_mem > available RAM)
* **C002**: Insecure pg_hba.conf entries
* **C003**: MD5 password encryption (deprecated, blocks PG18+ upgrades)

### Schema Rules (S-series)

Schema-level checks:

* **S001**: Schemas without proper privileges
* **S002**: Schemas with public privileges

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

* **[Configuration](configure.md)**: How to configure rules and thresholds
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
