;; RightsNet - Blockchain Human Rights Registry
;; A decentralized system for recording and tracking verified human rights violations

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-INVALID-PARAMS (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-STATUS (err u104))
(define-constant ERR-INVALID-CATEGORY (err u105))
(define-constant ERR-INVALID-SEVERITY (err u106))

;; Violation Categories
(define-constant CATEGORY-TORTURE u1)
(define-constant CATEGORY-UNLAWFUL-DETENTION u2)
(define-constant CATEGORY-FORCED-DISAPPEARANCE u3)
(define-constant CATEGORY-EXTRAJUDICIAL-KILLING u4)
(define-constant CATEGORY-RESTRICTED-MOVEMENT u5)
(define-constant CATEGORY-DENIAL-FAIR-TRIAL u6)
(define-constant CATEGORY-EXPRESSION-VIOLATION u7)
(define-constant CATEGORY-OTHER u8)

;; Status Types
(define-constant STATUS-REPORTED u1)
(define-constant STATUS-UNDER-INVESTIGATION u2)
(define-constant STATUS-VERIFIED u3)
(define-constant STATUS-RESOLVED u4)
(define-constant STATUS-DISMISSED u5)

;; Severity Levels
(define-constant SEVERITY-LOW u1)
(define-constant SEVERITY-MEDIUM u2)
(define-constant SEVERITY-HIGH u3)
(define-constant SEVERITY-CRITICAL u4)

;; Data Variables
(define-data-var violation-id-nonce uint u0)
(define-data-var total-violations uint u0)
(define-data-var total-victims uint u0)

;; Data Maps

;; Main violation records
(define-map violations
  uint
  {
    submitter: principal,
    victim-count: uint,
    category: uint,
    description: (string-ascii 500),
    country: (string-ascii 100),
    region: (string-ascii 100),
    institution: (string-ascii 200),
    evidence-hash: (buff 32),
    status: uint,
    severity: uint,
    block-height: uint,
    last-updated: uint
  }
)

;; Authorized organizations
(define-map authorized-organizations principal bool)

;; Verified reporters
(define-map verified-reporters principal bool)

;; Country statistics
(define-map country-violation-count (string-ascii 100) uint)

;; Category statistics
(define-map category-count uint uint)

;; Severity statistics
(define-map severity-count uint uint)

;; Status statistics
(define-map status-count uint uint)

;; Violation status history for audit trail
(define-map violation-status-history
  { violation-id: uint, update-index: uint }
  {
    previous-status: uint,
    new-status: uint,
    updated-by: principal,
    block-height: uint
  }
)

;; Track number of status updates per violation
(define-map violation-update-count uint uint)

;; Private Helper Functions

(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-authorized-organization (caller principal))
  (default-to false (map-get? authorized-organizations caller))
)

(define-private (is-verified-reporter (caller principal))
  (default-to false (map-get? verified-reporters caller))
)

(define-private (is-authorized-submitter (caller principal))
  (or (is-contract-owner) 
      (is-authorized-organization caller)
      (is-verified-reporter caller))
)

(define-private (is-valid-category (category uint))
  (and (>= category u1) (<= category u8))
)

(define-private (is-valid-status (status uint))
  (and (>= status u1) (<= status u5))
)

(define-private (is-valid-severity (severity uint))
  (and (>= severity u1) (<= severity u4))
)

(define-private (increment-category-count (category uint))
  (let ((current-count (default-to u0 (map-get? category-count category))))
    (map-set category-count category (+ current-count u1))
  )
)

(define-private (increment-severity-count (severity uint))
  (let ((current-count (default-to u0 (map-get? severity-count severity))))
    (map-set severity-count severity (+ current-count u1))
  )
)

(define-private (increment-status-count (status uint))
  (let ((current-count (default-to u0 (map-get? status-count status))))
    (map-set status-count status (+ current-count u1))
  )
)

(define-private (decrement-status-count (status uint))
  (let ((current-count (default-to u0 (map-get? status-count status))))
    (if (> current-count u0)
      (map-set status-count status (- current-count u1))
      true
    )
  )
)

