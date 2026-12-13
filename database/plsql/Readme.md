# LICENSE GUARD – PHASE V: PL/SQL DEVELOPMENT

## Student Information

| Field | Details |
|---|---|
| Student Name | SAYINZOGA Reine Esther KEZA |
| Student ID | 20251SEN227 |
| Group | B |
| Course | INSY 8311 – Database Development with PL/SQL |
| Instructor | Eric Maniraguha |
| Project Name | License Guard |
| Database | Oracle Database |

---

## 1. Project Overview

License Guard is a database system designed to monitor streaming content licences and country compliance. It tracks movies and TV shows, their licensors, the countries where they are allowed to be published, and their licence expiry dates.

The system prevents a streaming platform from publishing a title in a country when its licence has expired or does not cover that country. It also identifies licences approaching their expiry dates and generates alerts to support timely renewals.

The system is developed using Oracle PL/SQL, including procedures, functions, packages, explicit cursors, exception handling, transaction management and analytical queries.

---

# 2. Design Questions and Answers

## Question 1: Which business problem does each of your procedures and functions solve, and why should that logic live in the database rather than in the application?

### Functions

| Function | Business purpose |
|---|---|
| `fn_is_valid_country` | Checks whether a country exists in the COUNTRY table. |
| `fn_is_licensed` | Checks whether a title has a valid licence covering a particular country and date. |
| `fn_days_remaining` | Calculates the number of days remaining before a licence expires. |
| `fn_licence_daily_cost` | Calculates the daily cost of a licence. |
| `fn_get_title_id` | Finds a title's internal database ID using its original dataset ID. |

### Procedures

| Procedure | Business purpose |
|---|---|
| `sp_add_licence` | Registers a new licence and its covered countries. |
| `sp_renew_licence` | Extends an existing licence and records the renewal. |
| `sp_publish_title` | Publishes a title only after checking its licence validity and country coverage. |
| `sp_cancel_licence` | Cancels a licence and handles its affected publications. |
| `sp_generate_alerts` | Identifies licences approaching expiry and creates alerts. |

### Why use PL/SQL?

These operations directly depend on the database records and relationships. Keeping the business rules inside Oracle makes them available to different applications without repeating the same validation logic.

It also helps maintain data consistency, prevents invalid publications and allows database operations to be processed efficiently.

## Question 2: How will your code keep working if the data type or size of a column changes later?

I will use Oracle's `%TYPE` and `%ROWTYPE` attributes instead of declaring variables with fixed data types wherever possible.

- `%TYPE` allows a variable to use the same data type as an existing table column.
- `%ROWTYPE` allows a record variable to represent an entire database row.

For example:

```sql
v_title_id TITLE.TITLE_ID%TYPE;
v_end_date LICENCE.END_DATE%TYPE;
v_licence LICENCE%ROWTYPE;
```

This reduces the need to manually change variable declarations when the corresponding database column changes.

It also makes the code easier to maintain and reduces data type inconsistencies.

## Question 3: Which values in your code might change in the future, and how will you avoid writing them directly into the code?

Some business values may change as the streaming platform grows.

Examples include:

- The number of days before licence expiry when an alert should be generated.
- Licence fees and renewal costs.
- The countries covered by a licence.
- Licence statuses such as ACTIVE, EXPIRED and CANCELLED.
- The rules used to determine whether a title can be published.

Country information, licence details and fees will be retrieved from the database tables rather than repeatedly written into application logic.

Business thresholds that may change should be maintained as configurable values, such as package constants or a configuration table, instead of being duplicated throughout the code.

This makes future updates easier and reduces the risk of inconsistent business rules.

## Question 4: Which Oracle errors can each subprogram raise, and how will you turn them into messages a user can understand?

Errors can occur when a user provides invalid information, when a record does not exist, or when a database operation violates a constraint.

Examples include:

| Oracle exception | Possible situation | User-friendly response |
|---|---|---|
| `NO_DATA_FOUND` | A requested title or licence does not exist. | The requested record was not found. |
| `TOO_MANY_ROWS` | A query returns more records than expected. | The requested record is not unique. |
| `DUP_VAL_ON_INDEX` | A duplicate record is inserted. | This record already exists. |
| `VALUE_ERROR` | An invalid value or conversion occurs. | Please provide a valid value. |
| `ZERO_DIVIDE` | A calculation attempts to divide by zero. | The calculation cannot be completed. |
| `OTHERS` | An unexpected database error occurs. | The operation could not be completed. |

I will use predefined Oracle exceptions and user-defined exceptions to handle business rule violations.

