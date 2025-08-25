;; Payment Processor Contract
;; Handles payroll calculations, tax documentation, and payments

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-PAYMENT-NOT-FOUND (err u401))
(define-constant ERR-INSUFFICIENT-FUNDS (err u402))
(define-constant ERR-INVALID-AMOUNT (err u403))
(define-constant ERR-PAYMENT-ALREADY-PROCESSED (err u404))

;; Data Variables
(define-data-var next-payment-id uint u1)
(define-data-var contract-balance uint u0)

;; Data Maps
(define-map payment-records
  { payment-id: uint }
  {
    worker-id: uint,
    shift-id: uint,
    gross-amount: uint,
    tax-withheld: uint,
    net-amount: uint,
    bonus-amount: uint,
    payment-date: uint,
    status: (string-ascii 20),
    processed-by: principal
  }
)

(define-map worker-earnings
  { worker-id: uint }
  {
    total-gross: uint,
    total-net: uint,
    total-tax: uint,
    total-bonus: uint,
    payment-count: uint,
    last-payment: uint
  }
)

(define-map tax-documents
  { worker-id: uint, year: uint }
  {
    total-earnings: uint,
    total-tax-withheld: uint,
    total-bonus: uint,
    document-generated: bool,
    generation-date: uint
  }
)

(define-map pending-payments
  { worker-id: uint }
  { payment-ids: (list 100 uint) }
)

;; Public Functions

;; Process payment for completed shift
(define-public (process-payment (worker-id uint) (shift-id uint) (hours-worked uint) (hourly-rate uint) (bonus-amount uint))
  (let
    (
      (payment-id (var-get next-payment-id))
      (gross-amount (* hours-worked hourly-rate))
      (tax-rate u20) ;; 20% tax rate
      (tax-amount (/ (* gross-amount tax-rate) u100))
      (net-amount (- (+ gross-amount bonus-amount) tax-amount))
      (current-earnings (default-to
        { total-gross: u0, total-net: u0, total-tax: u0, total-bonus: u0, payment-count: u0, last-payment: u0 }
        (map-get? worker-earnings { worker-id: worker-id })
      ))
      (current-pending (default-to { payment-ids: (list) } (map-get? pending-payments { worker-id: worker-id })))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> gross-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= (var-get contract-balance) net-amount) ERR-INSUFFICIENT-FUNDS)

    ;; Create payment record
    (map-set payment-records
      { payment-id: payment-id }
      {
        worker-id: worker-id,
        shift-id: shift-id,
        gross-amount: gross-amount,
        tax-withheld: tax-amount,
        net-amount: net-amount,
        bonus-amount: bonus-amount,
        payment-date: block-height,
        status: "processed",
        processed-by: tx-sender
      }
    )

    ;; Update worker earnings
    (map-set worker-earnings
      { worker-id: worker-id }
      {
        total-gross: (+ (get total-gross current-earnings) gross-amount),
        total-net: (+ (get total-net current-earnings) net-amount),
        total-tax: (+ (get total-tax current-earnings) tax-amount),
        total-bonus: (+ (get total-bonus current-earnings) bonus-amount),
        payment-count: (+ (get payment-count current-earnings) u1),
        last-payment: block-height
      }
    )

    ;; Add to pending payments
    (map-set pending-payments
      { worker-id: worker-id }
      { payment-ids: (unwrap! (as-max-len? (append (get payment-ids current-pending) payment-id) u100) ERR-INVALID-AMOUNT) }
    )

    ;; Update contract balance
    (var-set contract-balance (- (var-get contract-balance) net-amount))
    (var-set next-payment-id (+ payment-id u1))
    (ok payment-id)
  )
)

;; Add funds to contract
(define-public (add-funds (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)

    (var-set contract-balance (+ (var-get contract-balance) amount))
    (ok true)
  )
)

;; Generate tax document
(define-public (generate-tax-document (worker-id uint) (year uint))
  (let
    (
      (earnings (unwrap! (map-get? worker-earnings { worker-id: worker-id }) ERR-PAYMENT-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set tax-documents
      { worker-id: worker-id, year: year }
      {
        total-earnings: (get total-gross earnings),
        total-tax-withheld: (get total-tax earnings),
        total-bonus: (get total-bonus earnings),
        document-generated: true,
        generation-date: block-height
      }
    )
    (ok true)
  )
)

;; Process bonus payment
(define-public (process-bonus (worker-id uint) (bonus-amount uint) (reason (string-ascii 200)))
  (let
    (
      (payment-id (var-get next-payment-id))
      (tax-rate u20)
      (tax-amount (/ (* bonus-amount tax-rate) u100))
      (net-amount (- bonus-amount tax-amount))
      (current-earnings (default-to
        { total-gross: u0, total-net: u0, total-tax: u0, total-bonus: u0, payment-count: u0, last-payment: u0 }
        (map-get? worker-earnings { worker-id: worker-id })
      ))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> bonus-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= (var-get contract-balance) net-amount) ERR-INSUFFICIENT-FUNDS)

    ;; Create bonus payment record
    (map-set payment-records
      { payment-id: payment-id }
      {
        worker-id: worker-id,
        shift-id: u0, ;; No shift ID for bonus
        gross-amount: u0,
        tax-withheld: tax-amount,
        net-amount: net-amount,
        bonus-amount: bonus-amount,
        payment-date: block-height,
        status: "processed",
        processed-by: tx-sender
      }
    )

    ;; Update worker earnings
    (map-set worker-earnings
      { worker-id: worker-id }
      (merge current-earnings {
        total-bonus: (+ (get total-bonus current-earnings) bonus-amount),
        total-tax: (+ (get total-tax current-earnings) tax-amount),
        total-net: (+ (get total-net current-earnings) net-amount),
        payment-count: (+ (get payment-count current-earnings) u1),
        last-payment: block-height
      })
    )

    (var-set contract-balance (- (var-get contract-balance) net-amount))
    (var-set next-payment-id (+ payment-id u1))
    (ok payment-id)
  )
)

;; Read-only Functions

;; Get payment record
(define-read-only (get-payment (payment-id uint))
  (map-get? payment-records { payment-id: payment-id })
)

;; Get worker earnings
(define-read-only (get-worker-earnings (worker-id uint))
  (map-get? worker-earnings { worker-id: worker-id })
)

;; Get tax document
(define-read-only (get-tax-document (worker-id uint) (year uint))
  (map-get? tax-documents { worker-id: worker-id, year: year })
)

;; Get pending payments
(define-read-only (get-pending-payments (worker-id uint))
  (map-get? pending-payments { worker-id: worker-id })
)

;; Get contract balance
(define-read-only (get-contract-balance)
  (var-get contract-balance)
)

;; Calculate total payment for shift
(define-read-only (calculate-shift-payment (hours-worked uint) (hourly-rate uint) (bonus-amount uint))
  (let
    (
      (gross-amount (* hours-worked hourly-rate))
      (tax-rate u20)
      (tax-amount (/ (* gross-amount tax-rate) u100))
      (net-amount (- (+ gross-amount bonus-amount) tax-amount))
    )
    {
      gross: gross-amount,
      tax: tax-amount,
      bonus: bonus-amount,
      net: net-amount
    }
  )
)
