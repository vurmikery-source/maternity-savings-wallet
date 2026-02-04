;; Crypto-Backed Maternity Savings Wallet
;; A secure savings system for expecting mothers with time-locked tranche withdrawals

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-wallet-exists (err u101))
(define-constant err-wallet-not-found (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-tranche-locked (err u104))
(define-constant err-tranche-claimed (err u105))
(define-constant err-contract-paused (err u106))
(define-constant err-invalid-due-date (err u107))
(define-constant err-no-balance (err u108))
(define-constant err-wallet-not-closed (err u109))
(define-constant err-tranches-not-complete (err u110))
(define-constant err-invalid-tranche (err u111))

;; Block height constants (144 blocks per day approximately)
(define-constant blocks-per-day u144)
(define-constant days-30-blocks (* u30 blocks-per-day))
(define-constant days-90-blocks (* u90 blocks-per-day))

;; Data Variables
(define-data-var contract-paused bool false)

;; Data Maps
(define-map wallets
  principal
  {
    total-deposited: uint,
    due-date-block: uint,
    tranche-1-claimed: bool,
    tranche-2-claimed: bool,
    tranche-3-claimed: bool,
    tranche-4-claimed: bool,
    wallet-active: bool,
    creation-block: uint
  }
)

(define-map wallet-balances
  principal
  uint
)

(define-map deposit-history
  { wallet: principal, deposit-id: uint }
  { amount: uint, block-height: uint }
)

(define-map deposit-counter
  principal
  uint
)

;; Private Functions

(define-private (calculate-tranche-amount (total uint))
  (/ total u4)
)

(define-private (get-tranche-unlock-block (due-date uint) (tranche-number uint))
  (if (is-eq tranche-number u1)
    (- due-date days-30-blocks)
    (if (is-eq tranche-number u2)
      due-date
      (if (is-eq tranche-number u3)
        (+ due-date days-30-blocks)
        (if (is-eq tranche-number u4)
          (+ due-date days-90-blocks)
          u0
        )
      )
    )
  )
)

(define-private (is-valid-tranche-number (tranche uint))
  (and (>= tranche u1) (<= tranche u4))
)

(define-private (increment-deposit-counter (wallet principal))
  (let
    (
      (current-count (default-to u0 (map-get? deposit-counter wallet)))
    )
    (map-set deposit-counter wallet (+ current-count u1))
    (+ current-count u1)
  )
)

;; Read-Only Functions

(define-read-only (get-wallet (account principal))
  (map-get? wallets account)
)

(define-read-only (get-total-balance (account principal))
  (ok (default-to u0 (map-get? wallet-balances account)))
)

(define-read-only (get-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-tranche-amount (account principal))
  (let
    (
      (balance (default-to u0 (map-get? wallet-balances account)))
    )
    (ok (calculate-tranche-amount balance))
  )
)

(define-read-only (is-tranche-unlocked (account principal) (tranche-number uint) (current-height uint))
  (let
    (
      (wallet (unwrap! (map-get? wallets account) (err err-wallet-not-found)))
      (due-date (get due-date-block wallet))
      (unlock-block (get-tranche-unlock-block due-date tranche-number))
    )
    (if (not (is-valid-tranche-number tranche-number))
      (err err-invalid-tranche)
      (ok (>= current-height unlock-block))
    )
  )
)

(define-read-only (get-available-tranches (account principal) (current-height uint))
  (let
    (
      (wallet (unwrap! (map-get? wallets account) (err err-wallet-not-found)))
      (due-date (get due-date-block wallet))
      (t1-claimed (get tranche-1-claimed wallet))
      (t2-claimed (get tranche-2-claimed wallet))
      (t3-claimed (get tranche-3-claimed wallet))
      (t4-claimed (get tranche-4-claimed wallet))
      (t1-unlock (get-tranche-unlock-block due-date u1))
      (t2-unlock (get-tranche-unlock-block due-date u2))
      (t3-unlock (get-tranche-unlock-block due-date u3))
      (t4-unlock (get-tranche-unlock-block due-date u4))
    )
    (ok {
      tranche-1-available: (and (>= current-height t1-unlock) (not t1-claimed)),
      tranche-2-available: (and (>= current-height t2-unlock) (not t2-claimed)),
      tranche-3-available: (and (>= current-height t3-unlock) (not t3-claimed)),
      tranche-4-available: (and (>= current-height t4-unlock) (not t4-claimed))
    })
  )
)

(define-read-only (get-deposit-count (account principal))
  (ok (default-to u0 (map-get? deposit-counter account)))
)

(define-read-only (get-deposit-record (account principal) (deposit-id uint))
  (map-get? deposit-history { wallet: account, deposit-id: deposit-id })
)

;; Public Functions

(define-public (create-wallet (due-date-block uint))
  (let
    (
      (caller tx-sender)
      (current-height stacks-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-none (map-get? wallets caller)) err-wallet-exists)
    (asserts! (> due-date-block current-height) err-invalid-due-date)
    
    (map-set wallets caller {
      total-deposited: u0,
      due-date-block: due-date-block,
      tranche-1-claimed: false,
      tranche-2-claimed: false,
      tranche-3-claimed: false,
      tranche-4-claimed: false,
      wallet-active: true,
      creation-block: current-height
    })
    
    (map-set wallet-balances caller u0)
    (map-set deposit-counter caller u0)
    
    (ok true)
  )
)

(define-public (deposit (amount uint))
  (let
    (
      (caller tx-sender)
      (wallet (unwrap! (map-get? wallets caller) err-wallet-not-found))
      (current-balance (default-to u0 (map-get? wallet-balances caller)))
      (new-balance (+ current-balance amount))
      (new-total (+ (get total-deposited wallet) amount))
      (deposit-id (increment-deposit-counter caller))
      (current-height stacks-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (get wallet-active wallet) err-wallet-not-found)
    
    (try! (stx-transfer? amount caller (as-contract tx-sender)))
    
    (map-set wallet-balances caller new-balance)
    (map-set wallets caller (merge wallet { total-deposited: new-total }))
    (map-set deposit-history 
      { wallet: caller, deposit-id: deposit-id }
      { amount: amount, block-height: current-height }
    )
    
    (ok new-balance)
  )
)

(define-public (withdraw-tranche (tranche-number uint))
  (let
    (
      (caller tx-sender)
      (wallet (unwrap! (map-get? wallets caller) err-wallet-not-found))
      (balance (default-to u0 (map-get? wallet-balances caller)))
      (due-date (get due-date-block wallet))
      (unlock-block (get-tranche-unlock-block due-date tranche-number))
      (tranche-amount (calculate-tranche-amount balance))
      (current-height stacks-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get wallet-active wallet) err-wallet-not-found)
    (asserts! (> balance u0) err-no-balance)
    (asserts! (is-valid-tranche-number tranche-number) err-invalid-tranche)
    (asserts! (>= current-height unlock-block) err-tranche-locked)
    
    (if (is-eq tranche-number u1)
      (begin
        (asserts! (not (get tranche-1-claimed wallet)) err-tranche-claimed)
        (map-set wallets caller (merge wallet { tranche-1-claimed: true }))
      )
      (if (is-eq tranche-number u2)
        (begin
          (asserts! (not (get tranche-2-claimed wallet)) err-tranche-claimed)
          (map-set wallets caller (merge wallet { tranche-2-claimed: true }))
        )
        (if (is-eq tranche-number u3)
          (begin
            (asserts! (not (get tranche-3-claimed wallet)) err-tranche-claimed)
            (map-set wallets caller (merge wallet { tranche-3-claimed: true }))
          )
          (begin
            (asserts! (not (get tranche-4-claimed wallet)) err-tranche-claimed)
            (map-set wallets caller (merge wallet { tranche-4-claimed: true }))
          )
        )
      )
    )
    
    (map-set wallet-balances caller (- balance tranche-amount))
    (try! (as-contract (stx-transfer? tranche-amount tx-sender caller)))
    
    (ok tranche-amount)
  )
)

(define-public (emergency-withdraw)
  (let
    (
      (caller tx-sender)
      (wallet (unwrap! (map-get? wallets caller) err-wallet-not-found))
      (balance (default-to u0 (map-get? wallet-balances caller)))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get wallet-active wallet) err-wallet-not-found)
    (asserts! (> balance u0) err-no-balance)
    
    (map-set wallet-balances caller u0)
    (map-set wallets caller (merge wallet {
      tranche-1-claimed: true,
      tranche-2-claimed: true,
      tranche-3-claimed: true,
      tranche-4-claimed: true
    }))
    
    (try! (as-contract (stx-transfer? balance tx-sender caller)))
    
    (ok balance)
  )
)

(define-public (update-due-date (new-due-date uint))
  (let
    (
      (caller tx-sender)
      (wallet (unwrap! (map-get? wallets caller) err-wallet-not-found))
      (current-height stacks-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get wallet-active wallet) err-wallet-not-found)
    (asserts! (> new-due-date current-height) err-invalid-due-date)
    
    (map-set wallets caller (merge wallet { due-date-block: new-due-date }))
    
    (ok true)
  )
)

(define-public (close-wallet)
  (let
    (
      (caller tx-sender)
      (wallet (unwrap! (map-get? wallets caller) err-wallet-not-found))
      (balance (default-to u0 (map-get? wallet-balances caller)))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get wallet-active wallet) err-wallet-not-found)
    (asserts! (is-eq balance u0) err-wallet-not-closed)
    (asserts! (get tranche-1-claimed wallet) err-tranches-not-complete)
    (asserts! (get tranche-2-claimed wallet) err-tranches-not-complete)
    (asserts! (get tranche-3-claimed wallet) err-tranches-not-complete)
    (asserts! (get tranche-4-claimed wallet) err-tranches-not-complete)
    
    (map-set wallets caller (merge wallet { wallet-active: false }))
    
    (ok true)
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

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