For example, an expired licence or a licence that does not cover the requested country must prevent publication.

The system will provide meaningful error messages instead of displaying confusing technical errors to users.

## Question 5: Where should each COMMIT happen: inside the procedure or in the program that calls it? Why?

Transaction control should generally be managed by the program that calls the procedure.

This allows several database operations to be treated as one transaction.

For example, when registering a licence, the system must insert the licence record and its covered countries. If inserting one of the countries fails, the entire operation should be rolled back so that incomplete licence information is not saved.

I will use:

- `COMMIT` to permanently save successful operations.
- `ROLLBACK` to undo unsuccessful operations.
- `SAVEPOINT` to identify a point to which a transaction can return.

The alert-generation process and audit logging will follow their specifically defined transaction requirements.

This approach helps protect the consistency of the database.

## Question 6: What does each window-function result tell you about your business, and what decision could someone make from it?

I will use five analytical queries to understand licensing activities.

| Analytical query | Window function | Business value |
|---|---|---|
| Licence ranking | `RANK()` | Identifies titles with the highest number of licensing agreements. |
| Country licence ranking | `DENSE_RANK()` | Identifies countries with the most licensed titles. |
| Licence expiry comparison | `LAG()` | Compares a licence's expiry date with its previous licence expiry date. |
| Licence cost comparison | `AVG() OVER()` | Compares individual licence costs with the average licence cost. |
| Licence cost running total | `SUM() OVER()` | Shows how licensing expenditure accumulates over time. |

These results can help management identify important markets, monitor licensing expenses, compare renewal periods and make better licensing decisions.

## Question 7: How will you prove that every object you created compiled without errors?

I will use the `40_verify_compile.sql` script to verify the compilation status of all PL/SQL objects.

The verification process will:

1. Recompile the schema's PL/SQL objects.
2. Display the created functions, procedures, package and package body.
3. Check their compilation status.
4. Display any errors recorded in `USER_ERRORS`.
5. Check for invalid objects.
6. Verify dependencies on the `PKG_LICENCE_GUARD` package.

The project should have 12 valid PL/SQL objects:

- 5 functions.
- 5 procedures.
- 1 package specification.
- 1 package body.

I will also execute the testing scripts and save screenshots showing successful results.

## Question 8: What naming convention will you use for procedures, functions, packages, cursors, exceptions, parameters and variables, and why does a convention matter?

I will use consistent prefixes to make the code easier to understand and maintain.

| Database object | Naming convention | Example |
|---|---|---|
| Procedures | `sp_` | `sp_add_licence` |
| Functions | `fn_` | `fn_is_licensed` |
| Packages | `pkg_` | `pkg_licence_guard` |
| Cursors | `cur_` | `cur_expiring_licences` |
| Exceptions | `ex_` | `ex_invalid_licence` |
| Parameters | `p_` | `p_title_id` |
| Variables | `v_` | `v_end_date` |
| Constants | `c_` | `c_alert_days` |

Using a consistent naming convention makes it easier to identify database objects, distinguish parameters from variables and understand the purpose of different parts of the code.

---

# 3. Testing Strategy

Every procedure and function will be tested using three categories:

1. **Normal tests:** Verify that valid inputs produce the expected results.
2. **Boundary tests:** Verify behaviour at important limits, such as the licence start date and expiry date.
3. **Invalid-input tests:** Verify that invalid country codes, missing records, expired licences and other incorrect inputs are rejected.

The following test scripts will be used:

| Test script | Purpose |
|---|---|
| `31_test_functions.sql` | Tests all five functions. |
| `32_test_procedures.sql` | Tests all five procedures. |
| `33_test_package.sql` | Tests package operations, cursor processing and the nightly job. |
| `34_test_transactions.sql` | Tests COMMIT, ROLLBACK and SAVEPOINT. |
| `40_verify_compile.sql` | Verifies successful compilation. |

Test results will record the expected and actual outputs to demonstrate whether each operation passes or fails.

---

# 4. Conclusion

License Guard uses Oracle PL/SQL to enforce streaming licence rules, protect country-level publication rights and monitor licence expiry.

By using functions, procedures, packages, cursors, window functions, exception handling and transaction management, the system provides a structured way to manage licensing information and support reliable streaming catalogue operations.

The implementation will be tested against normal, boundary and invalid scenarios to ensure that the database behaves according to the defined business rules.

**Project:** License Guard  
**Student:** SAYINZOGA Reine Esther KEZA  
**Student ID:** 20251SEN227  
**Group:** B