;; title: works-on-my-machine-certification-service
;; version: 1.0.0
;; summary: Issues official certificates when code works locally but fails elsewhere
;; description: A smart contract that manages certifications for the classic "works on my machine"
;;              scenario. Developers can issue certificates, track their history, and verify authenticity.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-params (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-insufficient-balance (err u105))

;; Certificate status constants
(define-constant status-pending u1)
(define-constant status-verified u2)
(define-constant status-rejected u3)
(define-constant status-revoked u4)

;; Environment type constants
(define-constant env-local u1)
(define-constant env-dev u2)
(define-constant env-staging u3)
(define-constant env-production u4)

;; Severity level constants
(define-constant severity-minor u1)
(define-constant severity-moderate u2)
(define-constant severity-critical u3)
(define-constant severity-catastrophic u4)

;; data vars
(define-data-var certificate-counter uint u0)
(define-data-var total-certificates-issued uint u0)
(define-data-var total-verifications uint u0)
(define-data-var contract-paused bool false)
(define-data-var certification-fee uint u1000000) ;; 1 STX in microSTX

;; data maps
(define-map certificates
  { certificate-id: uint }
  {
    issuer: principal,
    project-name: (string-ascii 100),
    local-env: (string-ascii 50),
    failed-env: (string-ascii 50),
    error-description: (string-utf8 500),
    environment-type: uint,
    severity-level: uint,
    status: uint,
    issued-at: uint,
    verified-at: (optional uint),
    verifier: (optional principal)
  }
)

(define-map user-certificate-count
  { user: principal }
  { count: uint }
)

(define-map certificate-votes
  { certificate-id: uint }
  { upvotes: uint, downvotes: uint }
)

(define-map user-votes
  { user: principal, certificate-id: uint }
  { voted: bool, vote-type: bool } ;; true = upvote, false = downvote
)

(define-map environment-stats
  { env-type: uint }
  { failure-count: uint }
)

;; private functions
(define-private (increment-user-count (user principal))
  (let
    (
      (current-count (default-to { count: u0 } (map-get? user-certificate-count { user: user })))
    )
    (map-set user-certificate-count
      { user: user }
      { count: (+ (get count current-count) u1) }
    )
  )
)

(define-private (increment-env-stats (env-type uint))
  (let
    (
      (current-stats (default-to { failure-count: u0 } (map-get? environment-stats { env-type: env-type })))
    )
    (map-set environment-stats
      { env-type: env-type }
      { failure-count: (+ (get failure-count current-stats) u1) }
    )
  )
)

(define-private (is-valid-environment (env-type uint))
  (or
    (is-eq env-type env-local)
    (or
      (is-eq env-type env-dev)
      (or
        (is-eq env-type env-staging)
        (is-eq env-type env-production)
      )
    )
  )
)

(define-private (is-valid-severity (severity uint))
  (or
    (is-eq severity severity-minor)
    (or
      (is-eq severity severity-moderate)
      (or
        (is-eq severity severity-critical)
        (is-eq severity severity-catastrophic)
      )
    )
  )
)

;; public functions
(define-public (issue-certificate
  (project-name (string-ascii 100))
  (local-env (string-ascii 50))
  (failed-env (string-ascii 50))
  (error-description (string-utf8 500))
  (environment-type uint)
  (severity-level uint)
)
  (let
    (
      (certificate-id (+ (var-get certificate-counter) u1))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (is-valid-environment environment-type) err-invalid-params)
    (asserts! (is-valid-severity severity-level) err-invalid-params)
    (asserts! (> (len project-name) u0) err-invalid-params)
    (asserts! (> (len error-description) u0) err-invalid-params)

    (map-set certificates
      { certificate-id: certificate-id }
      {
        issuer: tx-sender,
        project-name: project-name,
        local-env: local-env,
        failed-env: failed-env,
        error-description: error-description,
        environment-type: environment-type,
        severity-level: severity-level,
        status: status-pending,
        issued-at: stacks-block-height,
        verified-at: none,
        verifier: none
      }
    )

    (var-set certificate-counter certificate-id)
    (var-set total-certificates-issued (+ (var-get total-certificates-issued) u1))
    (increment-user-count tx-sender)
    (increment-env-stats environment-type)

    (ok certificate-id)
  )
)

(define-public (verify-certificate (certificate-id uint) (approved bool))
  (let
    (
      (certificate (unwrap! (map-get? certificates { certificate-id: certificate-id }) err-not-found))
      (new-status (if approved status-verified status-rejected))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (not (is-eq (get issuer certificate) tx-sender)) err-unauthorized)
    (asserts! (is-eq (get status certificate) status-pending) err-invalid-params)

    (map-set certificates
      { certificate-id: certificate-id }
      (merge certificate {
        status: new-status,
        verified-at: (some stacks-block-height),
        verifier: (some tx-sender)
      })
    )

    (var-set total-verifications (+ (var-get total-verifications) u1))
    (ok true)
  )
)

(define-public (revoke-certificate (certificate-id uint))
  (let
    (
      (certificate (unwrap! (map-get? certificates { certificate-id: certificate-id }) err-not-found))
    )
    (asserts! (is-eq (get issuer certificate) tx-sender) err-unauthorized)
    (asserts! (not (is-eq (get status certificate) status-revoked)) err-invalid-params)

    (map-set certificates
      { certificate-id: certificate-id }
      (merge certificate { status: status-revoked })
    )

    (ok true)
  )
)

(define-public (vote-on-certificate (certificate-id uint) (upvote bool))
  (let
    (
      (certificate (unwrap! (map-get? certificates { certificate-id: certificate-id }) err-not-found))
      (existing-vote (map-get? user-votes { user: tx-sender, certificate-id: certificate-id }))
      (current-votes (default-to { upvotes: u0, downvotes: u0 } (map-get? certificate-votes { certificate-id: certificate-id })))
    )
    (asserts! (is-none existing-vote) err-already-exists)
    (asserts! (is-eq (get status certificate) status-verified) err-invalid-params)

    (map-set user-votes
      { user: tx-sender, certificate-id: certificate-id }
      { voted: true, vote-type: upvote }
    )

    (map-set certificate-votes
      { certificate-id: certificate-id }
      (if upvote
        { upvotes: (+ (get upvotes current-votes) u1), downvotes: (get downvotes current-votes) }
        { upvotes: (get upvotes current-votes), downvotes: (+ (get downvotes current-votes) u1) }
      )
    )

    (ok true)
  )
)

(define-public (update-certification-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set certification-fee new-fee)
    (ok true)
  )
)

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

;; read only functions
(define-read-only (get-certificate (certificate-id uint))
  (ok (map-get? certificates { certificate-id: certificate-id }))
)

(define-read-only (get-user-certificate-count (user principal))
  (ok (default-to { count: u0 } (map-get? user-certificate-count { user: user })))
)

(define-read-only (get-certificate-votes (certificate-id uint))
  (ok (default-to { upvotes: u0, downvotes: u0 } (map-get? certificate-votes { certificate-id: certificate-id })))
)

(define-read-only (get-environment-stats (env-type uint))
  (ok (default-to { failure-count: u0 } (map-get? environment-stats { env-type: env-type })))
)

(define-read-only (get-total-certificates)
  (ok (var-get total-certificates-issued))
)

(define-read-only (get-total-verifications)
  (ok (var-get total-verifications))
)

(define-read-only (get-certification-fee)
  (ok (var-get certification-fee))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

(define-read-only (has-user-voted (user principal) (certificate-id uint))
  (ok (map-get? user-votes { user: user, certificate-id: certificate-id }))
)
