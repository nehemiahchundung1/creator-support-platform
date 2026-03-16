;; Creator Support Platform - On-Chain Micro-Donation System
;; A transparent platform connecting supporters with artists, writers, and creators

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-transfer-failed (err u106))
(define-constant err-too-early (err u107))
(define-constant err-inactive (err u108))
(define-constant err-invalid-input (err u109))

;; Platform configuration constants
(define-constant platform-fee-percentage u250) ;; 2.5% in basis points (250/10000)
(define-constant basis-points u10000)
(define-constant min-donation-amount u1000000) ;; 1 STX minimum
(define-constant recurring-payment-interval u2592000) ;; ~30 days in seconds

;; Data Variables
(define-data-var total-creators uint u0)
(define-data-var total-donations uint u0)
(define-data-var total-volume uint u0)
(define-data-var platform-fee-collected uint u0)
(define-data-var platform-active bool true)

;; Data Maps

;; Creator profile information
(define-map creators
  principal
  {
    name: (string-ascii 100),
    description: (string-utf8 500),
    balance: uint,
    total-received: uint,
    supporter-count: uint,
    active: bool,
    registered-at: uint
  }
)

;; Recurring donation subscriptions
(define-map recurring-donations
  { supporter: principal, creator: principal }
  {
    amount: uint,
    last-payment: uint,
    next-payment: uint,
    total-paid: uint,
    active: bool,
    created-at: uint
  }
)

;; Individual donation records
(define-map donation-history
  { donation-id: uint }
  {
    supporter: principal,
    creator: principal,
    amount: uint,
    fee-amount: uint,
    timestamp: uint,
    recurring: bool
  }
)

;; Supporter statistics
(define-map supporter-stats
  principal
  {
    total-donated: uint,
    donation-count: uint,
    active-subscriptions: uint,
    first-donation: uint
  }
)

;; Creator withdrawal tracking
(define-map withdrawal-history
  { creator: principal, withdrawal-id: uint }
  {
    amount: uint,
    timestamp: uint
  }
)

;; Private Functions

;; Calculate platform fee for a donation amount
(define-private (calculate-fee (amount uint))
  (/ (* amount platform-fee-percentage) basis-points)
)

;; Update creator balance after donation
(define-private (update-creator-balance (creator principal) (amount uint) (fee uint))
  (let
    (
      (creator-data (unwrap! (map-get? creators creator) err-not-found))
      (net-amount (- amount fee))
    )
    (ok (map-set creators creator
      (merge creator-data {
        balance: (+ (get balance creator-data) net-amount),
        total-received: (+ (get total-received creator-data) net-amount)
      })
    ))
  )
)

;; Initialize supporter stats if first donation
(define-private (initialize-supporter-if-needed (supporter principal) (timestamp uint))
  (match (map-get? supporter-stats supporter)
    existing-stats true
    (begin
      (map-set supporter-stats supporter {
        total-donated: u0,
        donation-count: u0,
        active-subscriptions: u0,
        first-donation: timestamp
      })
      true
    )
  )
)

;; Update supporter statistics
(define-private (update-supporter-stats (supporter principal) (amount uint) (is-recurring bool))
  (let
    (
      (stats (unwrap! (map-get? supporter-stats supporter) err-not-found))
    )
    (ok (map-set supporter-stats supporter
      (merge stats {
        total-donated: (+ (get total-donated stats) amount),
        donation-count: (+ (get donation-count stats) u1),
        active-subscriptions: (if is-recurring 
                                 (+ (get active-subscriptions stats) u1)
                                 (get active-subscriptions stats))
      })
    ))
  )
)

;; Record donation in history
(define-private (record-donation (supporter principal) (creator principal) (amount uint) (fee uint) (is-recurring bool))
  (let
    (
      (donation-id (var-get total-donations))
    )
    (map-set donation-history { donation-id: donation-id }
      {
        supporter: supporter,
        creator: creator,
        amount: amount,
        fee-amount: fee,
        timestamp: stacks-block-height,
        recurring: is-recurring
      }
    )
    (var-set total-donations (+ donation-id u1))
    (ok donation-id)
  )
)

;; Public Functions

;; Register as a creator on the platform
(define-public (register-creator (name (string-ascii 100)) (description (string-utf8 500)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (var-get platform-active) err-inactive)
    (asserts! (is-none (map-get? creators caller)) err-already-exists)
    (asserts! (> (len name) u0) err-invalid-input)
    
    (map-set creators caller {
      name: name,
      description: description,
      balance: u0,
      total-received: u0,
      supporter-count: u0,
      active: true,
      registered-at: stacks-block-height
    })
    (var-set total-creators (+ (var-get total-creators) u1))
    (ok true)
  )
)

