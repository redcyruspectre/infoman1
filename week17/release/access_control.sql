-- INFOMAN1 Week 17 (F5 Release): Sanitized Least-Privilege Access Control Template
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II
-- Execution Order: 4 of 4 (copy to gitignored *.local.sql, replace placeholders, run as maintainer, then delete local copy)
--
-- SECURITY NOTICE — NEVER COMMIT REAL PASSWORDS:
--   1. Copy-Item week17/release/access_control.sql week17/release/access_control.local.sql
--   2. Replace <LOCAL_APP_PASSWORD> and <LOCAL_REPORT_PASSWORD> with strong local values.
--      If installing into a non-default database name, replace `vetclinic_final` in the copy.
--   3. Execute as maintainer (password supplied via local env/prompt, never CLI flags).
--   4. Delete week17/release/access_control.local.sql afterward.
--
-- Note: Uses CREATE USER IF NOT EXISTS (never silently drops/overwrites accounts) and omits FLUSH PRIVILEGES.

-- 1. Core host-restricted identities (loopback 127.0.0.1 only; no wildcard '%')
CREATE USER IF NOT EXISTS 'vetclinic_app'@'127.0.0.1'
  IDENTIFIED BY '<LOCAL_APP_PASSWORD>';

CREATE USER IF NOT EXISTS 'vetclinic_report'@'127.0.0.1'
  IDENTIFIED BY '<LOCAL_REPORT_PASSWORD>';

-- 2. Object-level runtime grants for VetClinicApp (no DDL, no broad db.* grant)
GRANT SELECT, INSERT, UPDATE, DELETE ON vetclinic_final.owner TO 'vetclinic_app'@'127.0.0.1';
GRANT SELECT, INSERT, UPDATE, DELETE ON vetclinic_final.pet TO 'vetclinic_app'@'127.0.0.1';
GRANT SELECT, UPDATE ON vetclinic_final.vaccine TO 'vetclinic_app'@'127.0.0.1';
GRANT SELECT, INSERT ON vetclinic_final.vaccination_record TO 'vetclinic_app'@'127.0.0.1';
GRANT SELECT ON vetclinic_final.veterinarian TO 'vetclinic_app'@'127.0.0.1';
GRANT SELECT ON vetclinic_final.v_appointment_schedule TO 'vetclinic_app'@'127.0.0.1';
GRANT SELECT ON vetclinic_final.v_vaccine_inventory_usage TO 'vetclinic_app'@'127.0.0.1';

-- 3. Read-only reporting identity (approved view only; zero base-table privileges)
GRANT SELECT ON vetclinic_final.v_appointment_schedule TO 'vetclinic_report'@'127.0.0.1';

-- 4. Optional scoped backup/restore rehearsal accounts (uncomment in local copy only when rehearsing restore)
-- CREATE USER IF NOT EXISTS 'vetclinic_backup'@'127.0.0.1' IDENTIFIED BY '<LOCAL_BACKUP_PASSWORD>';
-- GRANT SELECT, SHOW VIEW, LOCK TABLES ON vetclinic_f5_source.* TO 'vetclinic_backup'@'127.0.0.1';
--
-- CREATE USER IF NOT EXISTS 'vetclinic_restore'@'127.0.0.1' IDENTIFIED BY '<LOCAL_RESTORE_PASSWORD>';
-- GRANT SELECT, INSERT, UPDATE, DELETE, CREATE, DROP, ALTER, INDEX, REFERENCES, CREATE VIEW, SHOW VIEW
--   ON vetclinic_f5_restore_check.* TO 'vetclinic_restore'@'127.0.0.1';
--
-- CREATE USER IF NOT EXISTS 'vetclinic_restore_app'@'127.0.0.1' IDENTIFIED BY '<LOCAL_RESTORE_APP_PASSWORD>';
-- GRANT SELECT, INSERT, UPDATE, DELETE ON vetclinic_f5_restore_check.owner TO 'vetclinic_restore_app'@'127.0.0.1';
-- GRANT SELECT, INSERT, UPDATE, DELETE ON vetclinic_f5_restore_check.pet TO 'vetclinic_restore_app'@'127.0.0.1';
-- GRANT SELECT, UPDATE ON vetclinic_f5_restore_check.vaccine TO 'vetclinic_restore_app'@'127.0.0.1';
-- GRANT SELECT, INSERT ON vetclinic_f5_restore_check.vaccination_record TO 'vetclinic_restore_app'@'127.0.0.1';
-- GRANT SELECT ON vetclinic_f5_restore_check.veterinarian TO 'vetclinic_restore_app'@'127.0.0.1';
-- GRANT SELECT ON vetclinic_f5_restore_check.v_appointment_schedule TO 'vetclinic_restore_app'@'127.0.0.1';
-- GRANT SELECT ON vetclinic_f5_restore_check.v_vaccine_inventory_usage TO 'vetclinic_restore_app'@'127.0.0.1';

SHOW GRANTS FOR 'vetclinic_app'@'127.0.0.1';
SHOW GRANTS FOR 'vetclinic_report'@'127.0.0.1';
