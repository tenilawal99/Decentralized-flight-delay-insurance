;; Delay Payout Automator Contract
;; Parametric flight delay insurance with automatic payouts

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-policy-expired (err u105))
(define-constant err-flight-departed (err u106))
(define-constant err-already-claimed (err u107))
(define-constant err-below-threshold (err u108))
(define-constant err-unauthorized (err u109))
(define-constant err-invalid-delay (err u110))

;; Delay thresholds (in minutes)
(define-constant delay-tier-1 u120)  ;; 2 hours
(define-constant delay-tier-2 u180)  ;; 3 hours
(define-constant delay-tier-3 u240)  ;; 4 hours

;; Payout multipliers (percentage of coverage)
(define-constant payout-tier-1 u100)  ;; 100%
(define-constant payout-tier-2 u150)  ;; 150%
(define-constant payout-tier-3 u200)  ;; 200%

;; Data Variables
(define-data-var policy-counter uint u0)
(define-data-var oracle-address principal tx-sender)
(define-data-var platform-fee-percentage uint u5) ;; 5% fee
(define-data-var total-policies-issued uint u0)
(define-data-var total-payouts-made uint u0)
(define-data-var contract-balance uint u0)

;; Data Maps
(define-map policies
  { policy-id: uint }
  {
    passenger: principal,
    flight-number: (string-ascii 20),
    departure-time: uint,
    premium-paid: uint,
    coverage-amount: uint,
    is-active: bool,
    claimed: bool,
    created-at: uint
  }
)

(define-map flight-delays
  { flight-number: (string-ascii 20), departure-time: uint }
  {
    actual-departure: uint,
    delay-minutes: uint,
    verified: bool,
    verified-at: uint,
    verified-by: principal
  }
)

(define-map passenger-policies
  { passenger: principal, index: uint }
  { policy-id: uint }
)

(define-map passenger-policy-count
  { passenger: principal }
  { count: uint }
)

(define-map payout-history
  { policy-id: uint }
  {
    amount-paid: uint,
    delay-minutes: uint,
    paid-at: uint,
    tier-applied: uint
  }
)

;; Private Functions
(define-private (calculate-payout (coverage uint) (delay-minutes uint))
  (if (>= delay-minutes delay-tier-3)
    (/ (* coverage payout-tier-3) u100)
    (if (>= delay-minutes delay-tier-2)
      (/ (* coverage payout-tier-2) u100)
      (if (>= delay-minutes delay-tier-1)
        (/ (* coverage payout-tier-1) u100)
        u0
      )
    )
  )
)

(define-private (get-payout-tier (delay-minutes uint))
  (if (>= delay-minutes delay-tier-3)
    u3
    (if (>= delay-minutes delay-tier-2)
      u2
      (if (>= delay-minutes delay-tier-1)
        u1
        u0
      )
    )
  )
)

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u100)
)

;; Read-Only Functions
(define-read-only (get-policy (policy-id uint))
  (map-get? policies { policy-id: policy-id })
)

(define-read-only (get-flight-delay (flight-number (string-ascii 20)) (departure-time uint))
  (map-get? flight-delays { flight-number: flight-number, departure-time: departure-time })
)

(define-read-only (get-passenger-policy-count (passenger principal))
  (default-to { count: u0 } (map-get? passenger-policy-count { passenger: passenger }))
)

(define-read-only (get-passenger-policy-at-index (passenger principal) (index uint))
  (map-get? passenger-policies { passenger: passenger, index: index })
)

(define-read-only (get-payout-history (policy-id uint))
  (map-get? payout-history { policy-id: policy-id })
)

(define-read-only (get-contract-stats)
  {
    total-policies: (var-get total-policies-issued),
    total-payouts: (var-get total-payouts-made),
    contract-balance: (var-get contract-balance),
    platform-fee: (var-get platform-fee-percentage)
  }
)

(define-read-only (estimate-payout (coverage uint) (delay-minutes uint))
  (calculate-payout coverage delay-minutes)
)

(define-read-only (get-oracle-address)
  (var-get oracle-address)
)

;; Public Functions

