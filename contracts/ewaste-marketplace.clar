;; Tokenized E-Waste Recycling Marketplace
;; A decentralized platform rewarding recycling centers for verified e-waste collection volumes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-not-verified (err u106))
(define-constant err-already-verified (err u107))
(define-constant err-center-suspended (err u108))
(define-constant err-invalid-category (err u109))
(define-constant err-contract-paused (err u110))
(define-constant err-invalid-order (err u111))
(define-constant err-order-not-active (err u112))
(define-constant err-invalid-weight (err u113))

;; Data Variables
(define-data-var operator principal contract-owner)
(define-data-var token-name (string-ascii 32) "E-Waste Reward Token")
(define-data-var token-symbol (string-ascii 10) "EWR")
(define-data-var total-supply uint u0)
(define-data-var reward-rate uint u10) ;; tokens per kg
(define-data-var contract-paused bool false)
(define-data-var center-count uint u0)
(define-data-var collection-count uint u0)
(define-data-var order-count uint u0)
(define-data-var total-ewaste-collected uint u0)

;; Data Maps
(define-map recycling-centers
  principal
  {
    name: (string-ascii 100),
    registered-at: uint,
    verified: bool,
    active: bool,
    total-collected: uint,
    collection-count: uint,
    last-collection: uint
  }
)

(define-map collection-records
  uint
  {
    center: principal,
    weight-kg: uint,
    category: (string-ascii 20),
    submitted-at: uint,
    verified: bool,
    verified-at: uint,
    tokens-awarded: uint
  }
)

(define-map token-balances principal uint)

(define-map market-orders
  uint
  {
    creator: principal,
    order-type: (string-ascii 4),
    amount: uint,
    price-per-token: uint,
    active: bool,
    created-at: uint,
    filled-amount: uint
  }
)

(define-map center-collections principal (list 200 uint))
(define-map valid-categories (string-ascii 20) bool)

;; Initialize valid waste categories
(map-set valid-categories "computers" true)
(map-set valid-categories "phones" true)
(map-set valid-categories "appliances" true)
(map-set valid-categories "batteries" true)
(map-set valid-categories "cables" true)

;; Private Functions
(define-private (is-valid-category (category (string-ascii 20)))
  (default-to false (map-get? valid-categories category))
)

(define-private (calculate-reward (weight uint))
  (* weight (var-get reward-rate))
)

(define-private (mint-tokens (recipient principal) (amount uint))
  (begin
    (map-set token-balances recipient 
      (+ (get-balance recipient) amount))
    (var-set total-supply (+ (var-get total-supply) amount))
    true
  )
)

;; Read-only Functions
(define-read-only (get-operator)
  (var-get operator)
)

(define-read-only (get-token-name)
  (ok (var-get token-name))
)

(define-read-only (get-token-symbol)
  (ok (var-get token-symbol))
)

(define-read-only (get-total-supply)
  (ok (var-get total-supply))
)

(define-read-only (get-balance (account principal))
  (default-to u0 (map-get? token-balances account))
)

(define-read-only (get-reward-rate)
  (var-get reward-rate)
)

(define-read-only (get-center-info (center principal))
  (map-get? recycling-centers center)
)

(define-read-only (get-collection-info (collection-id uint))
  (map-get? collection-records collection-id)
)

(define-read-only (get-order-info (order-id uint))
  (map-get? market-orders order-id)
)

(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

(define-read-only (get-center-count)
  (var-get center-count)
)

(define-read-only (get-collection-count)
  (var-get collection-count)
)

(define-read-only (get-order-count)
  (var-get order-count)
)

(define-read-only (get-total-ewaste)
  (var-get total-ewaste-collected)
)

(define-read-only (get-center-collections (center principal))
  (default-to (list) (map-get? center-collections center))
)

;; Public Functions - Center Management
(define-public (register-center (name (string-ascii 100)))
  (let
    (
      (caller tx-sender)
      (current-block burn-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-none (map-get? recycling-centers caller)) err-already-exists)
    
    (map-set recycling-centers caller {
      name: name,
      registered-at: current-block,
      verified: false,
      active: true,
      total-collected: u0,
      collection-count: u0,
      last-collection: u0
    })
    (var-set center-count (+ (var-get center-count) u1))
    (ok true)
  )
)

(define-public (verify-center (center principal))
  (let
    (
      (center-data (unwrap! (map-get? recycling-centers center) err-not-found))
    )
    (asserts! (is-eq tx-sender (var-get operator)) err-owner-only)
    (asserts! (not (get verified center-data)) err-already-verified)
    
    (map-set recycling-centers center 
      (merge center-data { verified: true }))
    (ok true)
  )
)

(define-public (suspend-center (center principal))
  (let
    (
      (center-data (unwrap! (map-get? recycling-centers center) err-not-found))
    )
    (asserts! (is-eq tx-sender (var-get operator)) err-owner-only)
    
    (map-set recycling-centers center 
      (merge center-data { active: false }))
    (ok true)
  )
)

(define-public (reactivate-center (center principal))
  (let
    (
      (center-data (unwrap! (map-get? recycling-centers center) err-not-found))
    )
    (asserts! (is-eq tx-sender (var-get operator)) err-owner-only)
    
    (map-set recycling-centers center 
      (merge center-data { active: true }))
    (ok true)
  )
)

;; Collection Management
(define-public (submit-collection (weight-kg uint) (category (string-ascii 20)))
  (let
    (
      (caller tx-sender)
      (center-data (unwrap! (map-get? recycling-centers caller) err-not-found))
      (collection-id (+ (var-get collection-count) u1))
      (current-collections (default-to (list) (map-get? center-collections caller)))
      (current-block burn-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get verified center-data) err-not-verified)
    (asserts! (get active center-data) err-center-suspended)
    (asserts! (is-valid-category category) err-invalid-category)
    (asserts! (and (>= weight-kg u1) (<= weight-kg u10000)) err-invalid-weight)
    
    (map-set collection-records collection-id {
      center: caller,
      weight-kg: weight-kg,
      category: category,
      submitted-at: current-block,
      verified: false,
      verified-at: u0,
      tokens-awarded: u0
    })
    
    (map-set center-collections caller 
      (unwrap-panic (as-max-len? (append current-collections collection-id) u200)))
    
    (var-set collection-count collection-id)
    
    (ok collection-id)
  )
)

(define-public (verify-collection (collection-id uint))
  (let
    (
      (collection-data (unwrap! (map-get? collection-records collection-id) err-not-found))
      (center (get center collection-data))
      (center-data (unwrap! (map-get? recycling-centers center) err-not-found))
      (weight (get weight-kg collection-data))
      (reward-amount (calculate-reward weight))
      (current-block burn-block-height)
    )
    (asserts! (is-eq tx-sender (var-get operator)) err-owner-only)
    (asserts! (not (get verified collection-data)) err-already-verified)
    
    (map-set collection-records collection-id 
      (merge collection-data {
        verified: true,
        verified-at: current-block,
        tokens-awarded: reward-amount
      }))
    
    (map-set recycling-centers center
      (merge center-data {
        total-collected: (+ (get total-collected center-data) weight),
        collection-count: (+ (get collection-count center-data) u1),
        last-collection: current-block
      }))
    
    (var-set total-ewaste-collected 
      (+ (var-get total-ewaste-collected) weight))
    
    (mint-tokens center reward-amount)
    (ok reward-amount)
  )
)

;; Token Management
(define-public (transfer (amount uint) (recipient principal))
  (let
    (
      (sender tx-sender)
      (sender-balance (get-balance sender))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= sender-balance amount) err-insufficient-balance)
    
    (map-set token-balances sender (- sender-balance amount))
    (map-set token-balances recipient (+ (get-balance recipient) amount))
    (ok true)
  )
)

