-- INFOMAN1 Prelim Lab Exam: ToolShare Database DDL
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II

DROP DATABASE IF EXISTS toolshare_prelim;
CREATE DATABASE toolshare_prelim;
USE toolshare_prelim;

-- 1. Core parent tables (no foreign key dependencies)
CREATE TABLE storage_location (
    location_code VARCHAR(10)  NOT NULL,
    description   VARCHAR(100) NOT NULL,
    PRIMARY KEY (location_code)
);

CREATE TABLE member (
    member_id   INT          NOT NULL,
    member_name VARCHAR(100) NOT NULL,
    phone       VARCHAR(20)  NULL,
    join_date   DATE         NOT NULL,
    PRIMARY KEY (member_id)
);

CREATE TABLE certification (
    cert_id   INT          NOT NULL,
    cert_name VARCHAR(100) NOT NULL,
    PRIMARY KEY (cert_id)
);

-- 2. Child entity referencing storage_location
CREATE TABLE tool (
    tool_id       INT          NOT NULL,
    tool_name     VARCHAR(100) NOT NULL,
    category      VARCHAR(50)  NOT NULL,
    purchase_date DATE         NOT NULL,
    location_code VARCHAR(10)  NOT NULL,
    PRIMARY KEY (tool_id),
    CONSTRAINT fk_tool_location
        FOREIGN KEY (location_code) REFERENCES storage_location (location_code)
);

-- 3. Associative / junction tables resolving M:N relationships
CREATE TABLE tool_requirement (
    tool_id INT NOT NULL,
    cert_id INT NOT NULL,
    PRIMARY KEY (tool_id, cert_id),
    CONSTRAINT fk_tool_req_tool
        FOREIGN KEY (tool_id) REFERENCES tool (tool_id),
    CONSTRAINT fk_tool_req_cert
        FOREIGN KEY (cert_id) REFERENCES certification (cert_id)
);

CREATE TABLE member_certification (
    member_id       INT  NOT NULL,
    cert_id         INT  NOT NULL,
    completion_date DATE NOT NULL,
    PRIMARY KEY (member_id, cert_id),
    CONSTRAINT fk_member_cert_member
        FOREIGN KEY (member_id) REFERENCES member (member_id),
    CONSTRAINT fk_member_cert_cert
        FOREIGN KEY (cert_id) REFERENCES certification (cert_id)
);

CREATE TABLE borrowing (
    borrow_id   INT  NOT NULL,
    member_id   INT  NOT NULL,
    tool_id     INT  NOT NULL,
    borrow_date DATE NOT NULL,
    return_date DATE NULL,
    PRIMARY KEY (borrow_id),
    CONSTRAINT fk_borrowing_member
        FOREIGN KEY (member_id) REFERENCES member (member_id),
    CONSTRAINT fk_borrowing_tool
        FOREIGN KEY (tool_id) REFERENCES tool (tool_id)
);

-- 4. Schema verification
SHOW TABLES;
DESCRIBE storage_location;
DESCRIBE member;
DESCRIBE certification;
DESCRIBE tool;
DESCRIBE tool_requirement;
DESCRIBE member_certification;
DESCRIBE borrowing;
