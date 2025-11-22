;; title: PartnerChoice
;; version: 1.0.0
;; summary: Blockchain platform enabling takeover bid coordination and strategic partnership approvals
;; description: Implements time-locked voting and competing proposal mechanisms for partnership decisions

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-proposal-expired (err u103))
(define-constant err-proposal-not-expired (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-invalid-proposal (err u106))
(define-constant err-insufficient-approval (err u107))
(define-constant err-proposal-not-active (err u108))
(define-constant err-invalid-duration (err u109))
(define-constant err-unauthorized (err u110))

;; Minimum voting period in blocks (approximately 1 day at 10 min blocks)
(define-constant min-voting-period u144)
;; Maximum voting period in blocks (approximately 30 days)
(define-constant max-voting-period u4320)

;; data vars
(define-data-var proposal-counter uint u0)

;; data maps

;; Proposal structure for partnership/takeover bids
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposal-type: (string-ascii 20), ;; "partnership" or "takeover"
        target-entity: (string-ascii 100),
        offer-amount: uint,
        created-at: uint,
        voting-end-block: uint,
        votes-for: uint,
        votes-against: uint,
        total-voters: uint,
        executed: bool,
        approved: bool,
        active: bool
    }
)

;; Track individual votes
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, voting-power: uint }
)

;; Authorized voters and their voting power
(define-map authorized-voters
    principal
    { voting-power: uint, authorized: bool }
)

;; Competing proposals tracking (for same target entity)
(define-map competing-proposals
    (string-ascii 100) ;; target-entity
    (list 10 uint) ;; list of proposal-ids
)

;; Track proposal stakeholders
(define-map proposal-stakeholders
    { proposal-id: uint, stakeholder: principal }
    { stake-amount: uint, supported: bool }
)

;; public functions

;; Initialize voter authorization (only contract owner)
(define-public (authorize-voter (voter principal) (voting-power uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-voters
            voter
            { voting-power: voting-power, authorized: true }
        ))
    )
)

;; Revoke voter authorization
(define-public (revoke-voter (voter principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-voters
            voter
            { voting-power: u0, authorized: false }
        ))
    )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (proposal-type (string-ascii 20))
    (target-entity (string-ascii 100))
    (offer-amount uint)
    (voting-duration uint))
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
            (voting-end (+ stacks-block-height voting-duration))
            (voter-info (get-voter-info tx-sender))
        )
        ;; Validate inputs
        (asserts! (get authorized voter-info) err-unauthorized)
        (asserts! (and (>= voting-duration min-voting-period)
                       (<= voting-duration max-voting-period))
                  err-invalid-duration)

        ;; Create proposal
        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            proposal-type: proposal-type,
            target-entity: target-entity,
            offer-amount: offer-amount,
            created-at: stacks-block-height,
            voting-end-block: voting-end,
            votes-for: u0,
            votes-against: u0,
            total-voters: u0,
            executed: false,
            approved: false,
            active: true
        })

        ;; Track competing proposals
        (add-competing-proposal target-entity proposal-id)

        ;; Increment counter
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (voter-info (get-voter-info tx-sender))
            (voting-power (get voting-power voter-info))
        )
        ;; Validations
        (asserts! (get authorized voter-info) err-unauthorized)
        (asserts! (get active proposal) err-proposal-not-active)
        (asserts! (<= stacks-block-height (get voting-end-block proposal)) err-proposal-expired)
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
                  err-already-voted)

        ;; Record vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote: vote-for, voting-power: voting-power }
        )

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if vote-for
                              (+ (get votes-for proposal) voting-power)
                              (get votes-for proposal)),
                votes-against: (if vote-for
                                  (get votes-against proposal)
                                  (+ (get votes-against proposal) voting-power)),
                total-voters: (+ (get total-voters proposal) u1)
            })
        )

        (ok true)
    )
)

;; Execute proposal after voting period ends
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        ;; Validations
        (asserts! (get active proposal) err-proposal-not-active)
        (asserts! (> stacks-block-height (get voting-end-block proposal)) err-proposal-not-expired)
        (asserts! (not (get executed proposal)) err-already-exists)

        ;; Determine if proposal is approved (simple majority)
        (let
            (
                (is-approved (> (get votes-for proposal) (get votes-against proposal)))
            )
            ;; Update proposal status
            (map-set proposals proposal-id
                (merge proposal {
                    executed: true,
                    approved: is-approved,
                    active: false
                })
            )

            (ok { executed: true, approved: is-approved })
        )
    )
)

;; Cancel an active proposal (only proposer or contract owner)
(define-public (cancel-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        (asserts! (or (is-eq tx-sender (get proposer proposal))
                     (is-eq tx-sender contract-owner))
                  err-unauthorized)
        (asserts! (get active proposal) err-proposal-not-active)

        (ok (map-set proposals proposal-id
            (merge proposal { active: false })
        ))
    )
)

;; Add stakeholder support to a proposal
(define-public (add-stakeholder-support
    (proposal-id uint)
    (stake-amount uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        (asserts! (get active proposal) err-proposal-not-active)
        (asserts! (<= stacks-block-height (get voting-end-block proposal)) err-proposal-expired)

        (ok (map-set proposal-stakeholders
            { proposal-id: proposal-id, stakeholder: tx-sender }
            { stake-amount: stake-amount, supported: true }
        ))
    )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get voter information
(define-read-only (get-voter-info (voter principal))
    (default-to
        { voting-power: u0, authorized: false }
        (map-get? authorized-voters voter)
    )
)

;; Check if user has voted on a proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
    (is-some (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get vote details for a specific voter
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get proposal status
(define-read-only (get-proposal-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok {
            active: (get active proposal),
            executed: (get executed proposal),
            approved: (get approved proposal),
            voting-ended: (> stacks-block-height (get voting-end-block proposal)),
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            total-voters: (get total-voters proposal)
        })
        err-not-found
    )
)

;; Get current proposal counter
(define-read-only (get-proposal-count)
    (ok (var-get proposal-counter))
)

;; Check if proposal voting period is active
(define-read-only (is-voting-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok (and
            (get active proposal)
            (<= stacks-block-height (get voting-end-block proposal))
        ))
        err-not-found
    )
)

;; Get competing proposals for a target entity
(define-read-only (get-competing-proposals (target-entity (string-ascii 100)))
    (ok (default-to (list) (map-get? competing-proposals target-entity)))
)

;; Get stakeholder support information
(define-read-only (get-stakeholder-support (proposal-id uint) (stakeholder principal))
    (ok (map-get? proposal-stakeholders
        { proposal-id: proposal-id, stakeholder: stakeholder }
    ))
)

;; Check if voter is authorized
(define-read-only (is-authorized-voter (voter principal))
    (get authorized (get-voter-info voter))
)

;; private functions

;; Add proposal to competing proposals list
(define-private (add-competing-proposal (target-entity (string-ascii 100)) (proposal-id uint))
    (let
        (
            (current-list (default-to (list) (map-get? competing-proposals target-entity)))
        )
        (map-set competing-proposals
            target-entity
            (unwrap! (as-max-len? (append current-list proposal-id) u10) false)
        )
    )
)
