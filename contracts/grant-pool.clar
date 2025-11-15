;; Research Grant Pool Contract
;; Holds allocated research funds and manages pool operations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-not-authorized (err u301))
(define-constant err-insufficient-funds (err u302))
(define-constant err-invalid-amount (err u303))
(define-constant err-pool-not-found (err u304))
(define-constant err-pool-exists (err u305))
(define-constant err-grant-not-found (err u306))
(define-constant err-pool-inactive (err u307))
(define-constant err-invalid-recipient (err u308))

;; Pool status constants
(define-constant status-active u1)
(define-constant status-paused u2)
(define-constant status-depleted u3)
(define-constant status-closed u4)

;; Data Variables
(define-data-var total-pools uint u0)
(define-data-var total-allocated uint u0)
(define-data-var total-disbursed uint u0)
(define-data-var emergency-pause bool false)

;; Data Maps

;; Grant pools registry
(define-map grant-pools
    uint ;; pool-id
    {
        name: (string-ascii 100),
        total-funds: uint,
        available-funds: uint,
        allocated-funds: uint,
        disbursed-funds: uint,
        created-by: principal,
        created-at: uint,
        status: uint,
        minimum-grant: uint,
        maximum-grant: uint
    }
)

;; Grant allocations tracking
(define-map grant-allocations
    {pool-id: uint, grant-id: uint}
    {
        recipient: principal,
        amount: uint,
        allocated-at: uint,
        disbursed: uint,
        is-active: bool,
        purpose: (string-ascii 200)
    }
)

;; Pool administrators
(define-map pool-administrators
    {pool-id: uint, admin: principal}
    {
        granted-at: uint,
        can-allocate: bool,
        can-disburse: bool,
        is-active: bool
    }
)

;; Disbursement history
(define-map disbursement-history
    uint ;; disbursement-id
    {
        pool-id: uint,
        grant-id: uint,
        recipient: principal,
        amount: uint,
        disbursed-at: uint,
        disbursed-by: principal,
        note: (optional (string-ascii 200))
    }
)

;; Pool statistics
(define-map pool-stats
    uint ;; pool-id
    {
        total-grants: uint,
        active-grants: uint,
        completed-grants: uint,
        total-recipients: uint,
        average-grant-size: uint
    }
)

;; Recipient tracking
(define-map recipients
    principal
    {
        total-received: uint,
        active-grants: uint,
        grants-completed: uint,
        first-grant-date: uint,
        last-grant-date: uint
    }
)

;; Read-only Functions

;; Check if caller is contract owner
(define-read-only (is-contract-owner)
    (is-eq tx-sender contract-owner)
)

;; Get pool information
(define-read-only (get-pool (pool-id uint))
    (map-get? grant-pools pool-id)
)

;; Get grant allocation details
(define-read-only (get-grant-allocation (pool-id uint) (grant-id uint))
    (map-get? grant-allocations {pool-id: pool-id, grant-id: grant-id})
)

;; Get pool administrator status
(define-read-only (get-admin-status (pool-id uint) (admin principal))
    (map-get? pool-administrators {pool-id: pool-id, admin: admin})
)

;; Get pool statistics
(define-read-only (get-pool-stats (pool-id uint))
    (map-get? pool-stats pool-id)
)

;; Get recipient information
(define-read-only (get-recipient-info (recipient principal))
    (map-get? recipients recipient)
)

;; Get disbursement details
(define-read-only (get-disbursement (disbursement-id uint))
    (map-get? disbursement-history disbursement-id)
)

;; Check if emergency pause is active
(define-read-only (is-emergency-pause-active)
    (ok (var-get emergency-pause))
)

;; Get total system statistics
(define-read-only (get-system-stats)
    (ok {
        total-pools: (var-get total-pools),
        total-allocated: (var-get total-allocated),
        total-disbursed: (var-get total-disbursed)
    })
)

;; Verify if admin can allocate funds
(define-read-only (can-admin-allocate (pool-id uint) (admin principal))
    (match (map-get? pool-administrators {pool-id: pool-id, admin: admin})
        admin-status (ok (and 
            (get can-allocate admin-status)
            (get is-active admin-status)
        ))
        (ok false)
    )
)

;; Public Functions

;; Initialize a new grant pool
(define-public (initialize-pool (name (string-ascii 100)) (initial-funds uint) (min-grant uint) (max-grant uint))
    (let
        (
            (pool-id (+ (var-get total-pools) u1))
        )
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (> initial-funds u0) err-invalid-amount)
        (asserts! (<= min-grant max-grant) err-invalid-amount)
        
        (map-set grant-pools pool-id {
            name: name,
            total-funds: initial-funds,
            available-funds: initial-funds,
            allocated-funds: u0,
            disbursed-funds: u0,
            created-by: tx-sender,
            created-at: stacks-block-height,
            status: status-active,
            minimum-grant: min-grant,
            maximum-grant: max-grant
        })
        
        (map-set pool-stats pool-id {
            total-grants: u0,
            active-grants: u0,
            completed-grants: u0,
            total-recipients: u0,
            average-grant-size: u0
        })
        
        (var-set total-pools pool-id)
        (ok pool-id)
    )
)

