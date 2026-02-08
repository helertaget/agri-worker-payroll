;; Agricultural Worker Payroll System
;; A smart contract for managing automated wage payments to agricultural workers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-worker-inactive (err u105))
(define-constant err-invalid-hours (err u106))
(define-constant err-payment-failed (err u107))
(define-constant err-contract-paused (err u108))
(define-constant err-invalid-frequency (err u109))
(define-constant err-no-payment-due (err u110))

;; Payment frequency constants
(define-constant frequency-daily u1)
(define-constant frequency-weekly u7)

;; Data Variables
(define-data-var total-workers uint u0)
(define-data-var total-wages-paid uint u0)
(define-data-var payment-frequency uint frequency-weekly)
(define-data-var contract-paused bool false)
(define-data-var next-payment-id uint u1)
(define-data-var next-work-record-id uint u1)

;; Data Maps
(define-map workers
    principal
    {
        worker-id: uint,
        hourly-wage: uint,
        total-hours-worked: uint,
        total-earnings: uint,
        unpaid-hours: uint,
        is-active: bool,
        registration-date: uint,
        last-payment-date: uint
    }
)

(define-map work-records
    uint
    {
        worker: principal,
        hours: uint,
        date: uint,
        is-paid: bool
    }
)

(define-map payment-history
    uint
    {
        worker: principal,
        amount: uint,
        hours-paid: uint,
        payment-date: uint,
        period-start: uint,
        period-end: uint
    }
)

(define-map worker-payment-history
    { worker: principal, payment-id: uint }
    bool
)

(define-map worker-work-records
    { worker: principal, record-id: uint }
    bool
)

;; Private Functions

(define-private (is-contract-owner)
    (is-eq tx-sender contract-owner)
)

(define-private (is-worker-registered (worker principal))
    (is-some (map-get? workers worker))
)

(define-private (is-worker-active (worker principal))
    (match (map-get? workers worker)
        worker-data (get is-active worker-data)
        false
    )
)

(define-private (calculate-wages (hours uint) (hourly-wage uint))
    (* hours hourly-wage)
)

(define-private (get-current-block-height)
    stacks-block-height
)

;; Read-Only Functions

(define-read-only (get-worker-info (worker principal))
    (ok (map-get? workers worker))
)

(define-read-only (get-work-record (record-id uint))
    (ok (map-get? work-records record-id))
)

(define-read-only (get-payment-record (payment-id uint))
    (ok (map-get? payment-history payment-id))
)

(define-read-only (get-total-workers)
    (ok (var-get total-workers))
)

(define-read-only (get-total-wages-paid)
    (ok (var-get total-wages-paid))
)

(define-read-only (get-payment-frequency)
    (ok (var-get payment-frequency))
)

(define-read-only (is-contract-paused)
    (ok (var-get contract-paused))
)

(define-read-only (get-unpaid-hours (worker principal))
    (match (map-get? workers worker)
        worker-data (ok (get unpaid-hours worker-data))
        err-not-found
    )
)

(define-read-only (calculate-payment-due (worker principal))
    (match (map-get? workers worker)
        worker-data 
        (let
            (
                (unpaid-hours (get unpaid-hours worker-data))
                (hourly-wage (get hourly-wage worker-data))
            )
            (ok (calculate-wages unpaid-hours hourly-wage))
        )
        err-not-found
    )
)

(define-read-only (get-worker-total-earnings (worker principal))
    (match (map-get? workers worker)
        worker-data (ok (get total-earnings worker-data))
        err-not-found
    )
)

(define-read-only (get-worker-total-hours (worker principal))
    (match (map-get? workers worker)
        worker-data (ok (get total-hours-worked worker-data))
        err-not-found
    )
)

(define-read-only (get-last-payment-date (worker principal))
    (match (map-get? workers worker)
        worker-data (ok (get last-payment-date worker-data))
        err-not-found
    )
)

(define-read-only (check-payment-eligibility (worker principal))
    (if (and 
            (is-worker-registered worker)
            (is-worker-active worker)
        )
        (match (map-get? workers worker)
            worker-data 
            (ok (> (get unpaid-hours worker-data) u0))
            err-not-found
        )
        (ok false)
    )
)

;; Public Functions

(define-public (register-worker (worker principal) (hourly-wage uint))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (not (var-get contract-paused)) err-contract-paused)
        (asserts! (not (is-worker-registered worker)) err-already-exists)
        (asserts! (> hourly-wage u0) err-invalid-amount)
        
        (let
            (
                (worker-id (+ (var-get total-workers) u1))
                (current-height (get-current-block-height))
            )
            (map-set workers worker {
                worker-id: worker-id,
                hourly-wage: hourly-wage,
                total-hours-worked: u0,
                total-earnings: u0,
                unpaid-hours: u0,
                is-active: true,
                registration-date: current-height,
                last-payment-date: u0
            })
            (var-set total-workers worker-id)
            (ok worker-id)
        )
    )
)

