;; Pollution Reporting System Smart Contract
;; A decentralized system for reporting and tracking pollution incidents

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_STATUS (err u103))
(define-constant ERR_INVALID_SEVERITY (err u104))
(define-constant ERR_INVALID_AMOUNT (err u105))
(define-constant ERR_INSUFFICIENT_STAKE (err u106))

;; Status constants
(define-constant STATUS_PENDING u1)
(define-constant STATUS_VERIFIED u2)
(define-constant STATUS_RESOLVED u3)
(define-constant STATUS_REJECTED u4)

;; Severity levels
(define-constant SEVERITY_LOW u1)
(define-constant SEVERITY_MEDIUM u2)
(define-constant SEVERITY_HIGH u3)
(define-constant SEVERITY_CRITICAL u4)

;; Data Variables
(define-data-var report-counter uint u0)
(define-data-var min-stake-amount uint u1000)
(define-data-var reward-pool uint u0)

;; Data Maps
(define-map pollution-reports
    uint
    {
        reporter: principal,
        location: (string-ascii 100),
        description: (string-utf8 500),
        pollution-type: (string-ascii 50),
        severity: uint,
        timestamp: uint,
        status: uint,
        verifier: (optional principal),
        stake-amount: uint
    }
)

(define-map reporter-reputation principal uint)
(define-map verifier-status principal bool)
(define-map report-votes uint (list 20 principal))
(define-map user-stakes principal uint)
(define-map reporter-reports principal (list 100 uint))

;; Read-only functions
(define-read-only (get-report (report-id uint))
    (ok (map-get? pollution-reports report-id))
)

(define-read-only (get-reporter-reputation (reporter principal))
    (ok (default-to u0 (map-get? reporter-reputation reporter)))
)

(define-read-only (is-verifier (user principal))
    (ok (default-to false (map-get? verifier-status user)))
)

(define-read-only (get-report-count)
    (ok (var-get report-counter))
)

(define-read-only (get-reward-pool)
    (ok (var-get reward-pool))
)

(define-read-only (get-user-stake (user principal))
    (ok (default-to u0 (map-get? user-stakes user)))
)

(define-read-only (get-min-stake)
    (ok (var-get min-stake-amount))
)

(define-read-only (get-reporter-reports (reporter principal))
    (ok (default-to (list) (map-get? reporter-reports reporter)))
)

;; Private functions
(define-private (is-valid-severity (severity uint))
    (and (>= severity SEVERITY_LOW) (<= severity SEVERITY_CRITICAL))
)

(define-private (is-valid-status (status uint))
    (and (>= status STATUS_PENDING) (<= status STATUS_REJECTED))
)

(define-private (add-report-to-reporter (reporter principal) (report-id uint))
    (let ((current-reports (default-to (list) (map-get? reporter-reports reporter))))
        (map-set reporter-reports reporter (unwrap-panic (as-max-len? (append current-reports report-id) u100)))
    )
)

;; Public functions
(define-public (submit-report 
    (location (string-ascii 100))
    (description (string-utf8 500))
    (pollution-type (string-ascii 50))
    (severity uint)
    (stake-amount uint))
    (let 
        (
            (report-id (+ (var-get report-counter) u1))
            (current-stake (default-to u0 (map-get? user-stakes tx-sender)))
        )
        (asserts! (is-valid-severity severity) ERR_INVALID_SEVERITY)
        (asserts! (>= stake-amount (var-get min-stake-amount)) ERR_INSUFFICIENT_STAKE)
        (asserts! (>= current-stake stake-amount) ERR_INSUFFICIENT_STAKE)
        
        (map-set pollution-reports report-id {
            reporter: tx-sender,
            location: location,
            description: description,
            pollution-type: pollution-type,
            severity: severity,
            timestamp: block-height,
            status: STATUS_PENDING,
            verifier: none,
            stake-amount: stake-amount
        })
        
        (map-set user-stakes tx-sender (- current-stake stake-amount))
        (var-set report-counter report-id)
        (add-report-to-reporter tx-sender report-id)
        (ok report-id)
    )
)

(define-public (deposit-stake (amount uint))
    (let ((current-stake (default-to u0 (map-get? user-stakes tx-sender))))
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set user-stakes tx-sender (+ current-stake amount))
        (ok true)
    )
)

(define-public (verify-report (report-id uint) (new-status uint))
    (let ((report (unwrap! (map-get? pollution-reports report-id) ERR_NOT_FOUND)))
        (asserts! (default-to false (map-get? verifier-status tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (is-valid-status new-status) ERR_INVALID_STATUS)
        (asserts! (is-eq (get status report) STATUS_PENDING) ERR_INVALID_STATUS)
        
        (map-set pollution-reports report-id (merge report {
            status: new-status,
            verifier: (some tx-sender)
        }))
        
        (if (is-eq new-status STATUS_VERIFIED)
            (begin
                (map-set reporter-reputation (get reporter report) 
                    (+ (default-to u0 (map-get? reporter-reputation (get reporter report))) u10))
                (var-set reward-pool (+ (var-get reward-pool) (get stake-amount report)))
                (ok true)
            )
            (begin
                (map-set user-stakes (get reporter report) 
                    (+ (default-to u0 (map-get? user-stakes (get reporter report))) (get stake-amount report)))
                (ok true)
            )
        )
    )
)

(define-public (resolve-report (report-id uint))
    (let ((report (unwrap! (map-get? pollution-reports report-id) ERR_NOT_FOUND)))
        (asserts! (default-to false (map-get? verifier-status tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status report) STATUS_VERIFIED) ERR_INVALID_STATUS)
        
        (map-set pollution-reports report-id (merge report { status: STATUS_RESOLVED }))
        
        (let ((reward (/ (get stake-amount report) u2)))
            (map-set user-stakes (get reporter report) 
                (+ (default-to u0 (map-get? user-stakes (get reporter report))) 
                   (+ (get stake-amount report) reward)))
            (var-set reward-pool (- (var-get reward-pool) reward))
        )
        (ok true)
    )
)

(define-public (add-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (map-set verifier-status verifier true)
        (ok true)
    )
)

(define-public (remove-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (map-set verifier-status verifier false)
        (ok true)
    )
)

(define-public (update-min-stake (new-amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> new-amount u0) ERR_INVALID_AMOUNT)
        (var-set min-stake-amount new-amount)
        (ok true)
    )
)

(define-public (withdraw-stake (amount uint))
    (let ((current-stake (default-to u0 (map-get? user-stakes tx-sender))))
        (asserts! (<= amount current-stake) ERR_INSUFFICIENT_STAKE)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (map-set user-stakes tx-sender (- current-stake amount))
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        (ok true)
    )
)

(define-public (emergency-withdraw)
    (let ((stake (default-to u0 (map-get? user-stakes tx-sender))))
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> stake u0) ERR_INVALID_AMOUNT)
        (map-set user-stakes tx-sender u0)
        (try! (as-contract (stx-transfer? stake tx-sender tx-sender)))
        (ok true)
    )
)

;; Initialize contract
(map-set verifier-status CONTRACT_OWNER true)