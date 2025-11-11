(define-constant RESOLVER_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u400))
(define-constant ERR_DISPUTE_NOT_FOUND (err u401))
(define-constant ERR_ALREADY_RESOLVED (err u402))
(define-constant ERR_TRANSFER_NOT_DISPUTED (err u403))
(define-constant ERR_INVALID_AMOUNT (err u404))

(define-data-var next-dispute-id uint u1)

(define-map disputes
  { dispute-id: uint }
  {
    transfer-id: uint,
    claimant: principal,
    respondent: principal,
    disputed-amount: uint,
    currency: (string-ascii 3),
    reason: (string-ascii 50),
    evidence-hash: (buff 32),
    status: (string-ascii 10),
    filed-at: uint,
    resolved-at: (optional uint),
    resolution: (optional (string-ascii 20))
  }
)

(define-map transfer-disputes
  { transfer-id: uint }
  { dispute-id: uint, is-frozen: bool }
)

(define-read-only (get-dispute (dispute-id uint))
  (map-get? disputes { dispute-id: dispute-id })
)

(define-read-only (is-transfer-disputed (transfer-id uint))
  (default-to { dispute-id: u0, is-frozen: false }
    (map-get? transfer-disputes { transfer-id: transfer-id }))
)

(define-public (file-dispute (transfer-id uint) (respondent principal) (amount uint) (currency (string-ascii 3)) (reason (string-ascii 50)) (evidence-hash (buff 32)))
  (let (
    (dispute-id (var-get next-dispute-id))
  )
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (map-set disputes
      { dispute-id: dispute-id }
      {
        transfer-id: transfer-id,
        claimant: tx-sender,
        respondent: respondent,
        disputed-amount: amount,
        currency: currency,
        reason: reason,
        evidence-hash: evidence-hash,
        status: "open",
        filed-at: stacks-block-height,
        resolved-at: none,
        resolution: none
      }
    )
    (map-set transfer-disputes
      { transfer-id: transfer-id }
      { dispute-id: dispute-id, is-frozen: true }
    )
    (var-set next-dispute-id (+ dispute-id u1))
    (ok dispute-id)
  )
)

(define-public (resolve-dispute (dispute-id uint) (winner (string-ascii 20)))
  (match (get-dispute dispute-id)
    dispute-info
      (begin
        (asserts! (is-eq tx-sender RESOLVER_OWNER) ERR_NOT_AUTHORIZED)
        (asserts! (is-eq (get status dispute-info) "open") ERR_ALREADY_RESOLVED)
        (map-set disputes
          { dispute-id: dispute-id }
          (merge dispute-info {
            status: "resolved",
            resolved-at: (some stacks-block-height),
            resolution: (some winner)
          })
        )
        (map-set transfer-disputes
          { transfer-id: (get transfer-id dispute-info) }
          { dispute-id: dispute-id, is-frozen: false }
        )
        (ok true)
      )
    ERR_DISPUTE_NOT_FOUND
  )
)
