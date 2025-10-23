;; title: UpgradeChain
;; version: 1.0.0
;; summary: Network upgrade orchestration via decentralized consensus
;; description: A decentralized governance system for proposing, voting on, and executing network upgrades

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-proposal-expired (err u103))
(define-constant err-proposal-not-passed (err u104))
(define-constant err-already-executed (err u105))
(define-constant err-not-authorized (err u106))
(define-constant err-proposal-active (err u107))
(define-constant err-invalid-threshold (err u108))

;; Voting period in blocks (approximately 2 weeks at ~10 min/block)
(define-constant voting-period u2016)

;; data vars
(define-data-var proposal-counter uint u0)
(define-data-var quorum-threshold uint u50) ;; 50% quorum required
(define-data-var approval-threshold uint u66) ;; 66% approval required
(define-data-var total-voters uint u0)

;; data maps
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 256),
        description: (string-utf8 1024),
        upgrade-hash: (buff 32),
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool,
        cancelled: bool
    }
)

(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, weight: uint }
)

(define-map authorized-voters
    principal
    { authorized: bool, weight: uint }
)

;; public functions

;; Initialize or update a voter's authorization status
(define-public (authorize-voter (voter principal) (weight uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (let
            (
                (existing-voter (default-to { authorized: false, weight: u0 }
                    (map-get? authorized-voters voter)))
            )
            (if (not (get authorized existing-voter))
                (var-set total-voters (+ (var-get total-voters) u1))
                true
            )
            (ok (map-set authorized-voters voter { authorized: true, weight: weight }))
        )
    )
)

;; Revoke voter authorization
(define-public (revoke-voter (voter principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (let
            (
                (existing-voter (unwrap! (map-get? authorized-voters voter) err-not-found))
            )
            (asserts! (get authorized existing-voter) err-not-found)
            (var-set total-voters (- (var-get total-voters) u1))
            (ok (map-set authorized-voters voter { authorized: false, weight: u0 }))
        )
    )
)

;; Create a new upgrade proposal
(define-public (propose-upgrade
    (title (string-ascii 256))
    (description (string-utf8 1024))
    (upgrade-hash (buff 32)))
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
            (voter-info (unwrap! (map-get? authorized-voters tx-sender) err-not-authorized))
        )
        (asserts! (get authorized voter-info) err-not-authorized)
        (map-set proposals proposal-id
            {
                proposer: tx-sender,
                title: title,
                description: description,
                upgrade-hash: upgrade-hash,
                start-block: stacks-block-height,
                end-block: (+ stacks-block-height voting-period),
                votes-for: u0,
                votes-against: u0,
                executed: false,
                cancelled: false
            }
        )
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (voter-info (unwrap! (map-get? authorized-voters tx-sender) err-not-authorized))
            (vote-weight (get weight voter-info))
        )
        (asserts! (get authorized voter-info) err-not-authorized)
        (asserts! (<= stacks-block-height (get end-block proposal)) err-proposal-expired)
        (asserts! (not (get cancelled proposal)) err-proposal-not-passed)
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
            err-already-voted)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote: vote-for, weight: vote-weight }
        )

        ;; Update vote tallies
        (if vote-for
            (map-set proposals proposal-id
                (merge proposal { votes-for: (+ (get votes-for proposal) vote-weight) }))
            (map-set proposals proposal-id
                (merge proposal { votes-against: (+ (get votes-against proposal) vote-weight) }))
        )
        (ok true)
    )
)

;; Execute an approved upgrade
(define-public (execute-upgrade (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
        )
        (asserts! (> stacks-block-height (get end-block proposal)) err-proposal-active)
        (asserts! (not (get executed proposal)) err-already-executed)
        (asserts! (not (get cancelled proposal)) err-proposal-not-passed)
        (asserts! (has-reached-quorum proposal-id) err-proposal-not-passed)
        (asserts! (has-reached-approval proposal-id) err-proposal-not-passed)

        ;; Mark as executed
        (map-set proposals proposal-id (merge proposal { executed: true }))
        (ok true)
    )
)

;; Cancel a proposal (only by proposer before voting ends)
(define-public (cancel-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get proposer proposal)) err-not-authorized)
        (asserts! (<= stacks-block-height (get end-block proposal)) err-proposal-expired)
        (asserts! (not (get executed proposal)) err-already-executed)

        (ok (map-set proposals proposal-id (merge proposal { cancelled: true })))
    )
)

;; Update governance parameters (owner only)
(define-public (update-quorum-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-threshold u100) err-invalid-threshold)
        (ok (var-set quorum-threshold new-threshold))
    )
)

(define-public (update-approval-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-threshold u100) err-invalid-threshold)
        (ok (var-set approval-threshold new-threshold))
    )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (unwrap! (map-get? proposals proposal-id) err-not-found))
)

;; Get voter information
(define-read-only (get-voter-info (voter principal))
    (ok (unwrap! (map-get? authorized-voters voter) err-not-found))
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (unwrap! (map-get? votes { proposal-id: proposal-id, voter: voter }) err-not-found))
)

;; Check if proposal has reached quorum
(define-read-only (has-reached-quorum (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) false))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (total-weight (calculate-total-weight))
        )
        (if (is-eq total-weight u0)
            false
            (>= (* total-votes u100) (* total-weight (var-get quorum-threshold)))
        )
    )
)

;; Check if proposal has reached approval threshold
(define-read-only (has-reached-approval (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) false))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
        )
        (if (is-eq total-votes u0)
            false
            (>= (* (get votes-for proposal) u100) (* total-votes (var-get approval-threshold)))
        )
    )
)

;; Get current proposal counter
(define-read-only (get-proposal-count)
    (ok (var-get proposal-counter))
)

;; Get governance parameters
(define-read-only (get-governance-params)
    (ok {
        quorum-threshold: (var-get quorum-threshold),
        approval-threshold: (var-get approval-threshold),
        total-voters: (var-get total-voters),
        voting-period: voting-period
    })
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) false))
        )
        (and
            (<= stacks-block-height (get end-block proposal))
            (not (get cancelled proposal))
            (not (get executed proposal))
        )
    )
)

;; private functions

;; Calculate total voting weight (simplified - assumes we track this)
(define-private (calculate-total-weight)
    ;; In a real implementation, you'd sum all authorized voter weights
    ;; For simplicity, returning total-voters as proxy
    (var-get total-voters)
)
