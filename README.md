# Healthcare HL7 Message Routing

MuleSoft 4 application for HL7 ADT message routing — 2027 NPN MuleSoft Hackathon.

## Overview
Watches a directory for HL7 ADT files, parses and validates them, routes by event type (A01/A02/A03/A08), persists patient and encounter records to MySQL, publishes normalised clinical events to a VM queue, and writes HL7 acknowledgements.

## Architecture
- API-LED Architecture
- File → Parse → Validate → Route → DB → Queue → ACK
- PHI-safe logging (no patient name, DOB, address, or phone in logs)

## Components Used
| Component | Version |
|-----------|---------|
| Mule Runtime | 4.12.2 |
| mule-file-connector | 1.5.6 |
| mule-db-connector | 1.16.5 |
| mule-vm-connector | 2.0.2 |
| mule-http-connector | 1.11.3 |
| mule-apikit-module | 1.12.2 |
| mysql-connector-java | 8.0.30 |
| MUnit | 3.7.3 |

## Flows
| File | Description |
|------|-------------|
| `healthcare-hl7-routing.xml` | Global config, DB, VM queue, error handler |
| `file-ingestion-flow.xml` | File listener — watches C:\HL7\inbound |
| `hl7-parse-validate-subflow.xml` | HL7 parsing and structural validation |
| `event-routing-flow.xml` | Choice router A01/A02/A03/A08 |
| `patient-persist-subflow.xml` | Patient upsert, duplicate check, ordering |
| `encounter-persist-subflow.xml` | Encounter create/update/close |
| `queue-publish-subflow.xml` | Normalised clinical event → VM queue |
| `ack-generation-subflow.xml` | HL7 AA/AE/AR acknowledgement writer |
| `quarantine-subflow.xml` | Quarantine + reason file |
| `monitoring-api-flow.xml` | RAML-backed health/status API |

## Database
MySQL — database: `healthcare_hl7`
Tables: `patients`, `patient_encounters`, `hl7_message_log`

Run `src/main/resources/db-schema.sql` in MySQL Workbench before starting.

## Directory Structure (Windows)
```
C:\HL7\inbound\        ← drop HL7 files here
C:\HL7\in-process\     ← files being processed
C:\HL7\processed\      ← successfully processed
C:\HL7\quarantine\     ← rejected/malformed files
C:\HL7\outbound-ack\   ← HL7 ACK files written here
```

## Supported HL7 Event Types
| Event | Description |
|-------|-------------|
| A01 | Patient Admit |
| A02 | Patient Transfer |
| A03 | Patient Discharge |
| A08 | Update Patient Demographics |

## Monitoring API
```
GET http://localhost:8081/api/health
GET http://localhost:8081/api/messages/status
GET http://localhost:8081/api/messages/{controlId}
```

## MUnit Tests (13 tests)
Covers all event types + negative scenarios: malformed, missing PID, unsupported event, unsupported version, duplicate, out-of-order, A03 without encounter, empty file, PHI check.

## Prerequisites
- Anypoint Studio 7.x
- Mule Runtime 4.12.2
- Java 17
- MySQL 8.x running on localhost:3306

## Project Info
- **Hackathon**: 2027 Nurture Partner Network (NPN) MuleSoft
- **Organization**: Cognizant
- **Challenge**: Healthcare HL7 Message Routing (Use Case 07)
