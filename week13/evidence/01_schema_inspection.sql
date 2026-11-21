-- 01_schema_inspection.sql: Verify MySQL version, tables, views, and constraints
SELECT VERSION() AS mysql_version;
SHOW FULL TABLES;

SELECT TABLE_NAME, CONSTRAINT_NAME, CONSTRAINT_TYPE
FROM information_schema.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = DATABASE()
ORDER BY TABLE_NAME, CONSTRAINT_TYPE, CONSTRAINT_NAME;

SHOW CREATE TABLE owner\G
SHOW CREATE TABLE veterinarian\G
SHOW CREATE TABLE pet\G
SHOW CREATE TABLE vaccine\G
SHOW CREATE TABLE appointment\G
SHOW CREATE TABLE vaccination_record\G
SHOW CREATE VIEW v_appointment_schedule\G
SHOW CREATE VIEW v_vaccine_inventory_usage\G
