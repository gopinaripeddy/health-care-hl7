-- ============================================================
-- Healthcare HL7 Message Routing - Database Schema
-- Run this script in MySQL Workbench before starting the app
-- ============================================================

SET FOREIGN_KEY_CHECKS = 0;

DROP DATABASE IF EXISTS healthcare_hl7;

CREATE DATABASE healthcare_hl7
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE healthcare_hl7;

SET FOREIGN_KEY_CHECKS = 1;

-- ============================================================
-- Table 1: patients
-- ============================================================
CREATE TABLE patients (
    patient_key       VARCHAR(30)  NOT NULL,
    mrn               VARCHAR(30)  NOT NULL,
    family_name       VARCHAR(80)  NOT NULL,
    given_name        VARCHAR(80),
    middle_name       VARCHAR(80),
    date_of_birth     DATE,
    gender            CHAR(1),
    address_line1     VARCHAR(200),
    city              VARCHAR(60),
    state             VARCHAR(60),
    postal_code       VARCHAR(12),
    country           CHAR(2),
    contact_phone     VARCHAR(20),
    marital_status    CHAR(1),
    last_msg_datetime DATETIME     NOT NULL,
    last_control_id   VARCHAR(40),
    updated_at        DATETIME,
    PRIMARY KEY (patient_key),
    UNIQUE KEY uq_patients_mrn (mrn)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE INDEX idx_patients_mrn      ON patients (mrn);
CREATE INDEX idx_patients_last_msg ON patients (last_msg_datetime);

-- ============================================================
-- Table 2: patient_encounters
-- ============================================================
CREATE TABLE patient_encounters (
    encounter_id       VARCHAR(30)  NOT NULL,
    patient_key        VARCHAR(30)  NOT NULL,
    account_number     VARCHAR(30),
    patient_class      VARCHAR(15)  NOT NULL,
    facility           VARCHAR(30),
    ward               VARCHAR(20),
    room               VARCHAR(20),
    bed                VARCHAR(10),
    attending_doctor   VARCHAR(20),
    service_specialty  VARCHAR(20),
    admit_datetime     DATETIME,
    discharge_datetime DATETIME,
    encounter_status   VARCHAR(15)  NOT NULL DEFAULT 'OPEN',
    PRIMARY KEY (encounter_id),
    KEY fk_enc_patient_idx (patient_key),
    CONSTRAINT fk_enc_patient FOREIGN KEY (patient_key)
        REFERENCES patients (patient_key)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE INDEX idx_enc_status         ON patient_encounters (encounter_status);
CREATE INDEX idx_enc_patient_status ON patient_encounters (patient_key, encounter_status);

-- ============================================================
-- Table 3: hl7_message_log
-- ============================================================
CREATE TABLE hl7_message_log (
    control_id        VARCHAR(40)  NOT NULL,
    file_name         VARCHAR(200) NOT NULL,
    message_type      VARCHAR(15)  NOT NULL,
    sending_facility  VARCHAR(30),
    msg_datetime      DATETIME     NOT NULL,
    mrn               VARCHAR(30),
    processing_status VARCHAR(20)  NOT NULL,
    ack_code          CHAR(2),
    reject_reason     VARCHAR(255),
    correlation_id    VARCHAR(50),
    received_at       DATETIME,
    PRIMARY KEY (control_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE INDEX idx_msg_log_mrn      ON hl7_message_log (mrn);
CREATE INDEX idx_msg_log_status   ON hl7_message_log (processing_status);
CREATE INDEX idx_msg_log_received ON hl7_message_log (received_at);
CREATE INDEX idx_msg_log_msg_type ON hl7_message_log (message_type);

-- ============================================================
-- Triggers for auto-timestamps
-- ============================================================
CREATE TRIGGER trg_patients_insert
    BEFORE INSERT ON patients
    FOR EACH ROW
    SET NEW.updated_at = NOW();

CREATE TRIGGER trg_patients_update
    BEFORE UPDATE ON patients
    FOR EACH ROW
    SET NEW.updated_at = NOW();

CREATE TRIGGER trg_msg_log_insert
    BEFORE INSERT ON hl7_message_log
    FOR EACH ROW
    SET NEW.received_at = NOW();

-- ============================================================
-- Verify - should show 3 tables
-- ============================================================
SHOW TABLES;
DESCRIBE patients;
DESCRIBE patient_encounters;
DESCRIBE hl7_message_log;