;; Update creator profile information
(define-public (update-creator-info (name (string-ascii 100)) (description (string-utf8 500)))
  (let
    (
      (caller tx-sender)
      (creator-data (unwrap! (map-get? creators caller) err-not-found))
    )
    (asserts! (get active creator-data) err-inactive)
    (asserts! (> (len name) u0) err-invalid-input)
    
    (ok (map-set creators caller
      (merge creator-data {
        name: name,
        description: description
      })
    ))
  )
)

;; Make a one-time donation to a creator
(define-public (make-donation (creator principal) (amount uint))
  (let
    (
      (supporter tx-sender)
      (fee (calculate-fee amount))
      (net-amount (- amount fee))
      (creator-data (unwrap! (map-get? creators creator) err-not-found))
    )
    (asserts! (var-get platform-active) err-inactive)
    (asserts! (get active creator-data) err-inactive)
    (asserts! (>= amount min-donation-amount) err-invalid-amount)
    (asserts! (not (is-eq supporter creator)) err-unauthorized)
    
    ;; Transfer donation amount from supporter
    (unwrap! (stx-transfer? amount supporter (as-contract tx-sender)) err-transfer-failed)
    
    ;; Initialize supporter stats if needed
    (initialize-supporter-if-needed supporter stacks-block-height)
    
    ;; Update creator balance
    (unwrap! (update-creator-balance creator amount fee) err-transfer-failed)
    
    ;; Update supporter statistics
    (unwrap! (update-supporter-stats supporter amount false) err-transfer-failed)
    
    ;; Record donation
    (unwrap! (record-donation supporter creator amount fee false) err-transfer-failed)
    
    ;; Update platform statistics
    (var-set total-volume (+ (var-get total-volume) amount))
    (var-set platform-fee-collected (+ (var-get platform-fee-collected) fee))
    
    (ok net-amount)
  )
)

;; Setup recurring monthly donation to a creator
(define-public (setup-recurring-donation (creator principal) (amount uint))
  (let
    (
      (supporter tx-sender)
      (subscription-key { supporter: supporter, creator: creator })
    )
    (asserts! (var-get platform-active) err-inactive)
    (asserts! (is-none (map-get? recurring-donations subscription-key)) err-already-exists)
    (asserts! (>= amount min-donation-amount) err-invalid-amount)
    (asserts! (not (is-eq supporter creator)) err-unauthorized)
    (asserts! (is-some (map-get? creators creator)) err-not-found)
    
    ;; Initialize supporter stats if needed
    (initialize-supporter-if-needed supporter stacks-block-height)
    
    ;; Create recurring donation record
    (map-set recurring-donations subscription-key {
      amount: amount,
      last-payment: u0,
      next-payment: stacks-block-height,
      total-paid: u0,
      active: true,
      created-at: stacks-block-height
    })
    
    ;; Process first payment immediately
    (unwrap! (process-recurring-payment creator) err-transfer-failed)
    
    (ok true)
  )
)

;; Cancel an active recurring donation
(define-public (cancel-recurring-donation (creator principal))
  (let
    (
      (supporter tx-sender)
      (subscription-key { supporter: supporter, creator: creator })
      (subscription (unwrap! (map-get? recurring-donations subscription-key) err-not-found))
    )
    (asserts! (get active subscription) err-inactive)
    
    ;; Deactivate subscription
    (map-set recurring-donations subscription-key
      (merge subscription { active: false })
    )
    
    ;; Update supporter stats
    (let
      (
        (stats (unwrap! (map-get? supporter-stats supporter) err-not-found))
      )
      (map-set supporter-stats supporter
        (merge stats {
          active-subscriptions: (- (get active-subscriptions stats) u1)
        })
      )
    )
    
    (ok true)
  )
)

