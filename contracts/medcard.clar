;; MedCard - Blockchain Emergency Health Card System
;; A decentralized system for managing and sharing verified medical history

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PATIENT-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-REGISTERED (err u102))
(define-constant ERR-INVALID-INPUT (err u103))
(define-constant ERR-ACCESS-DENIED (err u104))
(define-constant ERR-NO-ACCESS-GRANTED (err u105))
(define-constant ERR-RECORD-NOT-FOUND (err u106))
(define-constant ERR-EMERGENCY-REQUEST-EXISTS (err u107))
(define-constant ERR-NO-EMERGENCY-REQUEST (err u108))

;; Data variables
(define-data-var record-counter uint u0)
(define-data-var access-log-counter uint u0)

;; Patient profile structure
(define-map patients
  principal
  {
    name: (string-ascii 100),
    age: uint,
    gender: (string-ascii 20),
    blood-type: (string-ascii 5),
    registered-at: uint,
    is-active: bool
  }
)

;; Emergency contacts
(define-map emergency-contacts
  principal
  {
    contact-name: (string-ascii 100),
    relationship: (string-ascii 50),
    phone: (string-ascii 20),
    added-at: uint
  }
)

;; Medical records - comprehensive health history
(define-map medical-records
  { patient: principal, record-id: uint }
  {
    record-type: (string-ascii 50),
    description: (string-ascii 500),
    date-recorded: uint,
    severity: (string-ascii 20),
    recorded-by: principal
  }
)

;; Allergies tracking
(define-map allergies
  { patient: principal, allergy-id: uint }
  {
    allergen: (string-ascii 100),
    reaction: (string-ascii 200),
    severity: (string-ascii 20),
    recorded-at: uint
  }
)

;; Current medications
(define-map medications
  { patient: principal, medication-id: uint }
  {
    medication-name: (string-ascii 100),
    dosage: (string-ascii 50),
    frequency: (string-ascii 50),
    prescriber: (string-ascii 100),
    start-date: uint,
    is-active: bool
  }
)

;; Medical conditions
(define-map conditions
  { patient: principal, condition-id: uint }
  {
    condition-name: (string-ascii 100),
    diagnosed-date: uint,
    status: (string-ascii 20),
    notes: (string-ascii 300)
  }
)

;; Access control - who can view patient records
(define-map access-grants
  { patient: principal, provider: principal }
  {
    granted-at: uint,
    expires-at: uint,
    is-active: bool,
    access-level: (string-ascii 20)
  }
)

;; Emergency access requests
(define-map emergency-requests
  { patient: principal, provider: principal }
  {
    requested-at: uint,
    reason: (string-ascii 200),
    status: (string-ascii 20)
  }
)

;; Access audit log
(define-map access-logs
  uint
  {
    patient: principal,
    accessor: principal,
    access-type: (string-ascii 50),
    timestamp: uint,
    data-accessed: (string-ascii 100)
  }
)

;; Counters for each patient's records
(define-map patient-record-count principal uint)
(define-map patient-allergy-count principal uint)
(define-map patient-medication-count principal uint)
(define-map patient-condition-count principal uint)

;; Private helper functions

;; Check if patient is registered
(define-private (is-patient-registered (patient principal))
  (is-some (map-get? patients patient))
)

;; Check if caller has access to patient records
(define-private (has-access (patient principal) (accessor principal))
  (or
    (is-eq patient accessor)
    (match (map-get? access-grants { patient: patient, provider: accessor })
      grant (get is-active grant)
      false
    )
  )
)


;; Public functions

;; Register a new patient
(define-public (register-patient (name (string-ascii 100)) (age uint) (gender (string-ascii 20)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (not (is-patient-registered caller)) ERR-ALREADY-REGISTERED)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (> age u0) ERR-INVALID-INPUT)
    
    (map-set patients caller
      {
        name: name,
        age: age,
        gender: gender,
        blood-type: "",
        registered-at: stacks-block-height,
        is-active: true
      }
    )
    (map-set patient-record-count caller u0)
    (map-set patient-allergy-count caller u0)
    (map-set patient-medication-count caller u0)
    (map-set patient-condition-count caller u0)
    (ok true)
  )
)

;; Update patient basic information
(define-public (update-patient-info (name (string-ascii 100)) (age uint) (gender (string-ascii 20)))
  (let
    (
      (caller tx-sender)
      (patient-data (unwrap! (map-get? patients caller) ERR-PATIENT-NOT-FOUND))
    )
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (> age u0) ERR-INVALID-INPUT)
    
    (map-set patients caller
      (merge patient-data { name: name, age: age, gender: gender })
    )
    (ok true)
  )
)

;; Update blood type
(define-public (update-blood-type (blood-type (string-ascii 5)))
  (let
    (
      (caller tx-sender)
      (patient-data (unwrap! (map-get? patients caller) ERR-PATIENT-NOT-FOUND))
    )
    (asserts! (> (len blood-type) u0) ERR-INVALID-INPUT)
    (map-set patients caller
      (merge patient-data { blood-type: blood-type })
    )
    (ok true)
  )
)

