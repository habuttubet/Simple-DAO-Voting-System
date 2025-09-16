(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-proposal-ended (err u103))
(define-constant err-proposal-not-ended (err u104))
(define-constant err-insufficient-tokens (err u105))
(define-constant err-proposal-not-active (err u106))
(define-constant err-invalid-proposal (err u107))
(define-constant err-quorum-not-met (err u108))

(define-data-var proposal-counter uint u0)
(define-data-var min-proposal-threshold uint u1000)
(define-data-var voting-period uint u1440)
(define-data-var quorum-percentage uint u2500)
(define-data-var total-token-supply uint u10000)

(define-map proposals uint {
    id: uint,
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposer: principal,
    start-block: uint,
    end-block: uint,
    yes-votes: uint,
    no-votes: uint,
    total-tokens-voted: uint,
    executed: bool,
    passed: bool
})

(define-map votes { proposal-id: uint, voter: principal } {
    vote: bool,
    tokens: uint,
    stacks-block-height: uint
})

(define-map token-balances principal uint)

(define-map members principal {
    joined-at: uint,
    is-active: bool,
    total-votes-cast: uint
})

(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-token-balance (account principal))
    (default-to u0 (map-get? token-balances account))
)

(define-read-only (get-member (account principal))
    (map-get? members account)
)

(define-read-only (get-proposal-counter)
    (var-get proposal-counter)
)

(define-read-only (get-voting-period)
    (var-get voting-period)
)

(define-read-only (get-min-proposal-threshold)
    (var-get min-proposal-threshold)
)

(define-read-only (get-quorum-percentage)
    (var-get quorum-percentage)
)

(define-read-only (get-total-token-supply)
    (var-get total-token-supply)
)

(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and 
            (>= stacks-block-height (get start-block proposal))
            (< stacks-block-height (get end-block proposal))
            (not (get executed proposal))
        )
        false
    )
)

(define-read-only (has-voted (proposal-id uint) (voter principal))
    (is-some (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (calculate-quorum-threshold)
    (/ (* (var-get total-token-supply) (var-get quorum-percentage)) u10000)
)

(define-read-only (is-quorum-met (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (>= (get total-tokens-voted proposal) (calculate-quorum-threshold))
        false
    )
)

(define-read-only (get-proposal-results (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (some {
            yes-votes: (get yes-votes proposal),
            no-votes: (get no-votes proposal),
            total-tokens: (get total-tokens-voted proposal),
            passed: (get passed proposal),
            executed: (get executed proposal)
        })
        none
    )
)

(define-public (join-dao)
    (let ((caller tx-sender))
        (ok (map-set members caller {
            joined-at: stacks-block-height,
            is-active: true,
            total-votes-cast: u0
        }))
    )
)

(define-public (mint-tokens (recipient principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set total-token-supply (+ (var-get total-token-supply) amount))
        (ok (map-set token-balances recipient 
            (+ (get-token-balance recipient) amount)
        ))
    )
)

(define-public (transfer-tokens (recipient principal) (amount uint))
    (let ((sender-balance (get-token-balance tx-sender)))
        (asserts! (>= sender-balance amount) err-insufficient-tokens)
        (map-set token-balances tx-sender (- sender-balance amount))
        (ok (map-set token-balances recipient 
            (+ (get-token-balance recipient) amount)
        ))
    )
)

(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)))
    (let (
        (proposal-id (+ (var-get proposal-counter) u1))
        (proposer-balance (get-token-balance tx-sender))
        (end-block (+ stacks-block-height (var-get voting-period)))
    )
        (asserts! (>= proposer-balance (var-get min-proposal-threshold)) err-insufficient-tokens)
        (map-set proposals proposal-id {
            id: proposal-id,
            title: title,
            description: description,
            proposer: tx-sender,
            start-block: stacks-block-height,
            end-block: end-block,
            yes-votes: u0,
            no-votes: u0,
            total-tokens-voted: u0,
            executed: false,
            passed: false
        })
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

(define-public (vote (proposal-id uint) (support bool))
    (let (
        (voter tx-sender)
        (voter-balance (get-token-balance voter))
        (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
    )
        (asserts! (> voter-balance u0) err-insufficient-tokens)
        (asserts! (is-proposal-active proposal-id) err-proposal-not-active)
        (asserts! (not (has-voted proposal-id voter)) err-already-voted)
        
        (map-set votes { proposal-id: proposal-id, voter: voter } {
            vote: support,
            tokens: voter-balance,
            stacks-block-height: stacks-block-height
        })
        
        (map-set proposals proposal-id (merge proposal {
            yes-votes: (if support 
                (+ (get yes-votes proposal) voter-balance)
                (get yes-votes proposal)
            ),
            no-votes: (if support 
                (get no-votes proposal)
                (+ (get no-votes proposal) voter-balance)
            ),
            total-tokens-voted: (+ (get total-tokens-voted proposal) voter-balance)
        }))
        
        (match (map-get? members voter)
            member (map-set members voter (merge member {
                total-votes-cast: (+ (get total-votes-cast member) u1)
            }))
            (map-set members voter {
                joined-at: stacks-block-height,
                is-active: true,
                total-votes-cast: u1
            })
        )
        
        (ok true)
    )
)

(define-public (execute-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        (total-yes (get yes-votes proposal))
        (total-no (get no-votes proposal))
        (quorum-met (is-quorum-met proposal-id))
        (proposal-passed (and quorum-met (> total-yes total-no)))
    )
        (asserts! (>= stacks-block-height (get end-block proposal)) err-proposal-not-ended)
        (asserts! (not (get executed proposal)) err-proposal-ended)
        (asserts! quorum-met err-quorum-not-met)
        
        (map-set proposals proposal-id (merge proposal {
            executed: true,
            passed: proposal-passed
        }))
        
        (ok proposal-passed)
    )
)

(define-public (delegate-tokens (delegate principal) (amount uint))
    (let ((delegator-balance (get-token-balance tx-sender)))
        (asserts! (>= delegator-balance amount) err-insufficient-tokens)
        (map-set token-balances tx-sender (- delegator-balance amount))
        (ok (map-set token-balances delegate 
            (+ (get-token-balance delegate) amount)
        ))
    )
)

(define-public (set-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set voting-period new-period))
    )
)

(define-public (set-min-proposal-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set min-proposal-threshold new-threshold))
    )
)