(define-private (increment-country-count (country (string-ascii 100)))
  (let ((current-count (default-to u0 (map-get? country-violation-count country))))
    (map-set country-violation-count country (+ current-count u1))
  )
)

;; Public Functions

;; Authorization Management

(define-public (authorize-organization (organization principal))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (asserts! (not (is-authorized-organization organization)) ERR-ALREADY-EXISTS)
    (ok (map-set authorized-organizations organization true))
  )
)

(define-public (revoke-organization (organization principal))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (asserts! (is-authorized-organization organization) ERR-NOT-FOUND)
    (ok (map-delete authorized-organizations organization))
  )
)

(define-public (add-verified-reporter (reporter principal))
  (begin
    (asserts! (or (is-contract-owner) (is-authorized-organization tx-sender)) ERR-UNAUTHORIZED)
    (asserts! (not (is-verified-reporter reporter)) ERR-ALREADY-EXISTS)
    (ok (map-set verified-reporters reporter true))
  )
)

(define-public (remove-verified-reporter (reporter principal))
  (begin
    (asserts! (or (is-contract-owner) (is-authorized-organization tx-sender)) ERR-UNAUTHORIZED)
    (asserts! (is-verified-reporter reporter) ERR-NOT-FOUND)
    (ok (map-delete verified-reporters reporter))
  )
)

;; Core Violation Recording

(define-public (record-violation
    (victim-count uint)
    (category uint)
    (description (string-ascii 500))
    (country (string-ascii 100))
    (region (string-ascii 100))
    (institution (string-ascii 200))
    (evidence-hash (buff 32))
    (severity uint)
  )
  (let
    (
      (new-id (+ (var-get violation-id-nonce) u1))
      (current-block stacks-block-height)
    )
    (asserts! (is-authorized-submitter tx-sender) ERR-UNAUTHORIZED)
    (asserts! (> victim-count u0) ERR-INVALID-PARAMS)
    (asserts! (is-valid-category category) ERR-INVALID-CATEGORY)
    (asserts! (is-valid-severity severity) ERR-INVALID-SEVERITY)
    (asserts! (> (len description) u0) ERR-INVALID-PARAMS)
    (asserts! (> (len country) u0) ERR-INVALID-PARAMS)
    
    (map-set violations new-id
      {
        submitter: tx-sender,
        victim-count: victim-count,
        category: category,
        description: description,
        country: country,
        region: region,
        institution: institution,
        evidence-hash: evidence-hash,
        status: STATUS-REPORTED,
        severity: severity,
        block-height: current-block,
        last-updated: current-block
      }
    )
    
    (var-set violation-id-nonce new-id)
    (var-set total-violations (+ (var-get total-violations) u1))
    (var-set total-victims (+ (var-get total-victims) victim-count))
    
    (increment-category-count category)
    (increment-severity-count severity)
    (increment-status-count STATUS-REPORTED)
    (increment-country-count country)
    
    (map-set violation-update-count new-id u0)
    
    (ok new-id)
  )
)

;; Status Management

(define-public (update-violation-status (violation-id uint) (new-status uint))
  (let
    (
      (violation (unwrap! (map-get? violations violation-id) ERR-NOT-FOUND))
      (old-status (get status violation))
      (update-count (default-to u0 (map-get? violation-update-count violation-id)))
    )
    (asserts! (or (is-contract-owner) (is-authorized-organization tx-sender)) ERR-UNAUTHORIZED)
    (asserts! (is-valid-status new-status) ERR-INVALID-STATUS)
    (asserts! (not (is-eq old-status new-status)) ERR-INVALID-PARAMS)
    
    (map-set violations violation-id
      (merge violation { 
        status: new-status,
        last-updated: stacks-block-height
      })
    )
    
    (decrement-status-count old-status)
    (increment-status-count new-status)
    
    (map-set violation-status-history
      { violation-id: violation-id, update-index: update-count }
      {
        previous-status: old-status,
        new-status: new-status,
        updated-by: tx-sender,
        block-height: stacks-block-height
      }
    )
    
    (map-set violation-update-count violation-id (+ update-count u1))
    
    (ok true)
  )
)

