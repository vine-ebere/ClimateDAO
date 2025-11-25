;; title: ClimateDAO
;; version: 1.0.0
;; summary: Environmental organizations reward carbon offset methodology proposals
;; description: A DAO contract that allows environmental organizations to submit,
;; vote on, and reward carbon offset methodology proposals that get adopted by coalitions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-proposal-closed (err u105))
(define-constant err-insufficient-votes (err u106))
(define-constant err-already-rewarded (err u107))
(define-constant err-not-approved (err u108))

;; Data Variables
(define-data-var proposal-counter uint u0)
(define-data-var min-votes-for-approval uint u3)

;; Data Maps

;; Environmental organization registry
(define-map organizations
    principal
    {
        name: (string-ascii 100),
        is-active: bool,
        joined-at: uint
    }
)

;; Methodology proposals
(define-map proposals
    uint ;; proposal-id
    {
        proposer: principal,
        title: (string-ascii 200),
        description: (string-utf8 500),
        methodology-hash: (buff 32), ;; IPFS or similar hash
        votes-for: uint,
        votes-against: uint,
        is-approved: bool,
        is-rewarded: bool,
        submitted-at: uint,
        closed-at: (optional uint)
    }
)

;; Track votes by organization per proposal
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool } ;; true = for, false = against
)

;; Track rewards for approved proposals
(define-map rewards
    uint ;; proposal-id
    { amount: uint, claimed: bool }
)

;; Public Functions

;; Register an environmental organization
(define-public (register-organization (name (string-ascii 100)))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? organizations caller)) err-already-exists)
        (ok (map-set organizations caller {
            name: name,
            is-active: true,
            joined-at: stacks-block-height
        }))
    )
)

;; Deactivate an organization (only owner)
(define-public (deactivate-organization (org principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (match (map-get? organizations org)
            org-data (ok (map-set organizations org
                (merge org-data { is-active: false })))
            err-not-found
        )
    )
)

;; Submit a carbon offset methodology proposal
(define-public (submit-proposal
    (title (string-ascii 200))
    (description (string-utf8 500))
    (methodology-hash (buff 32)))
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
            (caller tx-sender)
        )
        ;; Check if caller is a registered and active organization
        (match (map-get? organizations caller)
            org-data (begin
                (asserts! (get is-active org-data) err-unauthorized)
                (map-set proposals proposal-id {
                    proposer: caller,
                    title: title,
                    description: description,
                    methodology-hash: methodology-hash,
                    votes-for: u0,
                    votes-against: u0,
                    is-approved: false,
                    is-rewarded: false,
                    submitted-at: stacks-block-height,
                    closed-at: none
                })
                (var-set proposal-counter proposal-id)
                (ok proposal-id)
            )
            err-unauthorized
        )
    )
)

;; Vote on a proposal (only registered organizations)
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (vote-key { proposal-id: proposal-id, voter: caller })
        )
        ;; Verify voter is active organization
        (match (map-get? organizations caller)
            org-data (begin
                (asserts! (get is-active org-data) err-unauthorized)

                ;; Verify proposal exists and is open
                (match (map-get? proposals proposal-id)
                    proposal (begin
                        (asserts! (is-none (get closed-at proposal)) err-proposal-closed)
                        (asserts! (is-none (map-get? votes vote-key)) err-already-voted)

                        ;; Record vote
                        (map-set votes vote-key { vote: vote-for })

                        ;; Update vote counts
                        (if vote-for
                            (map-set proposals proposal-id
                                (merge proposal { votes-for: (+ (get votes-for proposal) u1) }))
                            (map-set proposals proposal-id
                                (merge proposal { votes-against: (+ (get votes-against proposal) u1) }))
                        )
                        (ok true)
                    )
                    err-not-found
                )
            )
            err-unauthorized
        )
    )
)

;; Close voting and determine if proposal is approved
(define-public (close-proposal (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (begin
            ;; Only proposer or contract owner can close
            (asserts! (or (is-eq tx-sender (get proposer proposal))
                         (is-eq tx-sender contract-owner))
                     err-unauthorized)
            (asserts! (is-none (get closed-at proposal)) err-proposal-closed)

            ;; Check if minimum votes reached
            (asserts! (>= (get votes-for proposal) (var-get min-votes-for-approval))
                     err-insufficient-votes)

            ;; Approve if votes-for > votes-against
            (let
                (
                    (is-approved (> (get votes-for proposal) (get votes-against proposal)))
                )
                (map-set proposals proposal-id (merge proposal {
                    closed-at: (some stacks-block-height),
                    is-approved: is-approved
                }))
                (ok is-approved)
            )
        )
        err-not-found
    )
)

;; Set reward for an approved proposal (contract owner only)
(define-public (set-reward (proposal-id uint) (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (match (map-get? proposals proposal-id)
            proposal (begin
                (asserts! (get is-approved proposal) err-not-approved)
                (asserts! (not (get is-rewarded proposal)) err-already-rewarded)

                (map-set rewards proposal-id { amount: amount, claimed: false })
                (ok true)
            )
            err-not-found
        )
    )
)

;; Claim reward for approved proposal (proposer only)
(define-public (claim-reward (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (begin
            (asserts! (is-eq tx-sender (get proposer proposal)) err-unauthorized)
            (asserts! (get is-approved proposal) err-not-approved)

            (match (map-get? rewards proposal-id)
                reward (begin
                    (asserts! (not (get claimed reward)) err-already-rewarded)

                    ;; Mark as rewarded and claimed
                    (map-set proposals proposal-id
                        (merge proposal { is-rewarded: true }))
                    (map-set rewards proposal-id
                        (merge reward { claimed: true }))

                    ;; Transfer STX reward (using stx-transfer)
                    (try! (stx-transfer? (get amount reward) (as-contract tx-sender) tx-sender))
                    (ok (get amount reward))
                )
                err-not-found
            )
        )
        err-not-found
    )
)

;; Fund the contract (anyone can contribute)
(define-public (fund-contract (amount uint))
    (stx-transfer? amount tx-sender (as-contract tx-sender))
)

;; Update minimum votes required (owner only)
(define-public (set-min-votes (new-min uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set min-votes-for-approval new-min))
    )
)

;; Read-Only Functions

;; Get organization details
(define-read-only (get-organization (org principal))
    (map-get? organizations org)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Check if an organization has voted on a proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
    (is-some (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get reward details
(define-read-only (get-reward (proposal-id uint))
    (map-get? rewards proposal-id)
)

;; Get current proposal counter
(define-read-only (get-proposal-count)
    (ok (var-get proposal-counter))
)

;; Get minimum votes required for approval
(define-read-only (get-min-votes)
    (ok (var-get min-votes-for-approval))
)

;; Get contract balance
(define-read-only (get-contract-balance)
    (ok (stx-get-balance (as-contract tx-sender)))
)
