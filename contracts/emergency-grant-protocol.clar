;; ReliefX - Blockchain Emergency Grant Protocol
;; A decentralized system for automatic crisis fund distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-inactive-pool (err u105))
(define-constant err-inactive-emergency (err u106))
(define-constant err-already-claimed (err u107))
(define-constant err-not-verified (err u108))
(define-constant err-invalid-amount (err u109))
(define-constant err-pool-expired (err u110))
(define-constant err-emergency-expired (err u111))
(define-constant err-transfer-failed (err u112))
(define-constant err-invalid-params (err u113))

;; Data Variables
(define-data-var pool-counter uint u0)
(define-data-var emergency-counter uint u0)
(define-data-var total-grants-distributed uint u0)
(define-data-var protocol-active bool true)

;; Data Maps

;; Grant Pool Storage
(define-map grant-pools
  { pool-id: uint }
  {
    creator: principal,
    total-funds: uint,
    distributed-funds: uint,
    max-grant-per-beneficiary: uint,
    active: bool,
    created-at: uint,
    expires-at: uint,
    emergency-type: (string-ascii 50),
    beneficiary-count: uint
  }
)

;; Emergency Declarations
(define-map emergencies
  { emergency-id: uint }
  {
    pool-id: uint,
    declared-by: principal,
    emergency-name: (string-ascii 100),
    severity-level: uint,
    location: (string-ascii 100),
    active: bool,
    declared-at: uint,
    expires-at: uint,
    affected-count: uint,
    total-released: uint
  }
)

;; Beneficiary Registry
(define-map beneficiaries
  { beneficiary: principal, emergency-id: uint }
  {
    registered-at: uint,
    verified: bool,
    grant-amount: uint,
    claimed: bool,
    verification-notes: (string-ascii 200),
    priority-level: uint
  }
)

;; Claim Records
(define-map grant-claims
  { beneficiary: principal, emergency-id: uint }
  {
    claimed-at: uint,
    amount: uint,
    pool-id: uint,
    processed: bool
  }
)

;; Administrator Access Control
(define-map administrators
  { admin: principal }
  { authorized: bool, added-at: uint }
)

;; Pool Deposits Tracking
(define-map pool-deposits
  { pool-id: uint, depositor: principal }
  { amount: uint, deposited-at: uint }
)

;; Emergency Statistics
(define-map emergency-stats
  { emergency-id: uint }
  {
    total-registered: uint,
    total-verified: uint,
    total-claimed: uint,
    funds-distributed: uint
  }
)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-admin)
  (or 
    (is-contract-owner)
    (default-to false (get authorized (map-get? administrators { admin: tx-sender })))
  )
)

(define-private (pool-exists (pool-id uint))
  (is-some (map-get? grant-pools { pool-id: pool-id }))
)

(define-private (emergency-exists (emergency-id uint))
  (is-some (map-get? emergencies { emergency-id: emergency-id }))
)

(define-private (is-pool-active (pool-id uint))
  (match (map-get? grant-pools { pool-id: pool-id })
    pool (and (get active pool) (<= stacks-block-height (get expires-at pool)))
    false
  )
)

(define-private (is-emergency-active (emergency-id uint))
  (match (map-get? emergencies { emergency-id: emergency-id })
    emergency (and (get active emergency) (<= stacks-block-height (get expires-at emergency)))
    false
  )
)

(define-private (update-pool-funds (pool-id uint) (amount uint) (add bool))
  (match (map-get? grant-pools { pool-id: pool-id })
    pool
      (begin
        (map-set grant-pools
          { pool-id: pool-id }
          (merge pool {
            total-funds: (if add (+ (get total-funds pool) amount) (- (get total-funds pool) amount)),
            distributed-funds: (if (not add) (+ (get distributed-funds pool) amount) (get distributed-funds pool))
          })
        )
        (ok true)
      )
    err-not-found
  )
)

(define-private (increment-emergency-stats (emergency-id uint) (stat-type (string-ascii 20)))
  (let
    (
      (current-stats (default-to
        { total-registered: u0, total-verified: u0, total-claimed: u0, funds-distributed: u0 }
        (map-get? emergency-stats { emergency-id: emergency-id })
      ))
    )
    (map-set emergency-stats
      { emergency-id: emergency-id }
      (if (is-eq stat-type "registered")
        (merge current-stats { total-registered: (+ (get total-registered current-stats) u1) })
        (if (is-eq stat-type "verified")
          (merge current-stats { total-verified: (+ (get total-verified current-stats) u1) })
          (if (is-eq stat-type "claimed")
            (merge current-stats { total-claimed: (+ (get total-claimed current-stats) u1) })
            current-stats
          )
        )
      )
    )
  )
)

