(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INVALID_AMOUNT (err u101))
(define-constant ERR_INVALID_CURRENCY (err u102))
(define-constant ERR_TRANSFER_NOT_FOUND (err u103))
(define-constant ERR_TRANSFER_ALREADY_COMPLETED (err u104))
(define-constant ERR_INSUFFICIENT_BALANCE (err u105))

(define-data-var next-transfer-id uint u1)
(define-data-var base-fee uint u1000)
(define-data-var fee-rate uint u100)

(define-map exchange-rates
  { from-currency: (string-ascii 3), to-currency: (string-ascii 3) }
  { rate: uint, decimals: uint }
)

(define-map transfers
  { transfer-id: uint }
  {
    sender: principal,
    recipient: principal,
    amount: uint,
    from-currency: (string-ascii 3),
    to-currency: (string-ascii 3),
    status: (string-ascii 10),
    created-at: uint,
    completed-at: (optional uint),
    fees-paid: uint
  }
)

(define-map user-balances
  { user: principal, currency: (string-ascii 3) }
  { balance: uint }
)

(define-read-only (get-transfer (transfer-id uint))
  (map-get? transfers { transfer-id: transfer-id })
)

(define-read-only (get-user-balance (user principal) (currency (string-ascii 3)))
  (default-to { balance: u0 } 
    (map-get? user-balances { user: user, currency: currency }))
)

(define-read-only (get-exchange-rate (from-currency (string-ascii 3)) (to-currency (string-ascii 3)))
  (map-get? exchange-rates { from-currency: from-currency, to-currency: to-currency })
)

(define-read-only (calculate-fees (amount uint))
  (+ (var-get base-fee) (/ (* amount (var-get fee-rate)) u10000))
)

(define-read-only (calculate-converted-amount (amount uint) (from-currency (string-ascii 3)) (to-currency (string-ascii 3)))
  (if (is-eq from-currency to-currency)
    (ok amount)
    (match (get-exchange-rate from-currency to-currency)
      rate-info (ok (/ (* amount (get rate rate-info)) (pow u10 (get decimals rate-info))))
      (err ERR_INVALID_CURRENCY)
    )
  )
)

(define-public (set-exchange-rate (from-currency (string-ascii 3)) (to-currency (string-ascii 3)) (rate uint) (decimals uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (> rate u0) ERR_INVALID_AMOUNT)
    (ok (map-set exchange-rates 
      { from-currency: from-currency, to-currency: to-currency }
      { rate: rate, decimals: decimals }
    ))
  )
)

(define-public (update-fees (new-base-fee uint) (new-fee-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (var-set base-fee new-base-fee)
    (var-set fee-rate new-fee-rate)
    (ok true)
  )
)

(define-public (deposit (currency (string-ascii 3)) (amount uint))
  (begin
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (let (
      (current-balance (get balance (get-user-balance tx-sender currency)))
      (new-balance (+ current-balance amount))
    )
      (map-set user-balances 
        { user: tx-sender, currency: currency }
        { balance: new-balance }
      )
      (ok new-balance)
    )
  )
)

(define-public (withdraw (currency (string-ascii 3)) (amount uint))
  (begin
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (let (
      (current-balance (get balance (get-user-balance tx-sender currency)))
    )
      (asserts! (>= current-balance amount) ERR_INSUFFICIENT_BALANCE)
      (map-set user-balances 
        { user: tx-sender, currency: currency }
        { balance: (- current-balance amount) }
      )
      (ok (- current-balance amount))
    )
  )
)

(define-public (initiate-transfer (recipient principal) (amount uint) (from-currency (string-ascii 3)) (to-currency (string-ascii 3)))
  (let (
    (transfer-id (var-get next-transfer-id))
    (fees (calculate-fees amount))
    (total-amount (+ amount fees))
    (current-balance (get balance (get-user-balance tx-sender from-currency)))
  )
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (>= current-balance total-amount) ERR_INSUFFICIENT_BALANCE)
    (map-set user-balances 
      { user: tx-sender, currency: from-currency }
      { balance: (- current-balance total-amount) }
    )
    (map-set transfers 
      { transfer-id: transfer-id }
      {
        sender: tx-sender,
        recipient: recipient,
        amount: amount,
        from-currency: from-currency,
        to-currency: to-currency,
        status: "pending",
        created-at: stacks-block-height,
        completed-at: none,
        fees-paid: fees
      }
    )
    (var-set next-transfer-id (+ transfer-id u1))
    (ok transfer-id)
  )
)

(define-public (complete-transfer (transfer-id uint))
  (match (get-transfer transfer-id)
    transfer-info 
      (begin
        (asserts! (is-eq (get status transfer-info) "pending") ERR_TRANSFER_ALREADY_COMPLETED)
        (match (calculate-converted-amount (get amount transfer-info) (get from-currency transfer-info) (get to-currency transfer-info))
          converted-amount
            (let (
              (recipient-balance (get balance (get-user-balance (get recipient transfer-info) (get to-currency transfer-info))))
              (new-balance (+ recipient-balance converted-amount))
            )
              (map-set user-balances 
                { user: (get recipient transfer-info), currency: (get to-currency transfer-info) }
                { balance: new-balance }
              )
              (map-set transfers 
                { transfer-id: transfer-id }
                (merge transfer-info { status: "completed", completed-at: (some stacks-block-height) })
              )
              (ok converted-amount)
            )
          error-code error-code
        )
      )
    ERR_TRANSFER_NOT_FOUND
  )
)

(define-public (cancel-transfer (transfer-id uint))
  (match (get-transfer transfer-id)
    transfer-info 
      (begin
        (asserts! (is-eq tx-sender (get sender transfer-info)) ERR_NOT_AUTHORIZED)
        (asserts! (is-eq (get status transfer-info) "pending") ERR_TRANSFER_ALREADY_COMPLETED)
        (let (
          (refund-amount (+ (get amount transfer-info) (get fees-paid transfer-info)))
          (current-balance (get balance (get-user-balance tx-sender (get from-currency transfer-info))))
        )
          (map-set user-balances 
            { user: tx-sender, currency: (get from-currency transfer-info) }
            { balance: (+ current-balance refund-amount) }
          )
          (map-set transfers 
            { transfer-id: transfer-id }
            (merge transfer-info { status: "cancelled" })
          )
          (ok refund-amount)
        )
      )
    ERR_TRANSFER_NOT_FOUND
  )
)
