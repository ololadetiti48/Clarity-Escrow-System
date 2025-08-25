;; Document Verification Contract
;; Handles legal document verification and compliance checking for escrow transactions

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-DOCUMENT-NOT-FOUND (err u401))
(define-constant ERR-DOCUMENT-ALREADY-EXISTS (err u402))
(define-constant ERR-INVALID-DOCUMENT-TYPE (err u403))
(define-constant ERR-DOCUMENT-EXPIRED (err u404))
(define-constant ERR-VERIFICATION-FAILED (err u405))
(define-constant ERR-INSUFFICIENT-VERIFICATIONS (err u406))
(define-constant ERR-ALREADY-VERIFIED (err u407))
(define-constant ERR-INVALID-HASH (err u408))
(define-constant ERR-COMPLIANCE-CHECK-FAILED (err u409))
(define-constant ERR-VERIFIER-NOT-AUTHORIZED (err u410))

;; Data Variables
(define-data-var document-counter uint u0)
(define-data-var verifier-counter uint u0)
(define-data-var min-verifications-required uint u2)
(define-data-var document-validity-period uint u52560) ;; ~1 year in blocks

;; Data Maps
(define-map documents
  { document-id: uint }
  {
    hash: (buff 32),
    document-type: (string-ascii 50),
    title: (string-ascii 200),
    description: (string-ascii 1000),
    owner: principal,
    escrow-id: (optional uint),
    created-at: uint,
    expires-at: (optional uint),
    verification-count: uint,
    compliance-status: (string-ascii 20),
    status: (string-ascii 20)
  }
)

(define-map authorized-verifiers
  { verifier-id: uint }
  {
    address: principal,
    name: (string-ascii 100),
    specialization: (string-ascii 100),
    verification-count: uint,
    reputation-score: uint,
    active: bool,
    registered-at: uint
  }
)

(define-map document-verifications
  { document-id: uint, verifier: principal }
  {
    verified: bool,
    verification-date: uint,
    notes: (string-ascii 500),
    compliance-score: uint
  }
)

(define-map document-versions
  { document-id: uint, version: uint }
  {
    hash: (buff 32),
    updated-by: principal,
    updated-at: uint,
    change-notes: (string-ascii 500)
  }
)

(define-map compliance-requirements
  { document-type: (string-ascii 50) }
  {
    required-fields: (list 10 (string-ascii 50)),
    min-verifications: uint,
    validity-period: uint,
    regulatory-standard: (string-ascii 100)
  }
)

;; Read-only functions
(define-read-only (get-document (document-id uint))
  (map-get? documents { document-id: document-id })
)

(define-read-only (get-authorized-verifier (verifier-id uint))
  (map-get? authorized-verifiers { verifier-id: verifier-id })
)

(define-read-only (get-document-verification (document-id uint) (verifier principal))
  (map-get? document-verifications { document-id: document-id, verifier: verifier })
)

(define-read-only (get-document-version (document-id uint) (version uint))
  (map-get? document-versions { document-id: document-id, version: version })
)

(define-read-only (get-compliance-requirements (document-type (string-ascii 50)))
  (map-get? compliance-requirements { document-type: document-type })
)

(define-read-only (get-document-counter)
  (var-get document-counter)
)

(define-read-only (get-verifier-counter)
  (var-get verifier-counter)
)

(define-read-only (is-document-valid (document-id uint))
  (match (get-document document-id)
    document-data
    (and
      (is-eq (get status document-data) "verified")
      (match (get expires-at document-data)
        expiry (< block-height expiry)
        true
      )
      (>= (get verification-count document-data) (var-get min-verifications-required))
    )
    false
  )
)

(define-read-only (is-verifier-authorized (verifier-address principal))
  (let ((verifier-id u1)) ;; Simplified - would need proper lookup
    (match (get-authorized-verifier verifier-id)
      verifier-data
      (and
        (is-eq (get address verifier-data) verifier-address)
        (get active verifier-data)
      )
      false
    )
  )
)

(define-read-only (calculate-compliance-score (document-id uint))
  (match (get-document document-id)
    document-data
    (let ((verification-count (get verification-count document-data))
          (required-verifications (var-get min-verifications-required)))
      (if (>= verification-count required-verifications)
        u100 ;; Full compliance
        (/ (* verification-count u100) required-verifications)
      )
    )
    u0
  )
)