;; Purchase a flight delay insurance policy
(define-public (purchase-policy (flight-number (string-ascii 20)) (departure-time uint) (coverage-amount uint))
  (let
    (
      (policy-id (+ (var-get policy-counter) u1))
      (premium (/ coverage-amount u10)) ;; Premium is 10% of coverage
      (passenger tx-sender)
      (current-count (get count (get-passenger-policy-count passenger)))
    )
    (asserts! (> coverage-amount u0) err-invalid-amount)
    (asserts! (> departure-time block-height) err-flight-departed)
    
    ;; Store policy
    (map-set policies
      { policy-id: policy-id }
      {
        passenger: passenger,
        flight-number: flight-number,
        departure-time: departure-time,
        premium-paid: premium,
        coverage-amount: coverage-amount,
        is-active: true,
        claimed: false,
        created-at: block-height
      }
    )
    
    ;; Update passenger policy tracking
    (map-set passenger-policies
      { passenger: passenger, index: current-count }
      { policy-id: policy-id }
    )
    (map-set passenger-policy-count
      { passenger: passenger }
      { count: (+ current-count u1) }
    )
    
    ;; Update counters
    (var-set policy-counter policy-id)
    (var-set total-policies-issued (+ (var-get total-policies-issued) u1))
    (var-set contract-balance (+ (var-get contract-balance) premium))
    
    (ok policy-id)
  )
)

;; Oracle submits flight delay data
(define-public (submit-flight-delay 
    (flight-number (string-ascii 20)) 
    (scheduled-departure uint)
    (actual-departure uint)
    (delay-minutes uint))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-eq caller (var-get oracle-address)) err-unauthorized)
    (asserts! (>= actual-departure scheduled-departure) err-invalid-delay)
    
    (map-set flight-delays
      { flight-number: flight-number, departure-time: scheduled-departure }
      {
        actual-departure: actual-departure,
        delay-minutes: delay-minutes,
        verified: true,
        verified-at: block-height,
        verified-by: caller
      }
    )
    (ok true)
  )
)

;; Claim payout for delayed flight
(define-public (claim-payout (policy-id uint))
  (let
    (
      (policy (unwrap! (get-policy policy-id) err-not-found))
      (passenger (get passenger policy))
      (flight-number (get flight-number policy))
      (departure-time (get departure-time policy))
      (coverage (get coverage-amount policy))
      (delay-data (unwrap! (get-flight-delay flight-number departure-time) err-not-found))
      (delay-minutes (get delay-minutes delay-data))
      (payout-amount (calculate-payout coverage delay-minutes))
      (platform-fee (calculate-platform-fee payout-amount))
      (net-payout (- payout-amount platform-fee))
      (payout-tier (get-payout-tier delay-minutes))
    )
    (asserts! (is-eq tx-sender passenger) err-unauthorized)
    (asserts! (get is-active policy) err-policy-expired)
    (asserts! (not (get claimed policy)) err-already-claimed)
    (asserts! (get verified delay-data) err-not-found)
    (asserts! (>= delay-minutes delay-tier-1) err-below-threshold)
    (asserts! (>= (var-get contract-balance) net-payout) err-insufficient-funds)
    
    ;; Update policy status
    (map-set policies
      { policy-id: policy-id }
      (merge policy { claimed: true, is-active: false })
    )
    
    ;; Record payout
    (map-set payout-history
      { policy-id: policy-id }
      {
        amount-paid: net-payout,
        delay-minutes: delay-minutes,
        paid-at: block-height,
        tier-applied: payout-tier
      }
    )
    
    ;; Update contract state
    (var-set contract-balance (- (var-get contract-balance) payout-amount))
    (var-set total-payouts-made (+ (var-get total-payouts-made) u1))
    
    (ok net-payout)
  )
)

;; Cancel policy before flight departure
(define-public (cancel-policy (policy-id uint))
  (let
    (
      (policy (unwrap! (get-policy policy-id) err-not-found))
      (passenger (get passenger policy))
      (departure-time (get departure-time policy))
      (premium (get premium-paid policy))
      (refund-amount (/ (* premium u90) u100)) ;; 90% refund
    )
    (asserts! (is-eq tx-sender passenger) err-unauthorized)
    (asserts! (get is-active policy) err-policy-expired)
    (asserts! (> departure-time block-height) err-flight-departed)
    (asserts! (not (get claimed policy)) err-already-claimed)
    
    ;; Update policy status
    (map-set policies
      { policy-id: policy-id }
      (merge policy { is-active: false })
    )
    
    (var-set contract-balance (- (var-get contract-balance) refund-amount))
    (ok refund-amount)
  )
)

;; Admin Functions

(define-public (set-oracle-address (new-oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set oracle-address new-oracle)
    (ok true)
  )
)

(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u20) err-invalid-amount) ;; Max 20% fee
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

(define-public (fund-contract (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (var-set contract-balance (+ (var-get contract-balance) amount))
    (ok true)
  )
)

(define-public (withdraw-fees (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount (var-get contract-balance)) err-insufficient-funds)
    (var-set contract-balance (- (var-get contract-balance) amount))
    (ok true)
  )
)


;; title: delay-payout-automator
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

