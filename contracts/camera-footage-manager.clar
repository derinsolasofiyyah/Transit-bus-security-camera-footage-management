;; Camera Footage Manager Smart Contract
;; Manages transit surveillance footage, access requests, and investigation support

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-already-accessed (err u104))
(define-constant err-footage-expired (err u105))
(define-constant err-invalid-request (err u106))

;; Status constants
(define-constant status-active u1)
(define-constant status-expired u2)
(define-constant status-archived u3)
(define-constant request-pending u1)
(define-constant request-approved u2)
(define-constant request-denied u3)
(define-constant request-fulfilled u4)

;; Role constants
(define-constant role-admin u1)
(define-constant role-records-officer u2)
(define-constant role-investigator u3)

;; Data Variables
(define-data-var footage-counter uint u0)
(define-data-var request-counter uint u0)
(define-data-var access-log-counter uint u0)
(define-data-var default-retention-days uint u90)

;; Data Maps
(define-map footage-records
  uint
  {
    bus-id: (string-ascii 50),
    camera-location: (string-ascii 100),
    recorded-at: uint,
    duration-minutes: uint,
    storage-ref: (string-ascii 200),
    retention-expires: uint,
    status: uint,
    registered-by: principal,
    created-at: uint
  }
)

(define-map access-requests
  uint
  {
    requester: principal,
    requester-org: (string-ascii 100),
    purpose: (string-ascii 200),
    legal-basis: (string-ascii 100),
    footage-id: uint,
    status: uint,
    submitted-at: uint,
    processed-at: (optional uint),
    processed-by: (optional principal),
    denial-reason: (optional (string-ascii 200))
  }
)

(define-map access-logs
  uint
  {
    footage-id: uint,
    accessor: principal,
    access-purpose: (string-ascii 200),
    request-id: uint,
    accessed-at: uint,
    authorized-by: principal
  }
)

(define-map user-roles
  principal
  uint
)

(define-map incident-links
  { footage-id: uint, incident-id: uint }
  {
    linked-by: principal,
    linked-at: uint,
    description: (string-ascii 200)
  }
)

(define-map footage-request-count
  uint
  uint
)

(define-map footage-access-count
  uint
  uint
)

;; Private Functions
(define-private (has-role (user principal) (required-role uint))
  (match (map-get? user-roles user)
    role (or (is-eq role required-role) (is-eq role role-admin))
    false
  )
)

(define-private (is-footage-active (footage-id uint))
  (match (map-get? footage-records footage-id)
    footage (and 
      (is-eq (get status footage) status-active)
      (> (get retention-expires footage) block-height)
    )
    false
  )
)

;; Public Functions

;; Set user role (admin only)
(define-public (set-user-role (user principal) (role uint))
  (begin
    (asserts! (or (is-eq tx-sender contract-owner) (has-role tx-sender role-admin)) err-owner-only)
    (map-set user-roles user role)
    (ok true)
  )
)

;; Register new footage
(define-public (register-footage 
  (bus-id (string-ascii 50))
  (camera-location (string-ascii 100))
  (recorded-at uint)
  (duration-minutes uint)
  (storage-ref (string-ascii 200))
)
  (let
    (
      (new-footage-id (+ (var-get footage-counter) u1))
      (retention-period (var-get default-retention-days))
      (expiration-block (+ block-height (* retention-period u144))) ;; ~90 days
    )
    (asserts! (has-role tx-sender role-admin) err-unauthorized)
    (map-set footage-records new-footage-id
      {
        bus-id: bus-id,
        camera-location: camera-location,
        recorded-at: recorded-at,
        duration-minutes: duration-minutes,
        storage-ref: storage-ref,
        retention-expires: expiration-block,
        status: status-active,
        registered-by: tx-sender,
        created-at: block-height
      }
    )
    (var-set footage-counter new-footage-id)
    (ok new-footage-id)
  )
)

;; Submit access request
(define-public (submit-request
  (requester-org (string-ascii 100))
  (purpose (string-ascii 200))
  (legal-basis (string-ascii 100))
  (footage-id uint)
)
  (let
    (
      (new-request-id (+ (var-get request-counter) u1))
      (footage (unwrap! (map-get? footage-records footage-id) err-not-found))
      (current-count (default-to u0 (map-get? footage-request-count footage-id)))
    )
    (asserts! (is-footage-active footage-id) err-footage-expired)
    (map-set access-requests new-request-id
      {
        requester: tx-sender,
        requester-org: requester-org,
        purpose: purpose,
        legal-basis: legal-basis,
        footage-id: footage-id,
        status: request-pending,
        submitted-at: block-height,
        processed-at: none,
        processed-by: none,
        denial-reason: none
      }
    )
    (map-set footage-request-count footage-id (+ current-count u1))
    (var-set request-counter new-request-id)
    (ok new-request-id)
  )
)

;; Approve access request
(define-public (approve-request (request-id uint))
  (let
    (
      (request (unwrap! (map-get? access-requests request-id) err-not-found))
    )
    (asserts! (has-role tx-sender role-records-officer) err-unauthorized)
    (asserts! (is-eq (get status request) request-pending) err-invalid-status)
    (asserts! (is-footage-active (get footage-id request)) err-footage-expired)
    (map-set access-requests request-id
      (merge request {
        status: request-approved,
        processed-at: (some block-height),
        processed-by: (some tx-sender)
      })
    )
    (ok true)
  )
)