;; Private functions
(define-private (increment-document-counter)
  (let ((current-counter (var-get document-counter)))
    (var-set document-counter (+ current-counter u1))
    (+ current-counter u1)
  )
)

(define-private (increment-verifier-counter)
  (let ((current-counter (var-get verifier-counter)))
    (var-set verifier-counter (+ current-counter u1))
    (+ current-counter u1)
  )
)

(define-private (validate-document-hash (hash (buff 32)))
  (> (len hash) u0)
)

(define-private (check-document-compliance (document-type (string-ascii 50)) (verification-count uint))
  (match (get-compliance-requirements document-type)
    requirements
    (>= verification-count (get min-verifications requirements))
    true ;; No specific requirements, default to general rules
  )
)

;; Public functions
(define-public (register-verifier
  (name (string-ascii 100))
  (specialization (string-ascii 100))
)
  (let ((verifier-id (increment-verifier-counter)))
    (map-set authorized-verifiers
      { verifier-id: verifier-id }
      {
        address: tx-sender,
        name: name,
        specialization: specialization,
        verification-count: u0,
        reputation-score: u1000, ;; Starting reputation
        active: true,
        registered-at: block-height
      }
    )

    (print {
      event: "verifier-registered",
      verifier-id: verifier-id,
      address: tx-sender,
      name: name,
      specialization: specialization
    })

    (ok verifier-id)
  )
)

(define-public (submit-document
  (hash (buff 32))
  (document-type (string-ascii 50))
  (title (string-ascii 200))
  (description (string-ascii 1000))
  (escrow-id (optional uint))
  (validity-period (optional uint))
)
  (let (
    (document-id (increment-document-counter))
    (expires-at (match validity-period
                  period (some (+ block-height period))
                  (some (+ block-height (var-get document-validity-period)))))
  )
    (asserts! (validate-document-hash hash) ERR-INVALID-HASH)

    (map-set documents
      { document-id: document-id }
      {
        hash: hash,
        document-type: document-type,
        title: title,
        description: description,
        owner: tx-sender,
        escrow-id: escrow-id,
        created-at: block-height,
        expires-at: expires-at,
        verification-count: u0,
        compliance-status: "pending",
        status: "submitted"
      }
    )

    ;; Store initial version
    (map-set document-versions
      { document-id: document-id, version: u1 }
      {
        hash: hash,
        updated-by: tx-sender,
        updated-at: block-height,
        change-notes: "Initial submission"
      }
    )

    (print {
      event: "document-submitted",
      document-id: document-id,
      hash: hash,
      document-type: document-type,
      owner: tx-sender
    })

    (ok document-id)
  )
)

(define-public (verify-document
  (document-id uint)
  (verification-notes (string-ascii 500))
  (compliance-score uint)
)
  (let (
    (document-data (unwrap! (get-document document-id) ERR-DOCUMENT-NOT-FOUND))
  )
    (asserts! (is-verifier-authorized tx-sender) ERR-VERIFIER-NOT-AUTHORIZED)
    (asserts! (is-none (get-document-verification document-id tx-sender)) ERR-ALREADY-VERIFIED)
    (asserts! (not (is-eq (get status document-data) "expired")) ERR-DOCUMENT-EXPIRED)
    (asserts! (<= compliance-score u100) ERR-COMPLIANCE-CHECK-FAILED)

    ;; Record verification
    (map-set document-verifications
      { document-id: document-id, verifier: tx-sender }
      {
        verified: true,
        verification-date: block-height,
        notes: verification-notes,
        compliance-score: compliance-score
      }
    )

    ;; Update document verification count
    (let ((new-verification-count (+ (get verification-count document-data) u1)))
      (map-set documents
        { document-id: document-id }
        (merge document-data {
          verification-count: new-verification-count,
          status: (if (>= new-verification-count (var-get min-verifications-required))
                     "verified"
                     "pending"),
          compliance-status: (if (check-document-compliance (get document-type document-data) new-verification-count)
                               "compliant"
                               "pending")
        })
      )
    )

    ;; Update verifier stats
    (update-verifier-stats tx-sender)

    (print {
      event: "document-verified",
      document-id: document-id,
      verifier: tx-sender,
      compliance-score: compliance-score
    })

    (ok true)
  )
)

