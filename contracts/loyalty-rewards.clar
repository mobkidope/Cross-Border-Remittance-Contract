(define-constant LOYALTY_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u200))
(define-constant ERR_INSUFFICIENT_POINTS (err u201))
(define-constant ERR_INVALID_AMOUNT (err u202))

(define-data-var points-per-dollar uint u10)
(define-data-var bonus-threshold uint u1000)
(define-data-var bonus-multiplier uint u2)
(define-data-var reward-rate uint u100)

(define-map loyalty-points
  { user: principal }
  { points: uint, total-earned: uint, level: uint }
)

(define-map reward-history
  { user: principal, reward-id: uint }
  { amount-redeemed: uint, stx-earned: uint, timestamp: uint }
)

(define-data-var next-reward-id uint u1)

(define-read-only (get-loyalty-points (user principal))
  (default-to { points: u0, total-earned: u0, level: u0 }
    (map-get? loyalty-points { user: user }))
)

(define-read-only (calculate-points (transfer-amount uint))
  (let (
    (base-points (/ (* transfer-amount (var-get points-per-dollar)) u100))
    (has-bonus (>= transfer-amount (var-get bonus-threshold)))
  )
    (if has-bonus
      (* base-points (var-get bonus-multiplier))
      base-points
    )
  )
)

(define-read-only (calculate-stx-reward (points uint))
  (/ (* points (var-get reward-rate)) u10000)
)

(define-public (award-points (user principal) (transfer-amount uint))
  (let (
    (points-earned (calculate-points transfer-amount))
    (current-data (get-loyalty-points user))
    (new-points (+ (get points current-data) points-earned))
    (new-total (+ (get total-earned current-data) points-earned))
    (new-level (/ new-total u10000))
  )
    (map-set loyalty-points 
      { user: user }
      { points: new-points, total-earned: new-total, level: new-level }
    )
    (ok points-earned)
  )
)

(define-public (redeem-points (points-to-redeem uint))
  (let (
    (user-data (get-loyalty-points tx-sender))
    (available-points (get points user-data))
    (stx-reward (calculate-stx-reward points-to-redeem))
    (reward-id (var-get next-reward-id))
  )
    (asserts! (>= available-points points-to-redeem) ERR_INSUFFICIENT_POINTS)
    (asserts! (> points-to-redeem u0) ERR_INVALID_AMOUNT)
    (map-set loyalty-points 
      { user: tx-sender }
      (merge user-data { points: (- available-points points-to-redeem) })
    )
    (map-set reward-history 
      { user: tx-sender, reward-id: reward-id }
      { amount-redeemed: points-to-redeem, stx-earned: stx-reward, timestamp: stacks-block-height }
    )
    (var-set next-reward-id (+ reward-id u1))
    (as-contract (stx-transfer? stx-reward tx-sender tx-sender))
  )
)

(define-public (update-loyalty-settings (new-points-per-dollar uint) (new-bonus-threshold uint) (new-bonus-multiplier uint) (new-reward-rate uint))
  (begin
    (asserts! (is-eq tx-sender LOYALTY_OWNER) ERR_NOT_AUTHORIZED)
    (var-set points-per-dollar new-points-per-dollar)
    (var-set bonus-threshold new-bonus-threshold)
    (var-set bonus-multiplier new-bonus-multiplier)
    (var-set reward-rate new-reward-rate)
    (ok true)
  )
)
