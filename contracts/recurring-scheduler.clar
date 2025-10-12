(define-constant OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u300))
(define-constant ERR_SCHEDULE_NOT_FOUND (err u301))
(define-constant ERR_ALREADY_PAUSED (err u302))
(define-constant ERR_ALREADY_ACTIVE (err u303))
(define-constant ERR_NOT_DUE (err u304))
(define-constant ERR_INVALID_INTERVAL (err u305))

(define-data-var next-schedule-id uint u1)

(define-map recurring-schedules
  { schedule-id: uint }
  {
    owner: principal,
    recipient: principal,
    amount: uint,
    from-currency: (string-ascii 3),
    to-currency: (string-ascii 3),
    interval-blocks: uint,
    last-execution: uint,
    next-execution: uint,
    is-active: bool,
    total-executions: uint
  }
)

(define-read-only (get-schedule (schedule-id uint))
  (map-get? recurring-schedules { schedule-id: schedule-id })
)

(define-read-only (is-schedule-due (schedule-id uint))
  (match (get-schedule schedule-id)
    schedule-info 
      (ok (and 
        (get is-active schedule-info)
        (>= stacks-block-height (get next-execution schedule-info))
      ))
    ERR_SCHEDULE_NOT_FOUND
  )
)

(define-public (create-schedule (recipient principal) (amount uint) (from-currency (string-ascii 3)) (to-currency (string-ascii 3)) (interval-blocks uint))
  (let (
    (schedule-id (var-get next-schedule-id))
  )
    (asserts! (> interval-blocks u0) ERR_INVALID_INTERVAL)
    (map-set recurring-schedules
      { schedule-id: schedule-id }
      {
        owner: tx-sender,
        recipient: recipient,
        amount: amount,
        from-currency: from-currency,
        to-currency: to-currency,
        interval-blocks: interval-blocks,
        last-execution: u0,
        next-execution: (+ stacks-block-height interval-blocks),
        is-active: true,
        total-executions: u0
      }
    )
    (var-set next-schedule-id (+ schedule-id u1))
    (ok schedule-id)
  )
)

(define-public (pause-schedule (schedule-id uint))
  (match (get-schedule schedule-id)
    schedule-info
      (begin
        (asserts! (is-eq tx-sender (get owner schedule-info)) ERR_NOT_AUTHORIZED)
        (asserts! (get is-active schedule-info) ERR_ALREADY_PAUSED)
        (map-set recurring-schedules
          { schedule-id: schedule-id }
          (merge schedule-info { is-active: false })
        )
        (ok true)
      )
    ERR_SCHEDULE_NOT_FOUND
  )
)

(define-public (resume-schedule (schedule-id uint))
  (match (get-schedule schedule-id)
    schedule-info
      (begin
        (asserts! (is-eq tx-sender (get owner schedule-info)) ERR_NOT_AUTHORIZED)
        (asserts! (not (get is-active schedule-info)) ERR_ALREADY_ACTIVE)
        (map-set recurring-schedules
          { schedule-id: schedule-id }
          (merge schedule-info { is-active: true })
        )
        (ok true)
      )
    ERR_SCHEDULE_NOT_FOUND
  )
)
