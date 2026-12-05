-- INFOMAN1 Week 17 (F5 Release): Veterinary Clinic Final Schema
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II
-- Target MySQL Server: 8.0.16+ (verified on MySQL Community Server 9.7.2, InnoDB)
-- Execution Order: 1 of 4 (run inside a newly created empty database; no destructive DROP DATABASE)

CREATE TABLE IF NOT EXISTS owner (
    owner_id     INT AUTO_INCREMENT,
    first_name   VARCHAR(50)  NOT NULL,
    last_name    VARCHAR(50)  NOT NULL,
    phone_number VARCHAR(15)  NOT NULL,
    email        VARCHAR(100) NOT NULL,
    PRIMARY KEY (owner_id),
    CONSTRAINT uq_owner_phone UNIQUE (phone_number),
    CONSTRAINT uq_owner_email UNIQUE (email)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS veterinarian (
    vet_id         INT AUTO_INCREMENT,
    first_name     VARCHAR(50)  NOT NULL,
    last_name      VARCHAR(50)  NOT NULL,
    license_no     VARCHAR(30)  NOT NULL,
    specialization VARCHAR(100) NOT NULL,
    PRIMARY KEY (vet_id),
    CONSTRAINT uq_vet_license UNIQUE (license_no)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS pet (
    pet_id   INT AUTO_INCREMENT,
    owner_id INT NOT NULL,
    pet_name VARCHAR(50) NOT NULL,
    species  VARCHAR(30) NOT NULL,
    age      TINYINT UNSIGNED NOT NULL,
    PRIMARY KEY (pet_id),
    CONSTRAINT fk_pet_owner FOREIGN KEY (owner_id) REFERENCES owner(owner_id),
    CONSTRAINT chk_pet_age CHECK (age <= 40)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS vaccine (
    vaccine_id      INT AUTO_INCREMENT,
    vaccine_name    VARCHAR(100) NOT NULL,
    unit_fee        DECIMAL(8,2) NOT NULL,
    doses_available INT NOT NULL DEFAULT 0,
    PRIMARY KEY (vaccine_id),
    CONSTRAINT uq_vaccine_name UNIQUE (vaccine_name),
    CONSTRAINT chk_vaccine_fee CHECK (unit_fee >= 0.00),
    CONSTRAINT chk_vaccine_doses CHECK (doses_available >= 0)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS appointment (
    appointment_id   INT AUTO_INCREMENT,
    pet_id           INT NOT NULL,
    vet_id           INT NOT NULL,
    appointment_date DATETIME NOT NULL,
    reason_for_visit VARCHAR(255) NOT NULL,
    consultation_fee DECIMAL(8,2) NOT NULL DEFAULT 500.00,
    status           VARCHAR(20)  NOT NULL DEFAULT 'SCHEDULED',
    PRIMARY KEY (appointment_id),
    CONSTRAINT fk_appointment_pet FOREIGN KEY (pet_id) REFERENCES pet(pet_id),
    CONSTRAINT fk_appointment_vet FOREIGN KEY (vet_id) REFERENCES veterinarian(vet_id),
    CONSTRAINT chk_appointment_fee CHECK (consultation_fee >= 0.00),
    CONSTRAINT chk_appointment_status CHECK (status IN ('SCHEDULED', 'COMPLETED', 'CANCELLED'))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS vaccination_record (
    pet_id           INT NOT NULL,
    vaccine_id       INT NOT NULL,
    vet_id           INT NOT NULL,
    vaccination_date DATE NOT NULL,
    notes            VARCHAR(255) NULL,
    PRIMARY KEY (pet_id, vaccine_id, vaccination_date),
    CONSTRAINT fk_vacc_pet FOREIGN KEY (pet_id) REFERENCES pet(pet_id),
    CONSTRAINT fk_vacc_vaccine FOREIGN KEY (vaccine_id) REFERENCES vaccine(vaccine_id),
    CONSTRAINT fk_vacc_vet FOREIGN KEY (vet_id) REFERENCES veterinarian(vet_id)
) ENGINE=InnoDB;