(define-public (update-hourly-wage (worker principal) (new-wage uint))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (not (var-get contract-paused)) err-contract-paused)
        (asserts! (is-worker-registered worker) err-not-found)
        (asserts! (> new-wage u0) err-invalid-amount)
        
        (match (map-get? workers worker)
            worker-data
            (begin
                (map-set workers worker (merge worker-data { hourly-wage: new-wage }))
                (ok true)
            )
            err-not-found
        )
    )
)

(define-public (deactivate-worker (worker principal))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (is-worker-registered worker) err-not-found)
        
        (match (map-get? workers worker)
            worker-data
            (begin
                (map-set workers worker (merge worker-data { is-active: false }))
                (ok true)
            )
            err-not-found
        )
    )
)

(define-public (activate-worker (worker principal))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (is-worker-registered worker) err-not-found)
        
        (match (map-get? workers worker)
            worker-data
            (begin
                (map-set workers worker (merge worker-data { is-active: true }))
                (ok true)
            )
            err-not-found
        )
    )
)

(define-public (record-work-hours (worker principal) (hours uint))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (not (var-get contract-paused)) err-contract-paused)
        (asserts! (is-worker-registered worker) err-not-found)
        (asserts! (is-worker-active worker) err-worker-inactive)
        (asserts! (> hours u0) err-invalid-hours)
        
        (let
            (
                (record-id (var-get next-work-record-id))
                (current-height (get-current-block-height))
            )
            (match (map-get? workers worker)
                worker-data
                (let
                    (
                        (new-total-hours (+ (get total-hours-worked worker-data) hours))
                        (new-unpaid-hours (+ (get unpaid-hours worker-data) hours))
                    )
                    (map-set work-records record-id {
                        worker: worker,
                        hours: hours,
                        date: current-height,
                        is-paid: false
                    })
                    (map-set worker-work-records { worker: worker, record-id: record-id } true)
                    (map-set workers worker (merge worker-data {
                        total-hours-worked: new-total-hours,
                        unpaid-hours: new-unpaid-hours
                    }))
                    (var-set next-work-record-id (+ record-id u1))
                    (ok record-id)
                )
                err-not-found
            )
        )
    )
)

(define-public (process-payment (worker principal))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (not (var-get contract-paused)) err-contract-paused)
        (asserts! (is-worker-registered worker) err-not-found)
        (asserts! (is-worker-active worker) err-worker-inactive)
        
        (match (map-get? workers worker)
            worker-data
            (let
                (
                    (unpaid-hours (get unpaid-hours worker-data))
                    (hourly-wage (get hourly-wage worker-data))
                    (payment-amount (calculate-wages unpaid-hours hourly-wage))
                    (payment-id (var-get next-payment-id))
                    (current-height (get-current-block-height))
                    (last-payment (get last-payment-date worker-data))
                )
                (asserts! (> unpaid-hours u0) err-no-payment-due)
                (asserts! (> payment-amount u0) err-invalid-amount)
                
                (match (stx-transfer? payment-amount tx-sender worker)
                    success
                    (let
                        (
                            (new-total-earnings (+ (get total-earnings worker-data) payment-amount))
                            (new-total-paid (+ (var-get total-wages-paid) payment-amount))
                        )
                        (map-set payment-history payment-id {
                            worker: worker,
                            amount: payment-amount,
                            hours-paid: unpaid-hours,
                            payment-date: current-height,
                            period-start: last-payment,
                            period-end: current-height
                        })
                        (map-set worker-payment-history { worker: worker, payment-id: payment-id } true)
                        (map-set workers worker (merge worker-data {
                            total-earnings: new-total-earnings,
                            unpaid-hours: u0,
                            last-payment-date: current-height
                        }))
                        (var-set total-wages-paid new-total-paid)
                        (var-set next-payment-id (+ payment-id u1))
                        (ok payment-id)
                    )
                    error err-payment-failed
                )
            )
            err-not-found
        )
    )
)

(define-public (set-payment-frequency (frequency uint))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (or (is-eq frequency frequency-daily) (is-eq frequency frequency-weekly)) err-invalid-frequency)
        
        (var-set payment-frequency frequency)
        (ok true)
    )
)

(define-public (pause-contract)
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (var-set contract-paused true)
        (ok true)
    )
)

(define-public (resume-contract)
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (var-set contract-paused false)
        (ok true)
    )
)

(define-public (batch-record-hours (workers-hours (list 50 { worker: principal, hours: uint })))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (not (var-get contract-paused)) err-contract-paused)
        
        (ok (map process-single-record workers-hours))
    )
)

(define-private (process-single-record (entry { worker: principal, hours: uint }))
    (match (record-work-hours (get worker entry) (get hours entry))
        success true
        error false
    )
)

(define-public (batch-process-payments (worker-list (list 50 principal)))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (not (var-get contract-paused)) err-contract-paused)
        
        (ok (map process-single-payment worker-list))
    )
)

(define-private (process-single-payment (worker principal))
    (match (process-payment worker)
        success true
        error false
    )
)

;; title: agri-payroll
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