(define-public (verify-violation (violation-id uint))
  (update-violation-status violation-id STATUS-VERIFIED)
)

(define-public (mark-under-investigation (violation-id uint))
  (update-violation-status violation-id STATUS-UNDER-INVESTIGATION)
)

(define-public (resolve-violation (violation-id uint))
  (update-violation-status violation-id STATUS-RESOLVED)
)

(define-public (dismiss-violation (violation-id uint))
  (update-violation-status violation-id STATUS-DISMISSED)
)

;; Read-Only Functions

(define-read-only (get-violation (violation-id uint))
  (ok (map-get? violations violation-id))
)

(define-read-only (get-total-violations)
  (ok (var-get total-violations))
)

(define-read-only (get-total-victims)
  (ok (var-get total-victims))
)

(define-read-only (check-organization-authorized (organization principal))
  (ok (is-authorized-organization organization))
)

(define-read-only (check-reporter-verified (reporter principal))
  (ok (is-verified-reporter reporter))
)

(define-read-only (get-violations-by-country (country (string-ascii 100)))
  (ok (default-to u0 (map-get? country-violation-count country)))
)

(define-read-only (get-violations-by-category (category uint))
  (ok (default-to u0 (map-get? category-count category)))
)

(define-read-only (get-violations-by-severity (severity uint))
  (ok (default-to u0 (map-get? severity-count severity)))
)

(define-read-only (get-violations-by-status (status uint))
  (ok (default-to u0 (map-get? status-count status)))
)

(define-read-only (get-violation-status-history (violation-id uint) (update-index uint))
  (ok (map-get? violation-status-history { violation-id: violation-id, update-index: update-index }))
)

(define-read-only (get-violation-update-count (violation-id uint))
  (ok (default-to u0 (map-get? violation-update-count violation-id)))
)

(define-read-only (get-contract-owner)
  (ok CONTRACT-OWNER)
)

;; Statistical Aggregation Functions

(define-read-only (get-all-category-statistics)
  (ok {
    torture: (default-to u0 (map-get? category-count CATEGORY-TORTURE)),
    unlawful-detention: (default-to u0 (map-get? category-count CATEGORY-UNLAWFUL-DETENTION)),
    forced-disappearance: (default-to u0 (map-get? category-count CATEGORY-FORCED-DISAPPEARANCE)),
    extrajudicial-killing: (default-to u0 (map-get? category-count CATEGORY-EXTRAJUDICIAL-KILLING)),
    restricted-movement: (default-to u0 (map-get? category-count CATEGORY-RESTRICTED-MOVEMENT)),
    denial-fair-trial: (default-to u0 (map-get? category-count CATEGORY-DENIAL-FAIR-TRIAL)),
    expression-violation: (default-to u0 (map-get? category-count CATEGORY-EXPRESSION-VIOLATION)),
    other: (default-to u0 (map-get? category-count CATEGORY-OTHER))
  })
)

(define-read-only (get-all-severity-statistics)
  (ok {
    low: (default-to u0 (map-get? severity-count SEVERITY-LOW)),
    medium: (default-to u0 (map-get? severity-count SEVERITY-MEDIUM)),
    high: (default-to u0 (map-get? severity-count SEVERITY-HIGH)),
    critical: (default-to u0 (map-get? severity-count SEVERITY-CRITICAL))
  })
)

(define-read-only (get-all-status-statistics)
  (ok {
    reported: (default-to u0 (map-get? status-count STATUS-REPORTED)),
    under-investigation: (default-to u0 (map-get? status-count STATUS-UNDER-INVESTIGATION)),
    verified: (default-to u0 (map-get? status-count STATUS-VERIFIED)),
    resolved: (default-to u0 (map-get? status-count STATUS-RESOLVED)),
    dismissed: (default-to u0 (map-get? status-count STATUS-DISMISSED))
  })
)

(define-read-only (get-system-overview)
  (ok {
    total-violations: (var-get total-violations),
    total-victims: (var-get total-victims),
    latest-id: (var-get violation-id-nonce)
  })
)

;; title: rights-registry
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

