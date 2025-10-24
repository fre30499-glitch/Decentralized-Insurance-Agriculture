(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED u1)
(define-constant ERR_ALREADY_ENROLLED u2)
(define-constant ERR_NOT_ENROLLED u3)
(define-constant ERR_INSUFFICIENT_FUNDS u4)
(define-constant ERR_INVALID_CONDITION u5)
(define-constant ERR_ALREADY_CLAIMED u6)
(define-constant ERR_NOT_FOUND u7)

(define-map policies
  { farmer: principal }
  {
    premium: uint,
    coverage-amount: uint,
    rainfall-threshold-mm: uint,  ;; e.g., 50mm/month for drought
    enrolled: bool,
    claimed: bool
  }
)

(define-map liquidity-pool
  { pool-id: uint }
  {
    total-funds: uint,
    locked-funds: uint
  }
)

(define-data-var pool-counter uint u0)
(define-data-var oracle-address principal 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Deposit liquidity into the pool
(define-public (deposit-liquidity (amount uint))
  (let ((pool-id (var-get pool-counter)))
    (if (is-eq amount u0)
      (err ERR_INSUFFICIENT_FUNDS)
      (begin
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (match (map-get? liquidity-pool { pool-id: pool-id })
          pool
          (map-set liquidity-pool { pool-id: pool-id }
            {
              total-funds: (+ (get total-funds pool) amount),
              locked-funds: (get locked-funds pool)
            })
          (begin
            (map-insert liquidity-pool { pool-id: pool-id }
              { total-funds: amount, locked-funds: u0 })
            (var-set pool-counter (+ pool-id u1))
          )
        )
        (ok true)
      )
    )
  )
)

;; Enroll farmer in insurance policy
(define-public (enroll-farmer (premium uint) (coverage-amount uint) (rainfall-threshold-mm uint))
  (let ((farmer tx-sender))
    (match (map-get? policies { farmer: farmer })
      existing
      (err ERR_ALREADY_ENROLLED)
      (begin
        (try! (stx-transfer? premium farmer (as-contract tx-sender)))
        (map-insert policies { farmer: farmer }
          {
            premium: premium,
            coverage-amount: coverage-amount,
            rainfall-threshold-mm: rainfall-threshold-mm,
            enrolled: true,
            claimed: false
          })
        (ok true)
      )
    )
  )
)

;; Oracle submits weather data to trigger payout
(define-public (submit-weather-data (farmer principal) (rainfall-mm uint))
  (let ((policy (unwrap! (map-get? policies { farmer: farmer }) (err ERR_NOT_ENROLLED))))
    (if (is-eq tx-sender (var-get oracle-address))
      (if (and (<= rainfall-mm (get rainfall-threshold-mm policy)) (not (get claimed policy)))
        (begin
          (try! (as-contract (stx-transfer? (get coverage-amount policy) tx-sender farmer)))
          (map-set policies { farmer: farmer }
            (merge policy { claimed: true }))
          (ok true)
        )
        (err ERR_INVALID_CONDITION)
      )
      (err ERR_NOT_AUTHORIZED)
    )
  )
)

;; Set oracle address (contract owner only)
(define-public (set-oracle-address (new-oracle principal))
  (if (is-eq tx-sender CONTRACT_OWNER)
    (ok (var-set oracle-address new-oracle))
    (err ERR_NOT_AUTHORIZED)
  )
)

;; Withdraw funds from pool (owner only, for unlocked funds)
(define-public (withdraw-liquidity (pool-id uint) (amount uint))
  (let ((pool (unwrap! (map-get? liquidity-pool { pool-id: pool-id }) (err ERR_NOT_FOUND))))
    (if (is-eq tx-sender CONTRACT_OWNER)
      (if (<= amount (- (get total-funds pool) (get locked-funds pool)))
        (begin
          (try! (as-contract (stx-transfer? amount tx-sender CONTRACT_OWNER)))
          (map-set liquidity-pool { pool-id: pool-id }
            { total-funds: (- (get total-funds pool) amount), locked-funds: (get locked-funds pool) })
          (ok true)
        )
        (err ERR_INSUFFICIENT_FUNDS)
      )
      (err ERR_NOT_AUTHORIZED)
    )
  )
)

;; Read-only: Get policy details
(define-read-only (get-policy (farmer principal))
  (map-get? policies { farmer: farmer })
)

;; Read-only: Get liquidity pool details
(define-read-only (get-liquidity-pool (pool-id uint))
  (map-get? liquidity-pool { pool-id: pool-id })
)