;; Add emergency contact
(define-public (add-emergency-contact (contact-name (string-ascii 100)) (relationship (string-ascii 50)) (phone (string-ascii 20)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-patient-registered caller) ERR-PATIENT-NOT-FOUND)
    (asserts! (> (len contact-name) u0) ERR-INVALID-INPUT)
    
    (map-set emergency-contacts caller
      {
        contact-name: contact-name,
        relationship: relationship,
        phone: phone,
        added-at: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Add a medical record
(define-public (add-medical-record (record-type (string-ascii 50)) (description (string-ascii 500)) (severity (string-ascii 20)))
  (let
    (
      (caller tx-sender)
      (current-count (default-to u0 (map-get? patient-record-count caller)))
    )
    (asserts! (is-patient-registered caller) ERR-PATIENT-NOT-FOUND)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    
    (map-set medical-records { patient: caller, record-id: current-count }
      {
        record-type: record-type,
        description: description,
        date-recorded: stacks-block-height,
        severity: severity,
        recorded-by: caller
      }
    )
    (map-set patient-record-count caller (+ current-count u1))
    (ok current-count)
  )
)

;; Add an allergy
(define-public (add-allergy (allergen (string-ascii 100)) (reaction (string-ascii 200)) (severity (string-ascii 20)))
  (let
    (
      (caller tx-sender)
      (current-count (default-to u0 (map-get? patient-allergy-count caller)))
    )
    (asserts! (is-patient-registered caller) ERR-PATIENT-NOT-FOUND)
    (asserts! (> (len allergen) u0) ERR-INVALID-INPUT)
    
    (map-set allergies { patient: caller, allergy-id: current-count }
      {
        allergen: allergen,
        reaction: reaction,
        severity: severity,
        recorded-at: stacks-block-height
      }
    )
    (map-set patient-allergy-count caller (+ current-count u1))
    (ok current-count)
  )
)

;; Add a medication
(define-public (add-medication (medication-name (string-ascii 100)) (dosage (string-ascii 50)) (frequency (string-ascii 50)) (prescriber (string-ascii 100)))
  (let
    (
      (caller tx-sender)
      (current-count (default-to u0 (map-get? patient-medication-count caller)))
    )
    (asserts! (is-patient-registered caller) ERR-PATIENT-NOT-FOUND)
    (asserts! (> (len medication-name) u0) ERR-INVALID-INPUT)
    
    (map-set medications { patient: caller, medication-id: current-count }
      {
        medication-name: medication-name,
        dosage: dosage,
        frequency: frequency,
        prescriber: prescriber,
        start-date: stacks-block-height,
        is-active: true
      }
    )
    (map-set patient-medication-count caller (+ current-count u1))
    (ok current-count)
  )
)

;; Deactivate a medication
(define-public (deactivate-medication (medication-id uint))
  (let
    (
      (caller tx-sender)
      (med-data (unwrap! (map-get? medications { patient: caller, medication-id: medication-id }) ERR-RECORD-NOT-FOUND))
    )
    (asserts! (is-patient-registered caller) ERR-PATIENT-NOT-FOUND)
    
    (map-set medications { patient: caller, medication-id: medication-id }
      (merge med-data { is-active: false })
    )
    (ok true)
  )
)

;; Add a medical condition
(define-public (add-condition (condition-name (string-ascii 100)) (status (string-ascii 20)) (notes (string-ascii 300)))
  (let
    (
      (caller tx-sender)
      (current-count (default-to u0 (map-get? patient-condition-count caller)))
    )
    (asserts! (is-patient-registered caller) ERR-PATIENT-NOT-FOUND)
    (asserts! (> (len condition-name) u0) ERR-INVALID-INPUT)
    
    (map-set conditions { patient: caller, condition-id: current-count }
      {
        condition-name: condition-name,
        diagnosed-date: stacks-block-height,
        status: status,
        notes: notes
      }
    )
    (map-set patient-condition-count caller (+ current-count u1))
    (ok current-count)
  )
)

;; Grant access to a healthcare provider
(define-public (grant-access (provider principal) (duration uint) (access-level (string-ascii 20)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-patient-registered caller) ERR-PATIENT-NOT-FOUND)
    (asserts! (not (is-eq caller provider)) ERR-INVALID-INPUT)
    (asserts! (> duration u0) ERR-INVALID-INPUT)
    
    (map-set access-grants { patient: caller, provider: provider }
      {
        granted-at: stacks-block-height,
        expires-at: (+ stacks-block-height duration),
        is-active: true,
        access-level: access-level
      }
    )
    (ok true)
  )
)

;; Revoke access from a provider
(define-public (revoke-access (provider principal))
  (let
    (
      (caller tx-sender)
      (grant (unwrap! (map-get? access-grants { patient: caller, provider: provider }) ERR-NO-ACCESS-GRANTED))
    )
    (asserts! (is-patient-registered caller) ERR-PATIENT-NOT-FOUND)
    
    (map-set access-grants { patient: caller, provider: provider }
      (merge grant { is-active: false })
    )
    (ok true)
  )
)

;; Request emergency access (by provider)
(define-public (request-emergency-access (patient principal) (reason (string-ascii 200)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-patient-registered patient) ERR-PATIENT-NOT-FOUND)
    (asserts! (not (is-eq caller patient)) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? emergency-requests { patient: patient, provider: caller })) ERR-EMERGENCY-REQUEST-EXISTS)
    
    (map-set emergency-requests { patient: patient, provider: caller }
      {
        requested-at: stacks-block-height,
        reason: reason,
        status: "pending"
      }
    )
    (ok true)
  )
)

