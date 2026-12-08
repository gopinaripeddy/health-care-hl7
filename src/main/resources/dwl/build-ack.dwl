/**
 * build-ack.dwl
 * Generates HL7 v2 acknowledgement messages (AA, AE, AR).
 * Exact format matches the hackathon specification.
 * Uses \r (CR) as HL7 segment terminator.
 * PHI-safe: no patient demographics in ACK output.
 */
%dw 2.0
output text/plain

var CR = "\r"

var parsedHL7       = vars.parsedHL7 default {}
var ackCode         = vars.ackCode default "AA"
var controlId       = vars.messageControlId default "UNKNOWN"
var eventType       = vars.eventType default "A01"
var validationError = vars.validationError default vars.quarantineReason default ""

var sendingFacility  = parsedHL7.sendingFacility default "CHN_GENERAL"
var sendingApp       = parsedHL7.sendingApp default "HIS_REG"

// Generate ACK control ID and timestamp
var ackControlId  = "ACK" ++ controlId
var ackTimestamp  = now() as String {format: "yyyyMMddHHmmss"}
var msgTypeField  = "ACK^" ++ eventType

// Build MSH segment for ACK (sender/receiver swapped per HL7 spec)
var mshSegment = "MSH|^~\\&|MULE_INTEG|CLINICAL_HUB|" ++
    sendingApp ++ "|" ++ sendingFacility ++ "|" ++
    ackTimestamp ++ "||" ++
    msgTypeField ++ "|" ++ ackControlId ++ "|P|2.5"

// Build MSA segment
var msaText =
    if (ackCode == "AA")      "Message processed successfully"
    else if (ackCode == "AE") (validationError default "Validation failure - see ERR segment")
    else                       (validationError default "Message rejected - unsupported or malformed")

var msaSegment = "MSA|" ++ ackCode ++ "|" ++ controlId ++ "|" ++ msaText

// Build ERR segment for AE and AR
var errSegment =
    if (ackCode == "AE")
        "ERR|" ++ (
            if (validationError contains "PID")  "PID^1^3^101^Required field missing"
            else if (validationError contains "PV1") "PV1^1^1^101^Required segment missing"
            else if (validationError contains "EVN") "EVN^1^1^101^Required segment missing"
            else if (validationError contains "MSH-10") "MSH^1^10^101^Required field missing"
            else if (validationError contains "MRN")    "PID^1^3^101^Required field missing"
            else "MSH^1^0^101^Validation failure"
        )
    else if (ackCode == "AR")
        "ERR|" ++ (
            if (validationError contains "Unsupported HL7 version") "MSH^1^11^200^Unsupported HL7 version"
            else if (validationError contains "Unsupported event")  "MSH^1^9^200^Unsupported event type"
            else if (validationError contains "MSH segment")        "MSH^1^0^102^Malformed message structure"
            else if (validationError contains "Empty file")         "MSH^1^0^102^Empty message"
            else "MSH^1^0^102^Application reject"
        )
    else ""

---
// Assemble segments with CR terminator (HL7 standard)
mshSegment ++ CR ++
msaSegment ++ CR ++
(if (ackCode != "AA" and errSegment != "") errSegment ++ CR else "")
