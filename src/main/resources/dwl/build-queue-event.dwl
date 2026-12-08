/**
 * build-queue-event.dwl
 * Builds the normalised clinical event JSON for the VM queue.
 * Exact format matches the hackathon specification.
 * PHI-safe: no patient names, DOB, address, or phone included.
 */
%dw 2.0
output application/json

var eventTypeMap = {
    "A01": "PATIENT_ADMITTED",
    "A02": "PATIENT_TRANSFERRED",
    "A03": "PATIENT_DISCHARGED",
    "A08": "PATIENT_UPDATED"
}

var patientClassMap = {
    "I": "INPATIENT",
    "O": "OUTPATIENT",
    "E": "EMERGENCY",
    "P": "PREADMIT",
    "R": "RECURRING",
    "B": "OBSTETRICS",
    "C": "COMMERCIAL"
}

var eventType    = vars.eventType default ""
var parsedHL7    = vars.parsedHL7 default {}
var patientClass = parsedHL7.patientClass default ""

fun formatHL7DateTime(ts) =
    if (ts == null or ts == "") null
    else if (sizeOf(ts as String) < 8) null
    else do {
        var s = ts as String
        var y  = s[0 to 3]
        var mo = s[4 to 5]
        var d  = s[6 to 7]
        var h  = if (sizeOf(s) >= 10) s[8 to 9]   else "00"
        var mi = if (sizeOf(s) >= 12) s[10 to 11]  else "00"
        var sc = if (sizeOf(s) >= 14) s[12 to 13]  else "00"
        ---
        (y ++ "-" ++ mo ++ "-" ++ d ++ "T" ++ h ++ ":" ++ mi ++ ":" ++ sc ++ "+05:30")
    }

---
{
    correlationId:    vars.correlationId default "",
    eventType:        eventTypeMap[eventType] default ("UNKNOWN_" ++ eventType),
    hl7MessageType:   parsedHL7.hl7MessageType default "",
    messageControlId: vars.messageControlId default "",
    sendingFacility:  parsedHL7.sendingFacility default "",
    eventTimestamp:   formatHL7DateTime(parsedHL7.eventTimestamp default "") default "",
    publishedAt:      now() as String {format: "yyyy-MM-dd'T'HH:mm:ss.SSSXXX"},
    payload: {
        patientKey:          vars.patientKey default "",
        medicalRecordNumber: vars.mrn default "",
        encounterId:         vars.encounterId default "",
        accountNumber:       parsedHL7.accountNumber default "",
        patientClass:        patientClassMap[patientClass] default patientClass,
        assignedLocation: {
            ward:     parsedHL7.assignedLocation.ward default "",
            room:     parsedHL7.assignedLocation.room default "",
            bed:      parsedHL7.assignedLocation.bed default "",
            facility: parsedHL7.assignedLocation.facility default ""
        },
        attendingDoctorId: parsedHL7.attendingDoctorId default "",
        serviceSpecialty:  parsedHL7.serviceSpecialty default "",
        admitDateTime:     formatHL7DateTime(parsedHL7.admitDateTime default "") default null,
        dischargeDateTime: if (eventType == "A03") formatHL7DateTime(parsedHL7.eventTimestamp default "") else null,
        hasKnownAllergies: parsedHL7.hasKnownAllergies default false
    }
}