;; Public Functions

;; Administrative Functions

(define-public (add-administrator (new-admin principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set administrators
      { admin: new-admin }
      { authorized: true, added-at: stacks-block-height }
    ))
  )
)

(define-public (remove-administrator (admin principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set administrators
      { admin: admin }
      { authorized: false, added-at: stacks-block-height }
    ))
  )
)

(define-public (toggle-protocol-status)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (var-set protocol-active (not (var-get protocol-active))))
  )
)

;; Grant Pool Management

(define-public (create-grant-pool 
    (initial-funds uint)
    (max-grant uint)
    (duration uint)
    (emergency-type (string-ascii 50))
  )
  (let
    (
      (new-pool-id (+ (var-get pool-counter) u1))
    )
    (asserts! (is-admin) err-unauthorized)
    (asserts! (> initial-funds u0) err-invalid-amount)
    (asserts! (> max-grant u0) err-invalid-amount)
    (asserts! (> duration u0) err-invalid-params)
    
    (try! (stx-transfer? initial-funds tx-sender (as-contract tx-sender)))
    
    (map-set grant-pools
      { pool-id: new-pool-id }
      {
        creator: tx-sender,
        total-funds: initial-funds,
        distributed-funds: u0,
        max-grant-per-beneficiary: max-grant,
        active: true,
        created-at: stacks-block-height,
        expires-at: (+ stacks-block-height duration),
        emergency-type: emergency-type,
        beneficiary-count: u0
      }
    )
    
    (var-set pool-counter new-pool-id)
    (ok new-pool-id)
  )
)

(define-public (deposit-to-pool (pool-id uint) (amount uint))
  (begin
    (asserts! (pool-exists pool-id) err-not-found)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-pool-active pool-id) err-inactive-pool)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (try! (update-pool-funds pool-id amount true))
    
    (map-set pool-deposits
      { pool-id: pool-id, depositor: tx-sender }
      { amount: amount, deposited-at: stacks-block-height }
    )
    
    (ok true)
  )
)

(define-public (deactivate-pool (pool-id uint))
  (begin
    (asserts! (is-admin) err-unauthorized)
    (asserts! (pool-exists pool-id) err-not-found)
    
    (match (map-get? grant-pools { pool-id: pool-id })
      pool
        (ok (map-set grant-pools
          { pool-id: pool-id }
          (merge pool { active: false })
        ))
      err-not-found
    )
  )
)

;; Emergency Declaration

(define-public (declare-emergency
    (pool-id uint)
    (emergency-name (string-ascii 100))
    (severity uint)
    (location (string-ascii 100))
    (duration uint)
  )
  (let
    (
      (new-emergency-id (+ (var-get emergency-counter) u1))
    )
    (asserts! (is-admin) err-unauthorized)
    (asserts! (pool-exists pool-id) err-not-found)
    (asserts! (is-pool-active pool-id) err-inactive-pool)
    (asserts! (> duration u0) err-invalid-params)
    (asserts! (<= severity u5) err-invalid-params)
    
    (map-set emergencies
      { emergency-id: new-emergency-id }
      {
        pool-id: pool-id,
        declared-by: tx-sender,
        emergency-name: emergency-name,
        severity-level: severity,
        location: location,
        active: true,
        declared-at: stacks-block-height,
        expires-at: (+ stacks-block-height duration),
        affected-count: u0,
        total-released: u0
      }
    )
    
    (var-set emergency-counter new-emergency-id)
    (ok new-emergency-id)
  )
)

(define-public (deactivate-emergency (emergency-id uint))
  (begin
    (asserts! (is-admin) err-unauthorized)
    (asserts! (emergency-exists emergency-id) err-not-found)
    
    (match (map-get? emergencies { emergency-id: emergency-id })
      emergency
        (ok (map-set emergencies
          { emergency-id: emergency-id }
          (merge emergency { active: false })
        ))
      err-not-found
    )
  )
)

;; Beneficiary Management

(define-public (register-beneficiary
    (emergency-id uint)
    (notes (string-ascii 200))
  )
  (begin
    (asserts! (emergency-exists emergency-id) err-not-found)
    (asserts! (is-emergency-active emergency-id) err-inactive-emergency)
    (asserts! (is-none (map-get? beneficiaries { beneficiary: tx-sender, emergency-id: emergency-id })) err-already-exists)
    
    (map-set beneficiaries
      { beneficiary: tx-sender, emergency-id: emergency-id }
      {
        registered-at: stacks-block-height,
        verified: false,
        grant-amount: u0,
        claimed: false,
        verification-notes: notes,
        priority-level: u1
      }
    )
    
    (increment-emergency-stats emergency-id "registered")
    (ok true)
  )
)