;; Marketplace Functions
(define-public (create-order (order-type (string-ascii 4)) (amount uint) (price-per-token uint))
  (let
    (
      (caller tx-sender)
      (order-id (+ (var-get order-count) u1))
      (current-block burn-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> price-per-token u0) err-invalid-amount)
    (asserts! (or (is-eq order-type "buy") (is-eq order-type "sell")) err-invalid-order)
    
    (if (is-eq order-type "sell")
      (asserts! (>= (get-balance caller) amount) err-insufficient-balance)
      true
    )
    
    (map-set market-orders order-id {
      creator: caller,
      order-type: order-type,
      amount: amount,
      price-per-token: price-per-token,
      active: true,
      created-at: current-block,
      filled-amount: u0
    })
    
    (var-set order-count order-id)
    (ok order-id)
  )
)

(define-public (fill-order (order-id uint) (fill-amount uint))
  (let
    (
      (order-data (unwrap! (map-get? market-orders order-id) err-not-found))
      (order-creator (get creator order-data))
      (remaining-amount (- (get amount order-data) (get filled-amount order-data)))
      (caller tx-sender)
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get active order-data) err-order-not-active)
    (asserts! (> fill-amount u0) err-invalid-amount)
    (asserts! (<= fill-amount remaining-amount) err-invalid-amount)
    (asserts! (not (is-eq caller order-creator)) err-unauthorized)
    
    (if (is-eq (get order-type order-data) "sell")
      (begin
        (asserts! (>= (get-balance order-creator) fill-amount) err-insufficient-balance)
        (map-set token-balances order-creator 
          (- (get-balance order-creator) fill-amount))
        (map-set token-balances caller 
          (+ (get-balance caller) fill-amount))
      )
      (begin
        (asserts! (>= (get-balance caller) fill-amount) err-insufficient-balance)
        (map-set token-balances caller 
          (- (get-balance caller) fill-amount))
        (map-set token-balances order-creator 
          (+ (get-balance order-creator) fill-amount))
      )
    )
    
    (let
      (
        (new-filled (+ (get filled-amount order-data) fill-amount))
      )
      (map-set market-orders order-id
        (merge order-data {
          filled-amount: new-filled,
          active: (< new-filled (get amount order-data))
        }))
    )
    
    (ok true)
  )
)

(define-public (cancel-order (order-id uint))
  (let
    (
      (order-data (unwrap! (map-get? market-orders order-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator order-data)) err-unauthorized)
    (asserts! (get active order-data) err-order-not-active)
    
    (map-set market-orders order-id
      (merge order-data { active: false }))
    (ok true)
  )
)

;; Administrative Functions
(define-public (set-reward-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender (var-get operator)) err-owner-only)
    (asserts! (> new-rate u0) err-invalid-amount)
    (var-set reward-rate new-rate)
    (ok true)
  )
)

(define-public (toggle-pause)
  (begin
    (asserts! (is-eq tx-sender (var-get operator)) err-owner-only)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

(define-public (set-operator (new-operator principal))
  (begin
    (asserts! (is-eq tx-sender (var-get operator)) err-owner-only)
    (var-set operator new-operator)
    (ok true)
  )
)

(define-public (add-waste-category (category (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender (var-get operator)) err-owner-only)
    (map-set valid-categories category true)
    (ok true)
  )
)

(define-public (remove-waste-category (category (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender (var-get operator)) err-owner-only)
    (map-set valid-categories category false)
    (ok true)
  )
)

;; title: ewaste-marketplace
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