;; Approve emergency access request
(define-public (approve-emergency-access (provider principal) (duration uint))
  (let
    (
      (caller tx-sender)
      (request (unwrap! (map-get? emergency-requests { patient: caller, provider: provider }) ERR-NO-EMERGENCY-REQUEST))
    )
    (asserts! (is-patient-registered caller) ERR-PATIENT-NOT-FOUND)
    (asserts! (is-eq (get status request) "pending") ERR-INVALID-INPUT)
    
    ;; Update request status
    (map-set emergency-requests { patient: caller, provider: provider }
      (merge request { status: "approved" })
    )
    
    ;; Grant access
    (map-set access-grants { patient: caller, provider: provider }
      {
        granted-at: stacks-block-height,
        expires-at: (+ stacks-block-height duration),
        is-active: true,
        access-level: "emergency"
      }
    )
    (ok true)
  )
)

;; Deny emergency access request
(define-public (deny-emergency-access (provider principal))
  (let
    (
      (caller tx-sender)
      (request (unwrap! (map-get? emergency-requests { patient: caller, provider: provider }) ERR-NO-EMERGENCY-REQUEST))
    )
    (asserts! (is-patient-registered caller) ERR-PATIENT-NOT-FOUND)
    (asserts! (is-eq (get status request) "pending") ERR-INVALID-INPUT)
    
    (map-set emergency-requests { patient: caller, provider: provider }
      (merge request { status: "denied" })
    )
    (ok true)
  )
)

;; Read-only functions

;; Get patient profile
(define-read-only (get-patient-profile (patient principal))
  (ok (map-get? patients patient))
)

;; Get emergency contact
(define-read-only (get-emergency-contact (patient principal))
  (if (has-access patient tx-sender)
    (ok (map-get? emergency-contacts patient))
    ERR-ACCESS-DENIED
  )
)

;; Get specific medical record
(define-read-only (get-medical-record (patient principal) (record-id uint))
  (if (has-access patient tx-sender)
    (ok (map-get? medical-records { patient: patient, record-id: record-id }))
    ERR-ACCESS-DENIED
  )
)

;; Get specific allergy
(define-read-only (get-allergy (patient principal) (allergy-id uint))
  (if (has-access patient tx-sender)
    (ok (map-get? allergies { patient: patient, allergy-id: allergy-id }))
    ERR-ACCESS-DENIED
  )
)

;; Get specific medication
(define-read-only (get-medication (patient principal) (medication-id uint))
  (if (has-access patient tx-sender)
    (ok (map-get? medications { patient: patient, medication-id: medication-id }))
    ERR-ACCESS-DENIED
  )
)

;; Get specific condition
(define-read-only (get-condition (patient principal) (condition-id uint))
  (if (has-access patient tx-sender)
    (ok (map-get? conditions { patient: patient, condition-id: condition-id }))
    ERR-ACCESS-DENIED
  )
)

;; Get record counts
(define-read-only (get-record-counts (patient principal))
  (if (has-access patient tx-sender)
    (ok {
      medical-records: (default-to u0 (map-get? patient-record-count patient)),
      allergies: (default-to u0 (map-get? patient-allergy-count patient)),
      medications: (default-to u0 (map-get? patient-medication-count patient)),
      conditions: (default-to u0 (map-get? patient-condition-count patient))
    })
    ERR-ACCESS-DENIED
  )
)

;; Get access grant status
(define-read-only (get-access-grant (patient principal) (provider principal))
  (ok (map-get? access-grants { patient: patient, provider: provider }))
)

;; Get emergency request status
(define-read-only (get-emergency-request (patient principal) (provider principal))
  (ok (map-get? emergency-requests { patient: patient, provider: provider }))
)

;; Get access log entry
(define-read-only (get-access-log (log-id uint))
  (ok (map-get? access-logs log-id))
)

;; Check if patient is registered
(define-read-only (is-registered (patient principal))
  (ok (is-patient-registered patient))
)

;; Check if accessor has access to patient records
(define-read-only (check-access (patient principal) (accessor principal))
  (ok (has-access patient accessor))
)

;; title: medcard
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