;; Deny access request
(define-public (deny-request (request-id uint) (reason (string-ascii 200)))
  (let
    (
      (request (unwrap! (map-get? access-requests request-id) err-not-found))
    )
    (asserts! (has-role tx-sender role-records-officer) err-unauthorized)
    (asserts! (is-eq (get status request) request-pending) err-invalid-status)
    (map-set access-requests request-id
      (merge request {
        status: request-denied,
        processed-at: (some block-height),
        processed-by: (some tx-sender),
        denial-reason: (some reason)
      })
    )
    (ok true)
  )
)

;; Access footage (logs access)
(define-public (access-footage (request-id uint))
  (let
    (
      (request (unwrap! (map-get? access-requests request-id) err-not-found))
      (new-log-id (+ (var-get access-log-counter) u1))
      (footage-id (get footage-id request))
      (current-count (default-to u0 (map-get? footage-access-count footage-id)))
    )
    (asserts! (or 
      (is-eq tx-sender (get requester request))
      (has-role tx-sender role-records-officer)
    ) err-unauthorized)
    (asserts! (is-eq (get status request) request-approved) err-invalid-status)
    (asserts! (is-footage-active footage-id) err-footage-expired)
    
    (map-set access-logs new-log-id
      {
        footage-id: footage-id,
        accessor: tx-sender,
        access-purpose: (get purpose request),
        request-id: request-id,
        accessed-at: block-height,
        authorized-by: (unwrap! (get processed-by request) err-invalid-request)
      }
    )
    (map-set access-requests request-id
      (merge request { status: request-fulfilled })
    )
    (map-set footage-access-count footage-id (+ current-count u1))
    (var-set access-log-counter new-log-id)
    (ok new-log-id)
  )
)

;; Link footage to incident
(define-public (link-to-incident
  (footage-id uint)
  (incident-id uint)
  (description (string-ascii 200))
)
  (let
    (
      (footage (unwrap! (map-get? footage-records footage-id) err-not-found))
    )
    (asserts! (has-role tx-sender role-investigator) err-unauthorized)
    (asserts! (is-footage-active footage-id) err-footage-expired)
    (map-set incident-links
      { footage-id: footage-id, incident-id: incident-id }
      {
        linked-by: tx-sender,
        linked-at: block-height,
        description: description
      }
    )
    (ok true)
  )
)

;; Extend retention period
(define-public (extend-retention (footage-id uint) (additional-days uint))
  (let
    (
      (footage (unwrap! (map-get? footage-records footage-id) err-not-found))
      (new-expiration (+ (get retention-expires footage) (* additional-days u144)))
    )
    (asserts! (has-role tx-sender role-admin) err-unauthorized)
    (asserts! (is-eq (get status footage) status-active) err-invalid-status)
    (map-set footage-records footage-id
      (merge footage { retention-expires: new-expiration })
    )
    (ok true)
  )
)

;; Archive footage
(define-public (archive-footage (footage-id uint))
  (let
    (
      (footage (unwrap! (map-get? footage-records footage-id) err-not-found))
    )
    (asserts! (has-role tx-sender role-admin) err-unauthorized)
    (map-set footage-records footage-id
      (merge footage { status: status-archived })
    )
    (ok true)
  )
)

;; Mark footage as expired
(define-public (mark-expired (footage-id uint))
  (let
    (
      (footage (unwrap! (map-get? footage-records footage-id) err-not-found))
    )
    (asserts! (has-role tx-sender role-admin) err-unauthorized)
    (asserts! (<= (get retention-expires footage) block-height) err-invalid-status)
    (map-set footage-records footage-id
      (merge footage { status: status-expired })
    )
    (ok true)
  )
)

;; Update default retention period
(define-public (set-retention-period (days uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set default-retention-days days)
    (ok true)
  )
)

;; Read-Only Functions

;; Get footage information
(define-read-only (get-footage-info (footage-id uint))
  (ok (map-get? footage-records footage-id))
)

;; Get request status
(define-read-only (get-request-status (request-id uint))
  (ok (map-get? access-requests request-id))
)

;; Get access log entry
(define-read-only (get-access-log (log-id uint))
  (ok (map-get? access-logs log-id))
)

;; Get user role
(define-read-only (get-user-role (user principal))
  (ok (map-get? user-roles user))
)

;; Get incident link
(define-read-only (get-incident-link (footage-id uint) (incident-id uint))
  (ok (map-get? incident-links { footage-id: footage-id, incident-id: incident-id }))
)

;; Get footage request count
(define-read-only (get-footage-request-count (footage-id uint))
  (ok (default-to u0 (map-get? footage-request-count footage-id)))
)

;; Get footage access count
(define-read-only (get-footage-access-count (footage-id uint))
  (ok (default-to u0 (map-get? footage-access-count footage-id)))
)

;; Get system statistics
(define-read-only (get-system-stats)
  (ok {
    total-footage: (var-get footage-counter),
    total-requests: (var-get request-counter),
    total-access-logs: (var-get access-log-counter),
    default-retention-days: (var-get default-retention-days)
  })
)

;; Get counters
(define-read-only (get-footage-counter)
  (ok (var-get footage-counter))
)

(define-read-only (get-request-counter)
  (ok (var-get request-counter))
)

(define-read-only (get-access-log-counter)
  (ok (var-get access-log-counter))
)


;; title: camera-footage-manager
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