(define-public (set-quorum-percentage (new-quorum uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set quorum-percentage new-quorum))
    )
)

(define-read-only (get-proposal-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (let (
            (current-block stacks-block-height)
            (start-block (get start-block proposal))
            (end-block (get end-block proposal))
            (executed (get executed proposal))
        )
            (if executed
                "executed"
                (if (< current-block start-block)
                    "pending"
                    (if (< current-block end-block)
                        "active"
                        "ended"
                    )
                )
            )
        )
        "not-found"
    )
)

(define-read-only (get-voting-power (account principal))
    (get-token-balance account)
)

(define-read-only (get-total-supply)
    (fold + (map get-token-balance (list 
        contract-owner
    )) u0)
)

(define-read-only (calculate-proposal-result (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (let (
            (yes-votes (get yes-votes proposal))
            (no-votes (get no-votes proposal))
            (total-voted (get total-tokens-voted proposal))
            (quorum-threshold (calculate-quorum-threshold))
            (quorum-met (is-quorum-met proposal-id))
        )
            (some {
                yes-percentage: (if (> total-voted u0) 
                    (/ (* yes-votes u100) total-voted) 
                    u0
                ),
                no-percentage: (if (> total-voted u0) 
                    (/ (* no-votes u100) total-voted) 
                    u0
                ),
                total-participation: total-voted,
                quorum-threshold: quorum-threshold,
                quorum-met: quorum-met,
                result: (and quorum-met (> yes-votes no-votes))
            })
        )
        none
    )
)

(define-public (emergency-pause (proposal-id uint))
    (let ((proposal (unwrap! (map-get? proposals proposal-id) err-not-found)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set proposals proposal-id (merge proposal {
            end-block: stacks-block-height,
            executed: true,
            passed: false
        })))
    )
)

(define-read-only (get-voter-history (voter principal))
    (map-get? members voter)
)

(begin
    (map-set token-balances contract-owner u10000)
    (map-set members contract-owner {
        joined-at: stacks-block-height,
        is-active: true,
        total-votes-cast: u0
    })
)
