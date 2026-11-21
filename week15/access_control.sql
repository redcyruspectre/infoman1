-- INFOMAN1 Week 15 (F3): Database Accounts and Least Privilege (Sanitized Template)
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II
-- Target Server: MySQL Community Server 9.7.2 (127.0.0.1:3307)
-- Prerequisites: week13/schema.sql, week13/seed.sql, and week13/views.sql loaded into vetclinic_final.
--
-- SECURITY NOTICE — DO NOT COMMIT REAL PASSWORDS:
-- 1. Copy this template to a gitignored local file:
--      Copy-Item week15/access_control.sql week15/access_control.local.sql
-- 2. Replace <LOCAL_APP_PASSWORD> and <LOCAL_REPORT_PASSWORD> with strong generated passwords.
-- 3. Execute locally as your administrative/maintainer account (never from the application):
--      $env:MYSQL_PWD = '<ADMIN_PASSWORD>'
--      Get-Content -Raw week15/access_control.local.sql | mysql -h 127.0.0.1 -P 3307 -u root
--      Remove-Item Env:MYSQL_PWD
-- 4. Delete week15/access_control.local.sql after provisioning.
--
-- Note: Uses CREATE USER IF NOT EXISTS so existing accounts are never silently dropped or overwritten.
-- Note: MySQL 8.0+ / 9.7 updates grant tables automatically on CREATE USER / GRANT / REVOKE;
--       FLUSH PRIVILEGES is not needed and system tables are not edited directly.

-- 1. Create host-restricted accounts (loopback 127.0.0.1 only; no wildcard '%' host)
CREATE USER IF NOT EXISTS 'vetclinic_app'@'127.0.0.1'
  IDENTIFIED BY '<LOCAL_APP_PASSWORD>';

CREATE USER IF NOT EXISTS 'vetclinic_report'@'127.0.0.1'
  IDENTIFIED BY '<LOCAL_REPORT_PASSWORD>';

-- 2. Grant least-privilege runtime permissions to vetclinic_app (no DDL, no broad db.* grant)
-- Principal CRUD tables (owner and pet)
GRANT SELECT, INSERT, UPDATE, DELETE
  ON vetclinic_final.owner
  TO 'vetclinic_app'@'127.0.0.1';

GRANT SELECT, INSERT, UPDATE, DELETE
  ON vetclinic_final.pet
  TO 'vetclinic_app'@'127.0.0.1';

-- Atomic vaccination workflow tables (no INSERT/DELETE on vaccine; no UPDATE/DELETE on clinical history)
GRANT SELECT, UPDATE
  ON vetclinic_final.vaccine
  TO 'vetclinic_app'@'127.0.0.1';

GRANT SELECT, INSERT
  ON vetclinic_final.vaccination_record
  TO 'vetclinic_app'@'127.0.0.1';

-- Read-only lookup table and approved views used by VetClinicApp
GRANT SELECT
  ON vetclinic_final.veterinarian
  TO 'vetclinic_app'@'127.0.0.1';

GRANT SELECT
  ON vetclinic_final.v_appointment_schedule
  TO 'vetclinic_app'@'127.0.0.1';

GRANT SELECT
  ON vetclinic_final.v_vaccine_inventory_usage
  TO 'vetclinic_app'@'127.0.0.1';

-- 3. Grant read-only report access strictly on the approved view (zero base-table privileges)
GRANT SELECT
  ON vetclinic_final.v_appointment_schedule
  TO 'vetclinic_report'@'127.0.0.1';

-- 4. Inspect effective grants for both restricted identities
SHOW GRANTS FOR 'vetclinic_app'@'127.0.0.1';
SHOW GRANTS FOR 'vetclinic_report'@'127.0.0.1';

-- 5. Revoke and restore rehearsal for vetclinic_report (run manually during verification)
-- Step A (admin): revoke approved view read access
-- REVOKE SELECT ON vetclinic_final.v_appointment_schedule FROM 'vetclinic_report'@'127.0.0.1';
-- SHOW GRANTS FOR 'vetclinic_report'@'127.0.0.1';
--
-- Step B (fresh vetclinic_report session): confirm SELECT on v_appointment_schedule now fails (ERROR 1142)
--
-- Step C (admin): restore only the intended SELECT privilege on the approved view
-- GRANT SELECT ON vetclinic_final.v_appointment_schedule TO 'vetclinic_report'@'127.0.0.1';
-- SHOW GRANTS FOR 'vetclinic_report'@'127.0.0.1';
--
-- Step D (fresh vetclinic_report session): confirm SELECT on v_appointment_schedule works again