;; Process a recurring payment (can be called by supporter or anyone after interval)
(define-public (process-recurring-payment (creator principal))
  (let
    (
      (supporter tx-sender)
      (subscription-key { supporter: supporter, creator: creator })
      (subscription (unwrap! (map-get? recurring-donations subscription-key) err-not-found))
      (amount (get amount subscription))
      (fee (calculate-fee amount))
      (net-amount (- amount fee))
    )
    (asserts! (var-get platform-active) err-inactive)
    (asserts! (get active subscription) err-inactive)
    (asserts! (>= stacks-block-height (get next-payment subscription)) err-too-early)
    
    ;; Transfer recurring payment
    (unwrap! (stx-transfer? amount supporter (as-contract tx-sender)) err-transfer-failed)
    
    ;; Update creator balance
    (unwrap! (update-creator-balance creator amount fee) err-transfer-failed)
    
    ;; Update subscription record
    (map-set recurring-donations subscription-key
      (merge subscription {
        last-payment: stacks-block-height,
        next-payment: (+ stacks-block-height recurring-payment-interval),
        total-paid: (+ (get total-paid subscription) amount)
      })
    )
    
    ;; Update supporter statistics
    (unwrap! (update-supporter-stats supporter amount true) err-transfer-failed)
    
    ;; Record donation
    (unwrap! (record-donation supporter creator amount fee true) err-transfer-failed)
    
    ;; Update platform statistics
    (var-set total-volume (+ (var-get total-volume) amount))
    (var-set platform-fee-collected (+ (var-get platform-fee-collected) fee))
    
    (ok net-amount)
  )
)

;; Withdraw accumulated donations
(define-public (withdraw-funds (amount uint))
  (let
    (
      (creator tx-sender)
      (creator-data (unwrap! (map-get? creators creator) err-not-found))
      (current-balance (get balance creator-data))
    )
    (asserts! (get active creator-data) err-inactive)
    (asserts! (>= current-balance amount) err-insufficient-funds)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer funds to creator
    (unwrap! (as-contract (stx-transfer? amount tx-sender creator)) err-transfer-failed)
    
    ;; Update creator balance
    (map-set creators creator
      (merge creator-data {
        balance: (- current-balance amount)
      })
    )
    
    (ok amount)
  )
)

;; Toggle creator active status
(define-public (toggle-creator-status)
  (let
    (
      (creator tx-sender)
      (creator-data (unwrap! (map-get? creators creator) err-not-found))
    )
    (ok (map-set creators creator
      (merge creator-data {
        active: (not (get active creator-data))
      })
    ))
  )
)

;; Admin function to pause platform in emergency
(define-public (toggle-platform-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set platform-active (not (var-get platform-active)))
    (ok (var-get platform-active))
  )
)

;; Admin function to withdraw platform fees
(define-public (withdraw-platform-fees)
  (let
    (
      (fee-balance (var-get platform-fee-collected))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> fee-balance u0) err-insufficient-funds)
    
    (unwrap! (as-contract (stx-transfer? fee-balance tx-sender contract-owner)) err-transfer-failed)
    (var-set platform-fee-collected u0)
    (ok fee-balance)
  )
)

;; Read-Only Functions

;; Get creator profile and stats
(define-read-only (get-creator-info (creator principal))
  (map-get? creators creator)
)

;; Get creator current balance
(define-read-only (get-creator-balance (creator principal))
  (match (map-get? creators creator)
    creator-data (ok (get balance creator-data))
    err-not-found
  )
)

;; Get recurring donation details
(define-read-only (get-recurring-donation (supporter principal) (creator principal))
  (map-get? recurring-donations { supporter: supporter, creator: creator })
)

;; Get supporter statistics
(define-read-only (get-supporter-stats (supporter principal))
  (map-get? supporter-stats supporter)
)

;; Get specific donation record
(define-read-only (get-donation-record (donation-id uint))
  (map-get? donation-history { donation-id: donation-id })
)

;; Get platform-wide statistics
(define-read-only (get-platform-stats)
  (ok {
    total-creators: (var-get total-creators),
    total-donations: (var-get total-donations),
    total-volume: (var-get total-volume),
    platform-fee-collected: (var-get platform-fee-collected),
    platform-active: (var-get platform-active)
  })
)

;; Calculate fee for a given amount
(define-read-only (calculate-platform-fee (amount uint))
  (ok (calculate-fee amount))
)

;; Check if recurring payment is due
(define-read-only (is-payment-due (supporter principal) (creator principal))
  (match (map-get? recurring-donations { supporter: supporter, creator: creator })
    subscription (ok (and 
                       (get active subscription)
                       (>= stacks-block-height (get next-payment subscription))
                     ))
    err-not-found
  )
)

;; Get total creators count
(define-read-only (get-total-creators)
  (ok (var-get total-creators))
)

;; Get total donations count
(define-read-only (get-total-donations)
  (ok (var-get total-donations))
)

;; Get platform active status
(define-read-only (get-platform-status)
  (ok (var-get platform-active))
)

;; Get minimum donation amount
(define-read-only (get-min-donation)
  (ok min-donation-amount)
)

;; Get recurring payment interval
(define-read-only (get-payment-interval)
  (ok recurring-payment-interval)
)

;; Get platform fee percentage
(define-read-only (get-fee-percentage)
  (ok platform-fee-percentage)
)

;; title: creator-support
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