;; Deposit additional funds to pool
(define-public (deposit-funds (pool-id uint) (amount uint))
    (let
        (
            (pool (unwrap! (map-get? grant-pools pool-id) err-pool-not-found))
        )
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (is-eq (get status pool) status-active) err-pool-inactive)
        
        (map-set grant-pools pool-id (merge pool {
            total-funds: (+ (get total-funds pool) amount),
            available-funds: (+ (get available-funds pool) amount)
        }))
        (ok true)
    )
)

;; Allocate grant from pool
(define-public (allocate-grant (pool-id uint) (grant-id uint) (recipient principal) (amount uint) (purpose (string-ascii 200)))
    (let
        (
            (pool (unwrap! (map-get? grant-pools pool-id) err-pool-not-found))
            (stats (default-to {total-grants: u0, active-grants: u0, completed-grants: u0, total-recipients: u0, average-grant-size: u0}
                (map-get? pool-stats pool-id)))
        )
        (asserts! (not (var-get emergency-pause)) err-not-authorized)
        (asserts! (is-eq (get status pool) status-active) err-pool-inactive)
        (asserts! (>= (get available-funds pool) amount) err-insufficient-funds)
        (asserts! (>= amount (get minimum-grant pool)) err-invalid-amount)
        (asserts! (<= amount (get maximum-grant pool)) err-invalid-amount)
        
        ;; Update pool
        (map-set grant-pools pool-id (merge pool {
            available-funds: (- (get available-funds pool) amount),
            allocated-funds: (+ (get allocated-funds pool) amount)
        }))
        
        ;; Create allocation
        (map-set grant-allocations {pool-id: pool-id, grant-id: grant-id} {
            recipient: recipient,
            amount: amount,
            allocated-at: stacks-block-height,
            disbursed: u0,
            is-active: true,
            purpose: purpose
        })
        
        ;; Update statistics
        (map-set pool-stats pool-id {
            total-grants: (+ (get total-grants stats) u1),
            active-grants: (+ (get active-grants stats) u1),
            completed-grants: (get completed-grants stats),
            total-recipients: (+ (get total-recipients stats) u1),
            average-grant-size: (/ (+ (* (get average-grant-size stats) (get total-grants stats)) amount)
                (+ (get total-grants stats) u1))
        })
        
        ;; Update recipient
        (match (map-get? recipients recipient)
            rec-info (map-set recipients recipient {
                total-received: (+ (get total-received rec-info) amount),
                active-grants: (+ (get active-grants rec-info) u1),
                grants-completed: (get grants-completed rec-info),
                first-grant-date: (get first-grant-date rec-info),
                last-grant-date: stacks-block-height
            })
            (map-set recipients recipient {
                total-received: amount,
                active-grants: u1,
                grants-completed: u0,
                first-grant-date: stacks-block-height,
                last-grant-date: stacks-block-height
            })
        )
        
        (var-set total-allocated (+ (var-get total-allocated) amount))
        (ok true)
    )
)

;; Disburse funds to recipient
(define-public (disburse-funds (pool-id uint) (grant-id uint) (amount uint) (note (optional (string-ascii 200))))
    (let
        (
            (allocation (unwrap! (map-get? grant-allocations {pool-id: pool-id, grant-id: grant-id}) err-grant-not-found))
            (pool (unwrap! (map-get? grant-pools pool-id) err-pool-not-found))
            (disbursement-id (+ (var-get total-disbursed) u1))
        )
        (asserts! (not (var-get emergency-pause)) err-not-authorized)
        (asserts! (get is-active allocation) err-not-authorized)
        (asserts! (<= (+ (get disbursed allocation) amount) (get amount allocation)) err-invalid-amount)
        
        ;; Update allocation
        (map-set grant-allocations {pool-id: pool-id, grant-id: grant-id}
            (merge allocation {disbursed: (+ (get disbursed allocation) amount)})
        )
        
        ;; Update pool
        (map-set grant-pools pool-id (merge pool {
            disbursed-funds: (+ (get disbursed-funds pool) amount)
        }))
        
        ;; Record disbursement
        (map-set disbursement-history disbursement-id {
            pool-id: pool-id,
            grant-id: grant-id,
            recipient: (get recipient allocation),
            amount: amount,
            disbursed-at: stacks-block-height,
            disbursed-by: tx-sender,
            note: note
        })
        
        (var-set total-disbursed (+ (var-get total-disbursed) u1))
        (ok disbursement-id)
    )
)

;; Add pool administrator
(define-public (add-pool-admin (pool-id uint) (admin principal) (can-allocate bool) (can-disburse bool))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (is-some (map-get? grant-pools pool-id)) err-pool-not-found)
        
        (map-set pool-administrators {pool-id: pool-id, admin: admin} {
            granted-at: stacks-block-height,
            can-allocate: can-allocate,
            can-disburse: can-disburse,
            is-active: true
        })
        (ok true)
    )
)

;; Update pool status
(define-public (update-pool-status (pool-id uint) (new-status uint))
    (let
        (
            (pool (unwrap! (map-get? grant-pools pool-id) err-pool-not-found))
        )
        (asserts! (is-contract-owner) err-owner-only)
        (map-set grant-pools pool-id (merge pool {status: new-status}))
        (ok true)
    )
)

;; Toggle emergency pause
(define-public (toggle-emergency-pause)
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (var-set emergency-pause (not (var-get emergency-pause)))
        (ok (var-get emergency-pause))
    )
)

