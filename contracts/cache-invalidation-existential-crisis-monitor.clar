;; title: cache-invalidation-existential-crisis-monitor
;; version: 1.0.0
;; summary: Detects debugging sessions before cache clearing attempts
;; description: A smart contract that monitors and logs debugging sessions, tracking the time
;;              developers spend on bugs before attempting cache invalidation solutions.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-params (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-session-not-active (err u205))
(define-constant err-session-already-ended (err u206))

;; Crisis severity levels
(define-constant crisis-mild u1)
(define-constant crisis-moderate u2)
(define-constant crisis-severe u3)
(define-constant crisis-existential u4)

;; Session status constants
(define-constant status-active u1)
(define-constant status-resolved u2)
(define-constant status-abandoned u3)

;; Bug category constants
(define-constant bug-frontend u1)
(define-constant bug-backend u2)
(define-constant bug-database u3)
(define-constant bug-cache u4)
(define-constant bug-network u5)
(define-constant bug-configuration u6)

;; Solution type constants
(define-constant solution-cache-clear u1)
(define-constant solution-restart u2)
(define-constant solution-reinstall u3)
(define-constant solution-rebuild u4)
(define-constant solution-other u5)

;; data vars
(define-data-var session-counter uint u0)
(define-data-var total-sessions uint u0)
(define-data-var total-cache-clears uint u0)
(define-data-var total-debugging-time uint u0)
(define-data-var contract-active bool true)
(define-data-var crisis-threshold-hours uint u4) ;; Default 4 hours

;; data maps
(define-map debugging-sessions
  { session-id: uint }
  {
    developer: principal,
    bug-description: (string-utf8 500),
    bug-category: uint,
    started-at: uint,
    ended-at: (optional uint),
    duration-blocks: uint,
    crisis-level: uint,
    status: uint,
    attempted-solutions: (list 10 uint),
    cache-cleared: bool,
    resolution-notes: (optional (string-utf8 300))
  }
)

(define-map user-session-stats
  { developer: principal }
  {
    total-sessions: uint,
    total-time-debugging: uint,
    cache-clears: uint,
    average-crisis-level: uint
  }
)

(define-map active-sessions
  { developer: principal }
  { session-id: uint, is-active: bool }
)

(define-map crisis-reports
  { session-id: uint }
  {
    caffeine-level: uint,
    frustration-score: uint,
    stack-overflow-visits: uint,
    rubber-duck-talks: uint
  }
)

(define-map bug-category-stats
  { category: uint }
  { occurrence-count: uint, total-duration: uint }
)

(define-map solution-effectiveness
  { solution-type: uint }
  { success-count: uint, attempt-count: uint }
)

;; private functions
(define-private (calculate-crisis-level (duration-blocks uint))
  (let
    (
      (threshold (var-get crisis-threshold-hours))
      (estimated-hours (/ duration-blocks u144)) ;; Approximately 144 blocks per day / 24
    )
    (if (< estimated-hours u2)
      crisis-mild
      (if (< estimated-hours u4)
        crisis-moderate
        (if (< estimated-hours u8)
          crisis-severe
          crisis-existential
        )
      )
    )
  )
)

(define-private (update-user-stats (developer principal) (duration uint) (crisis-level uint) (cache-cleared bool))
  (let
    (
      (current-stats (default-to 
        { total-sessions: u0, total-time-debugging: u0, cache-clears: u0, average-crisis-level: u0 }
        (map-get? user-session-stats { developer: developer })
      ))
      (new-total-sessions (+ (get total-sessions current-stats) u1))
      (new-cache-clears (if cache-cleared (+ (get cache-clears current-stats) u1) (get cache-clears current-stats)))
    )
    (map-set user-session-stats
      { developer: developer }
      {
        total-sessions: new-total-sessions,
        total-time-debugging: (+ (get total-time-debugging current-stats) duration),
        cache-clears: new-cache-clears,
        average-crisis-level: (/ (+ (* (get average-crisis-level current-stats) (get total-sessions current-stats)) crisis-level) new-total-sessions)
      }
    )
  )
)

(define-private (increment-bug-category-stats (category uint) (duration uint))
  (let
    (
      (current-stats (default-to { occurrence-count: u0, total-duration: u0 } (map-get? bug-category-stats { category: category })))
    )
    (map-set bug-category-stats
      { category: category }
      {
        occurrence-count: (+ (get occurrence-count current-stats) u1),
        total-duration: (+ (get total-duration current-stats) duration)
      }
    )
  )
)

(define-private (is-valid-bug-category (category uint))
  (or
    (is-eq category bug-frontend)
    (or
      (is-eq category bug-backend)
      (or
        (is-eq category bug-database)
        (or
          (is-eq category bug-cache)
          (or
            (is-eq category bug-network)
            (is-eq category bug-configuration)
          )
        )
      )
    )
  )
)

