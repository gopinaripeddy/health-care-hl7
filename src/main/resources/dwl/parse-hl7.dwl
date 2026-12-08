/**
 * parse-hl7.dwl
 * Parses a pipe-delimited HL7 v2 message into a structured object.
 * Performs structural validation per hackathon requirements.
 * PHI-safe: demographics are included for DB persistence only.
 * Callers must NOT log the full output of this transform.
 *
 * Supported event types: A01, A02, A03, A08
 * Supported HL7 versions: 2.5, 2.6
 */
%dw 2.0
output application/json

// -------------------------------------------------------
// Normalise raw content
// -------------------------------------------------------
var rawContent = (payload as String) default ""
var isEmpty    = sizeOf(trim(rawContent)) == 0

var normalised = rawContent
    replace /\r\n/ with "\n"
    replace /\r/   with "\n"

var allLines = normalised splitBy "\n"

// Strip comment lines (starting with #) and blank lines
var segments = allLines
    map trim($)
    filter ($ != "" and !($ startsWith "#"))

// -------------------------------------------------------
// First segment must be MSH
// -------------------------------------------------------
var firstSeg  = segments[0] default ""
var hasMSH    = firstSeg startsWith "MSH|"

// -------------------------------------------------------
// Parse MSH
// -------------------------------------------------------
var mshFields       = if (hasMSH) firstSeg splitBy "|" else []
var msgTypeRaw      = mshFields[8] default ""
var msgTypeParts    = msgTypeRaw splitBy "^"
var eventType       = msgTypeParts[1] default ""
var hl7Version      = mshFields[11] default ""
var messageControlId = trim(mshFields[9] default "")
var messageTimestamp = mshFields[6] default ""
var sendingApp      = mshFields[2] default ""
var sendingFacility = mshFields[3] default ""
var receivingApp    = mshFields[4] default ""
var receivingFacility = mshFields[5] default ""

var supportedVersions = ["2.5", "2.6"]
var isVersionOk = supportedVersions contains hl7Version

var supportedEvents = ["A01", "A02", "A03", "A08"]

// -------------------------------------------------------
// Parse EVN
// -------------------------------------------------------
var evnLine   = (segments filter ($ startsWith "EVN|"))[0] default ""
var evnFields = if (evnLine != "") evnLine splitBy "|" else []
var eventTimestamp = evnFields[2] default ""

// -------------------------------------------------------
// Parse PID
// -------------------------------------------------------
var pidLine   = (segments filter ($ startsWith "PID|"))[0] default ""
var pidFields = if (pidLine != "") pidLine splitBy "|" else []
var mrnRaw    = (pidFields[3] default "") splitBy "^"
var mrn       = trim(mrnRaw[0] default "")
var nameField = (pidFields[5] default "") splitBy "^"
var pid11     = (pidFields[11] default "") splitBy "^"
var accountNumberRaw = (pidFields[18] default "") splitBy "^"

// -------------------------------------------------------
// Parse PV1
// -------------------------------------------------------
var pv1Line   = (segments filter ($ startsWith "PV1|"))[0] default ""
var pv1Fields = if (pv1Line != "") pv1Line splitBy "|" else []
var location  = (pv1Fields[3] default "") splitBy "^"
var doctorField = (pv1Fields[7] default "") splitBy "^"
var admitDt   = pv1Fields[44] default evnFields[2] default ""

// -------------------------------------------------------
// Parse NK1 and AL1 (optional)
// -------------------------------------------------------
var nk1Line = (segments filter ($ startsWith "NK1|"))[0] default null
var al1Line = (segments filter ($ startsWith "AL1|"))[0] default null

// -------------------------------------------------------
// Structural Validation
// Priority order matters - most critical checked first
// -------------------------------------------------------
var validationError =
    if (isEmpty)
        "Empty file - no content to process"
    else if (!hasMSH)
        "MSH segment missing or not first segment"
    else if (messageControlId == "")
        "MSH-10 message control ID is missing"
    else if (!isVersionOk)
        ("Unsupported HL7 version: " ++ hl7Version ++ ". Supported: " ++ (supportedVersions joinBy ","))
    else if (evnLine == "")
        "Missing required EVN segment"
    else if (pidLine == "")
        "Missing required PID segment"
    else if (mrn == "")
        "PID-3 medical record number (MRN) is empty or missing"
    else if (pv1Line == "" and (eventType == "A01" or eventType == "A02" or eventType == "A03"))
        ("Missing required PV1 segment for event type " ++ eventType)
    else
        null

---
{
    // -------------------------------------------------------
    // Validation result
    // -------------------------------------------------------
    valid:           validationError == null,
    validationError: validationError,

    // -------------------------------------------------------
    // Message metadata (safe to log)
    // -------------------------------------------------------
    eventType:        eventType,
    hl7MessageType:   msgTypeRaw,
    hl7Version:       hl7Version,
    messageControlId: messageControlId,
    messageTimestamp: messageTimestamp,
    eventTimestamp:   eventTimestamp,
    sendingFacility:  sendingFacility,
    sendingApp:       sendingApp,
    receivingApp:     receivingApp,
    receivingFacility: receivingFacility,

    // -------------------------------------------------------
    // Patient identity (for DB persistence - do NOT log)
    // -------------------------------------------------------
    mrn:           mrn,
    accountNumber: accountNumberRaw[0] default "",

    // -------------------------------------------------------
    // Encounter / clinical data
    // -------------------------------------------------------
    patientClass: pv1Fields[2] default "",
    assignedLocation: {
        ward:     location[0] default "",
        room:     location[1] default "",
        bed:      location[2] default "",
        facility: location[3] default ""
    },
    attendingDoctorId: doctorField[0] default "",
    serviceSpecialty:  pv1Fields[10] default "",
    admitDateTime:     admitDt,
    dischargeDateTime: null,

    // -------------------------------------------------------
    // Full patient demographics - for DB write only, NEVER log
    // -------------------------------------------------------
    patient: {
        familyName:   nameField[0] default "",
        givenName:    nameField[1] default "",
        middleName:   nameField[2] default "",
        dateOfBirth:  pidFields[7] default "",
        gender:       pidFields[8] default "",
        addressLine1: pid11[0] default "",
        city:         pid11[2] default "",
        state:        pid11[3] default "",
        postalCode:   pid11[4] default "",
        country:      pid11[5] default "",
        phone:        pidFields[13] default "",
        maritalStatus: pidFields[16] default ""
    },

    // -------------------------------------------------------
    // Optional segment presence flags
    // -------------------------------------------------------
    hasKnownAllergies: al1Line != null,
    hasNextOfKin:      nk1Line != null
}
