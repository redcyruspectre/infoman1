# Veterinary Clinic Final Project Application (`app/`)

Cumulative MySQL-backed Java/JDBC application for INFOMAN1 Finals Milestones F1–F5.

## Prerequisites
- JDK 21+ (verified on Java 25.0.1 LTS)
- MySQL Server 8.0.16+ (verified on MySQL 9.7.2)
- MySQL Connector/J (`mysql-connector-j-9.2.0.jar` placed in `app/lib/`)

## Setup
1. Initialize the database using the Week 13 SQL scripts in order:
   ```powershell
   mysql -h 127.0.0.1 -P 3307 -u root -p -e "CREATE DATABASE IF NOT EXISTS vetclinic_final;"
   Get-Content -Raw week13/schema.sql | mysql -h 127.0.0.1 -P 3307 -u root -p -D vetclinic_final
   Get-Content -Raw week13/seed.sql   | mysql -h 127.0.0.1 -P 3307 -u root -p -D vetclinic_final
   Get-Content -Raw week13/views.sql  | mysql -h 127.0.0.1 -P 3307 -u root -p -D vetclinic_final
   ```
2. Copy `app/.env.example` to `app/.env` and set your local MySQL credentials (`app/.env` is excluded by `.gitignore`).
3. Download MySQL Connector/J into `app/lib/mysql-connector-j-9.2.0.jar`:
   ```powershell
   Invoke-WebRequest -Uri "https://repo1.maven.org/maven2/com/mysql/mysql-connector-j/9.2.0/mysql-connector-j-9.2.0.jar" -OutFile "app/lib/mysql-connector-j-9.2.0.jar"
   ```
4. Compile:
   ```powershell
   New-Item -ItemType Directory -Path app/build -Force | Out-Null
   javac -d app/build app/src/VetClinicApp.java
   ```
5. Run CLI read verification or start the local web read interface:
   ```powershell
   # CLI read mode (prints live rows from v_appointment_schedule and v_vaccine_inventory_usage)
   java -cp "app/build;app/lib/mysql-connector-j-9.2.0.jar" VetClinicApp --cli

   # Filtered CLI read using a PreparedStatement bound parameter
   java -cp "app/build;app/lib/mysql-connector-j-9.2.0.jar" VetClinicApp --cli --status=SCHEDULED

   # Local HTTP read interface at http://127.0.0.1:8085
   java -cp "app/build;app/lib/mysql-connector-j-9.2.0.jar" VetClinicApp
   ```