;; public functions
(define-public (start-debugging-session
  (bug-description (string-utf8 500))
  (bug-category uint)
)
  (let
    (
      (session-id (+ (var-get session-counter) u1))
      (existing-active (map-get? active-sessions { developer: tx-sender }))
    )
    (asserts! (var-get contract-active) err-unauthorized)
    (asserts! (is-valid-bug-category bug-category) err-invalid-params)
    (asserts! (> (len bug-description) u0) err-invalid-params)
    (asserts! (or (is-none existing-active) (not (get is-active (unwrap-panic existing-active)))) err-already-exists)

    (map-set debugging-sessions
      { session-id: session-id }
      {
        developer: tx-sender,
        bug-description: bug-description,
        bug-category: bug-category,
        started-at: stacks-block-height,
        ended-at: none,
        duration-blocks: u0,
        crisis-level: crisis-mild,
        status: status-active,
        attempted-solutions: (list),
        cache-cleared: false,
        resolution-notes: none
      }
    )

    (map-set active-sessions
      { developer: tx-sender }
      { session-id: session-id, is-active: true }
    )

    (var-set session-counter session-id)
    (var-set total-sessions (+ (var-get total-sessions) u1))

    (ok session-id)
  )
)

(define-public (end-debugging-session
  (session-id uint)
  (final-status uint)
  (cache-cleared bool)
  (resolution-notes (optional (string-utf8 300)))
)
  (let
    (
      (session (unwrap! (map-get? debugging-sessions { session-id: session-id }) err-not-found))
      (duration (- stacks-block-height (get started-at session)))
      (crisis-level (calculate-crisis-level duration))
    )
    (asserts! (is-eq (get developer session) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status session) status-active) err-session-already-ended)
    (asserts! (or (is-eq final-status status-resolved) (is-eq final-status status-abandoned)) err-invalid-params)

    (map-set debugging-sessions
      { session-id: session-id }
      (merge session {
        ended-at: (some stacks-block-height),
        duration-blocks: duration,
        crisis-level: crisis-level,
        status: final-status,
        cache-cleared: cache-cleared,
        resolution-notes: resolution-notes
      })
    )

    (map-set active-sessions
      { developer: tx-sender }
      { session-id: session-id, is-active: false }
    )

    (var-set total-debugging-time (+ (var-get total-debugging-time) duration))
    (if cache-cleared
      (var-set total-cache-clears (+ (var-get total-cache-clears) u1))
      true
    )

    (update-user-stats tx-sender duration crisis-level cache-cleared)
    (increment-bug-category-stats (get bug-category session) duration)

    (ok { duration: duration, crisis-level: crisis-level })
  )
)

(define-public (record-crisis-report
  (session-id uint)
  (caffeine-level uint)
  (frustration-score uint)
  (stack-overflow-visits uint)
  (rubber-duck-talks uint)
)
  (let
    (
      (session (unwrap! (map-get? debugging-sessions { session-id: session-id }) err-not-found))
    )
    (asserts! (is-eq (get developer session) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status session) status-active) err-session-not-active)

    (map-set crisis-reports
      { session-id: session-id }
      {
        caffeine-level: caffeine-level,
        frustration-score: frustration-score,
        stack-overflow-visits: stack-overflow-visits,
        rubber-duck-talks: rubber-duck-talks
      }
    )

    (ok true)
  )
)

(define-public (add-attempted-solution (session-id uint) (solution-type uint))
  (let
    (
      (session (unwrap! (map-get? debugging-sessions { session-id: session-id }) err-not-found))
      (current-solutions (get attempted-solutions session))
    )
    (asserts! (is-eq (get developer session) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status session) status-active) err-session-not-active)
    (asserts! (< (len current-solutions) u10) err-invalid-params)

    (map-set debugging-sessions
      { session-id: session-id }
      (merge session {
        attempted-solutions: (unwrap-panic (as-max-len? (append current-solutions solution-type) u10))
      })
    )

    (ok true)
  )
)

(define-public (update-crisis-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-threshold u0) err-invalid-params)
    (var-set crisis-threshold-hours new-threshold)
    (ok true)
  )
)

(define-public (toggle-contract-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active (not (var-get contract-active)))
    (ok (var-get contract-active))
  )
)

;; read only functions
(define-read-only (get-debugging-session (session-id uint))
  (ok (map-get? debugging-sessions { session-id: session-id }))
)

(define-read-only (get-user-stats (developer principal))
  (ok (map-get? user-session-stats { developer: developer }))
)

(define-read-only (get-active-session (developer principal))
  (ok (map-get? active-sessions { developer: developer }))
)

(define-read-only (get-crisis-report (session-id uint))
  (ok (map-get? crisis-reports { session-id: session-id }))
)

(define-read-only (get-bug-category-stats (category uint))
  (ok (map-get? bug-category-stats { category: category }))
)

(define-read-only (get-solution-effectiveness (solution-type uint))
  (ok (map-get? solution-effectiveness { solution-type: solution-type }))
)

(define-read-only (get-total-sessions)
  (ok (var-get total-sessions))
)

(define-read-only (get-total-cache-clears)
  (ok (var-get total-cache-clears))
)

(define-read-only (get-total-debugging-time)
  (ok (var-get total-debugging-time))
)

(define-read-only (get-crisis-threshold)
  (ok (var-get crisis-threshold-hours))
)

(define-read-only (is-contract-active)
  (ok (var-get contract-active))
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)
