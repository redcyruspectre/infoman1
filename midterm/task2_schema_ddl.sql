-- INFOMAN1 Midterm Lab Exam: Task 2 — 3NF Schema DDL with Constraints
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II

USE eventhub_midterm;

DROP TABLE IF EXISTS session_speakers;
DROP TABLE IF EXISTS booking_sessions;
DROP TABLE IF EXISTS bookings;
DROP TABLE IF EXISTS speakers;
DROP TABLE IF EXISTS venues;
DROP TABLE IF EXISTS organizers;

-- Organizers table (eliminates transitive organizer name and email from bookings)
CREATE TABLE organizers (
    organizer_id INT PRIMARY KEY,
    organizer_name VARCHAR(100) NOT NULL,
    organizer_email VARCHAR(100) NOT NULL,
    CONSTRAINT uq_organizers_email UNIQUE (organizer_email)
) ENGINE=InnoDB;

-- Venues table (eliminates transitive venue city and capacity from bookings)
CREATE TABLE venues (
    venue_code VARCHAR(20) PRIMARY KEY,
    venue_name VARCHAR(100) NOT NULL,
    venue_city VARCHAR(50) NOT NULL,
    venue_capacity INT NOT NULL,
    CONSTRAINT chk_venue_capacity CHECK (venue_capacity > 0)
) ENGINE=InnoDB;

-- Bookings table (one row per event booking with default status)
CREATE TABLE bookings (
    booking_id INT PRIMARY KEY,
    booking_date DATE NOT NULL,
    event_title VARCHAR(150) NOT NULL,
    booking_status VARCHAR(20) NOT NULL DEFAULT 'CONFIRMED',
    organizer_id INT NOT NULL,
    venue_code VARCHAR(20) NOT NULL,
    CONSTRAINT fk_bookings_organizer FOREIGN KEY (organizer_id) REFERENCES organizers(organizer_id),
    CONSTRAINT fk_bookings_venue FOREIGN KEY (venue_code) REFERENCES venues(venue_code)
) ENGINE=InnoDB;

-- Booking sessions table (composite PK preserves per-booking session pricing and tickets)
CREATE TABLE booking_sessions (
    booking_id INT NOT NULL,
    session_code VARCHAR(20) NOT NULL,
    ticket_category VARCHAR(50) NOT NULL DEFAULT 'Standard',
    ticket_price DECIMAL(8,2) NOT NULL,
    tickets_booked INT NOT NULL DEFAULT 1,
    PRIMARY KEY (booking_id, session_code),
    CONSTRAINT fk_sessions_booking FOREIGN KEY (booking_id) REFERENCES bookings(booking_id),
    CONSTRAINT chk_ticket_price CHECK (ticket_price >= 0.00),
    CONSTRAINT chk_tickets_booked CHECK (tickets_booked > 0)
) ENGINE=InnoDB;

-- Speakers table (atomic speaker entities)
CREATE TABLE speakers (
    speaker_id INT AUTO_INCREMENT PRIMARY KEY,
    speaker_name VARCHAR(100) NOT NULL,
    CONSTRAINT uq_speakers_name UNIQUE (speaker_name)
) ENGINE=InnoDB;

-- Junction table resolving many-to-many relationship between booking_sessions and speakers
CREATE TABLE session_speakers (
    booking_id INT NOT NULL,
    session_code VARCHAR(20) NOT NULL,
    speaker_id INT NOT NULL,
    PRIMARY KEY (booking_id, session_code, speaker_id),
    CONSTRAINT fk_ss_session FOREIGN KEY (booking_id, session_code)
        REFERENCES booking_sessions(booking_id, session_code),
    CONSTRAINT fk_ss_speaker FOREIGN KEY (speaker_id)
        REFERENCES speakers(speaker_id)
) ENGINE=InnoDB;
