;; title: EventProduction
;; version: 1.0.0
;; summary: Multi-signature wallet for event planning requiring organizer and venue approval
;; description: A smart contract that manages event funds with dual approval from organizer and venue

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-INITIALIZED (err u101))
(define-constant ERR-NOT-INITIALIZED (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-TRANSACTION-NOT-FOUND (err u105))
(define-constant ERR-ALREADY-APPROVED (err u106))
(define-constant ERR-NOT-ENOUGH-APPROVALS (err u107))
(define-constant ERR-ALREADY-EXECUTED (err u108))
(define-constant ERR-TRANSFER-FAILED (err u109))

;; Data variables
(define-data-var contract-owner principal tx-sender)
(define-data-var organizer principal tx-sender)
(define-data-var venue principal tx-sender)
(define-data-var initialized bool false)
(define-data-var transaction-nonce uint u0)

;; Data maps
;; Store transaction details
(define-map transactions
    uint
    {
        recipient: principal,
        amount: uint,
        description: (string-ascii 256),
        organizer-approved: bool,
        venue-approved: bool,
        executed: bool,
        created-by: principal,
        created-at: uint
    }
)

;; Public functions

;; Initialize the contract with organizer and venue addresses
(define-public (initialize (organizer-address principal) (venue-address principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (not (var-get initialized)) ERR-ALREADY-INITIALIZED)
        (var-set organizer organizer-address)
        (var-set venue venue-address)
        (var-set initialized true)
        (ok true)
    )
)

;; Deposit funds into the contract
(define-public (deposit (amount uint))
    (begin
        (asserts! (var-get initialized) ERR-NOT-INITIALIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (ok amount)
    )
)

;; Propose a new transaction
(define-public (propose-transaction (recipient principal) (amount uint) (description (string-ascii 256)))
    (let
        (
            (tx-id (var-get transaction-nonce))
            (sender tx-sender)
        )
        (asserts! (var-get initialized) ERR-NOT-INITIALIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (or (is-eq sender (var-get organizer)) (is-eq sender (var-get venue))) ERR-NOT-AUTHORIZED)

        ;; Auto-approve for the proposer
        (map-set transactions tx-id {
            recipient: recipient,
            amount: amount,
            description: description,
            organizer-approved: (is-eq sender (var-get organizer)),
            venue-approved: (is-eq sender (var-get venue)),
            executed: false,
            created-by: sender,
            created-at: block-height
        })

        (var-set transaction-nonce (+ tx-id u1))
        (ok tx-id)
    )
)

;; Approve a transaction
(define-public (approve-transaction (tx-id uint))
    (let
        (
            (tx (unwrap! (map-get? transactions tx-id) ERR-TRANSACTION-NOT-FOUND))
            (sender tx-sender)
        )
        (asserts! (var-get initialized) ERR-NOT-INITIALIZED)
        (asserts! (not (get executed tx)) ERR-ALREADY-EXECUTED)
        (asserts! (or (is-eq sender (var-get organizer)) (is-eq sender (var-get venue))) ERR-NOT-AUTHORIZED)

        ;; Check if already approved and update accordingly
        (if (is-eq sender (var-get organizer))
            (begin
                (asserts! (not (get organizer-approved tx)) ERR-ALREADY-APPROVED)
                (map-set transactions tx-id (merge tx { organizer-approved: true }))
                (ok true)
            )
            (begin
                (asserts! (not (get venue-approved tx)) ERR-ALREADY-APPROVED)
                (map-set transactions tx-id (merge tx { venue-approved: true }))
                (ok true)
            )
        )
    )
)

;; Execute a transaction after both parties have approved
(define-public (execute-transaction (tx-id uint))
    (let
        (
            (tx (unwrap! (map-get? transactions tx-id) ERR-TRANSACTION-NOT-FOUND))
            (contract-balance (stx-get-balance (as-contract tx-sender)))
        )
        (asserts! (var-get initialized) ERR-NOT-INITIALIZED)
        (asserts! (not (get executed tx)) ERR-ALREADY-EXECUTED)
        (asserts! (get organizer-approved tx) ERR-NOT-ENOUGH-APPROVALS)
        (asserts! (get venue-approved tx) ERR-NOT-ENOUGH-APPROVALS)
        (asserts! (>= contract-balance (get amount tx)) ERR-INSUFFICIENT-BALANCE)

        ;; Transfer funds
        (try! (as-contract (stx-transfer? (get amount tx) tx-sender (get recipient tx))))

        ;; Mark as executed
        (map-set transactions tx-id (merge tx { executed: true }))
        (ok true)
    )
)

;; Read only functions

;; Get contract balance
(define-read-only (get-balance)
    (ok (stx-get-balance (as-contract tx-sender)))
)

;; Get organizer address
(define-read-only (get-organizer)
    (ok (var-get organizer))
)

;; Get venue address
(define-read-only (get-venue)
    (ok (var-get venue))
)

;; Get transaction details
(define-read-only (get-transaction (tx-id uint))
    (ok (map-get? transactions tx-id))
)

;; Get current transaction nonce
(define-read-only (get-transaction-nonce)
    (ok (var-get transaction-nonce))
)

;; Check if contract is initialized
(define-read-only (is-initialized)
    (ok (var-get initialized))
)

;; Check if a transaction is fully approved
(define-read-only (is-transaction-approved (tx-id uint))
    (match (map-get? transactions tx-id)
        tx (ok (and (get organizer-approved tx) (get venue-approved tx)))
        (ok false)
    )
)

;; Get transaction approval status
(define-read-only (get-approval-status (tx-id uint))
    (match (map-get? transactions tx-id)
        tx (ok {
            organizer-approved: (get organizer-approved tx),
            venue-approved: (get venue-approved tx),
            executed: (get executed tx)
        })
        ERR-TRANSACTION-NOT-FOUND
    )
)