(define-public (verify-beneficiary
    (beneficiary principal)
    (emergency-id uint)
    (grant-amount uint)
    (priority uint)
  )
  (begin
    (asserts! (is-admin) err-unauthorized)
    (asserts! (emergency-exists emergency-id) err-not-found)
    
    (match (map-get? beneficiaries { beneficiary: beneficiary, emergency-id: emergency-id })
      beneficiary-data
        (begin
          (map-set beneficiaries
            { beneficiary: beneficiary, emergency-id: emergency-id }
            (merge beneficiary-data {
              verified: true,
              grant-amount: grant-amount,
              priority-level: priority
            })
          )
          (increment-emergency-stats emergency-id "verified")
          (ok true)
        )
      err-not-found
    )
  )
)

;; Grant Claims and Distribution

(define-public (claim-grant (emergency-id uint))
  (let
    (
      (beneficiary-info (unwrap! (map-get? beneficiaries { beneficiary: tx-sender, emergency-id: emergency-id }) err-not-found))
      (emergency-info (unwrap! (map-get? emergencies { emergency-id: emergency-id }) err-not-found))
      (pool-id (get pool-id emergency-info))
      (pool-info (unwrap! (map-get? grant-pools { pool-id: pool-id }) err-not-found))
      (grant-amount (get grant-amount beneficiary-info))
    )
    (asserts! (get verified beneficiary-info) err-not-verified)
    (asserts! (not (get claimed beneficiary-info)) err-already-claimed)
    (asserts! (is-emergency-active emergency-id) err-inactive-emergency)
    (asserts! (is-pool-active pool-id) err-inactive-pool)
    (asserts! (>= (- (get total-funds pool-info) (get distributed-funds pool-info)) grant-amount) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? grant-amount tx-sender tx-sender)))
    (try! (update-pool-funds pool-id grant-amount false))
    
    (map-set beneficiaries
      { beneficiary: tx-sender, emergency-id: emergency-id }
      (merge beneficiary-info { claimed: true })
    )
    
    (map-set grant-claims
      { beneficiary: tx-sender, emergency-id: emergency-id }
      {
        claimed-at: stacks-block-height,
        amount: grant-amount,
        pool-id: pool-id,
        processed: true
      }
    )
    
    (increment-emergency-stats emergency-id "claimed")
    (var-set total-grants-distributed (+ (var-get total-grants-distributed) grant-amount))
    
    (ok grant-amount)
  )
)

;; Read-Only Functions

(define-read-only (get-pool-info (pool-id uint))
  (ok (map-get? grant-pools { pool-id: pool-id }))
)

(define-read-only (get-emergency-info (emergency-id uint))
  (ok (map-get? emergencies { emergency-id: emergency-id }))
)

(define-read-only (get-beneficiary-info (beneficiary principal) (emergency-id uint))
  (ok (map-get? beneficiaries { beneficiary: beneficiary, emergency-id: emergency-id }))
)

(define-read-only (get-claim-info (beneficiary principal) (emergency-id uint))
  (ok (map-get? grant-claims { beneficiary: beneficiary, emergency-id: emergency-id }))
)

(define-read-only (is-administrator (admin principal))
  (ok (is-admin))
)

(define-read-only (get-pool-available-funds (pool-id uint))
  (match (map-get? grant-pools { pool-id: pool-id })
    pool (ok (- (get total-funds pool) (get distributed-funds pool)))
    err-not-found
  )
)

(define-read-only (get-emergency-stats (emergency-id uint))
  (ok (map-get? emergency-stats { emergency-id: emergency-id }))
)

(define-read-only (has-claimed (beneficiary principal) (emergency-id uint))
  (match (map-get? beneficiaries { beneficiary: beneficiary, emergency-id: emergency-id })
    beneficiary-data (ok (get claimed beneficiary-data))
    (ok false)
  )
)

(define-read-only (get-protocol-stats)
  (ok {
    total-pools: (var-get pool-counter),
    total-emergencies: (var-get emergency-counter),
    total-distributed: (var-get total-grants-distributed),
    protocol-active: (var-get protocol-active)
  })
)

(define-read-only (get-pool-deposit (pool-id uint) (depositor principal))
  (ok (map-get? pool-deposits { pool-id: pool-id, depositor: depositor }))
)

;; title: emergency-grant-protocol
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