(define-public (update-document
  (document-id uint)
  (new-hash (buff 32))
  (version uint)
  (change-notes (string-ascii 500))
)
  (let (
    (document-data (unwrap! (get-document document-id) ERR-DOCUMENT-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get owner document-data)) ERR-NOT-AUTHORIZED)
    (asserts! (validate-document-hash new-hash) ERR-INVALID-HASH)

    ;; Update document hash and reset verification status
    (map-set documents
      { document-id: document-id }
      (merge document-data {
        hash: new-hash,
        verification-count: u0,
        status: "submitted",
        compliance-status: "pending"
      })
    )

    ;; Store new version
    (map-set document-versions
      { document-id: document-id, version: version }
      {
        hash: new-hash,
        updated-by: tx-sender,
        updated-at: block-height,
        change-notes: change-notes
      }
    )

    (print {
      event: "document-updated",
      document-id: document-id,
      version: version,
      updated-by: tx-sender
    })

    (ok true)
  )
)

(define-public (revoke-verification (document-id uint) (reason (string-ascii 500)))
  (let (
    (document-data (unwrap! (get-document document-id) ERR-DOCUMENT-NOT-FOUND))
    (verification-data (unwrap! (get-document-verification document-id tx-sender) ERR-VERIFICATION-FAILED))
  )
    (asserts! (is-verifier-authorized tx-sender) ERR-VERIFIER-NOT-AUTHORIZED)
    (asserts! (get verified verification-data) ERR-VERIFICATION-FAILED)

    ;; Remove verification
    (map-delete document-verifications { document-id: document-id, verifier: tx-sender })

    ;; Update document verification count
    (let ((new-verification-count (- (get verification-count document-data) u1)))
      (map-set documents
        { document-id: document-id }
        (merge document-data {
          verification-count: new-verification-count,
          status: (if (< new-verification-count (var-get min-verifications-required))
                     "pending"
                     "verified"),
          compliance-status: (if (check-document-compliance (get document-type document-data) new-verification-count)
                               "compliant"
                               "non-compliant")
        })
      )
    )

    (print {
      event: "verification-revoked",
      document-id: document-id,
      verifier: tx-sender,
      reason: reason
    })

    (ok true)
  )
)

(define-private (update-verifier-stats (verifier-address principal))
  (let ((verifier-id u1)) ;; Simplified lookup
    (match (get-authorized-verifier verifier-id)
      verifier-data
      (if (is-eq (get address verifier-data) verifier-address)
        (map-set authorized-verifiers
          { verifier-id: verifier-id }
          (merge verifier-data {
            verification-count: (+ (get verification-count verifier-data) u1),
            reputation-score: (+ (get reputation-score verifier-data) u5)
          })
        )
        false
      )
      false
    )
  )
)

;; Admin functions
(define-public (set-compliance-requirements
  (document-type (string-ascii 50))
  (required-fields (list 10 (string-ascii 50)))
  (min-verifications uint)
  (validity-period uint)
  (regulatory-standard (string-ascii 100))
)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set compliance-requirements
      { document-type: document-type }
      {
        required-fields: required-fields,
        min-verifications: min-verifications,
        validity-period: validity-period,
        regulatory-standard: regulatory-standard
      }
    )

    (ok true)
  )
)

(define-public (set-min-verifications (new-min uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (and (> new-min u0) (<= new-min u10)) ERR-INSUFFICIENT-VERIFICATIONS)
    (var-set min-verifications-required new-min)
    (ok true)
  )
)

(define-public (deactivate-verifier (verifier-address principal))
  (let ((verifier-id u1)) ;; Simplified lookup
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (match (get-authorized-verifier verifier-id)
      verifier-data
      (if (is-eq (get address verifier-data) verifier-address)
        (map-set authorized-verifiers
          { verifier-id: verifier-id }
          (merge verifier-data { active: false })
        )
        false
      )
      false
    )

    (ok true)
  )
)

(define-public (expire-document (document-id uint))
  (let (
    (document-data (unwrap! (get-document document-id) ERR-DOCUMENT-NOT-FOUND))
  )
    (asserts!
      (or
        (is-eq tx-sender CONTRACT-OWNER)
        (is-eq tx-sender (get owner document-data))
      )
      ERR-NOT-AUTHORIZED
    )

    (map-set documents
      { document-id: document-id }
      (merge document-data { status: "expired" })
    )

    (print {
      event: "document-expired",
      document-id: document-id,
      expired-by: tx-sender
    })

    (ok true)
  )
)
