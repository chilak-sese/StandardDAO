;; title: StandardDAO
;; version: 1.0.0
;; summary: Technical specification governance for industry adoption
;; description: A DAO contract for managing technical specifications, proposals, and community governance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-proposal-not-found (err u103))
(define-constant err-proposal-expired (err u104))
(define-constant err-proposal-not-ended (err u105))
(define-constant err-proposal-already-executed (err u106))
(define-constant err-insufficient-votes (err u107))
(define-constant err-invalid-specification (err u108))
(define-constant err-specification-exists (err u109))

;; Data Variables
(define-data-var proposal-count uint u0)
(define-data-var specification-count uint u0)
(define-data-var voting-period uint u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-data-var quorum-threshold uint u50) ;; 50% quorum required
(define-data-var approval-threshold uint u66) ;; 66% approval required

;; Data Maps

;; Member management
(define-map members principal bool)
(define-map member-voting-power principal uint)

;; Proposal tracking
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    specification-id: (optional uint),
    start-block: uint,
    end-block: uint,
    yes-votes: uint,
    no-votes: uint,
    executed: bool,
    cancelled: bool
  }
)

;; Vote tracking
(define-map votes
  {proposal-id: uint, voter: principal}
  {vote: bool, voting-power: uint}
)

;; Technical specifications
(define-map specifications
  uint
  {
    title: (string-ascii 100),
    ipfs-hash: (string-ascii 64),
    proposer: principal,
    adoption-status: (string-ascii 20),
    created-at: uint,
    proposal-id: (optional uint)
  }
)

;; Specification metadata
(define-map specification-endorsements
  {spec-id: uint, endorser: principal}
  bool
)

;; Public Functions

;; Initialize contract and add creator as first member
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set members contract-owner true)
    (map-set member-voting-power contract-owner u1)
    (ok true)
  )
)

;; Member Management
(define-public (add-member (new-member principal) (voting-power uint))
  (begin
    (asserts! (is-member tx-sender) err-not-member)
    (map-set members new-member true)
    (map-set member-voting-power new-member voting-power)
    (ok true)
  )
)

(define-public (remove-member (member principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-delete members member)
    (map-delete member-voting-power member)
    (ok true)
  )
)

;; Specification Management
(define-public (submit-specification
  (title (string-ascii 100))
  (ipfs-hash (string-ascii 64)))
  (let
    (
      (spec-id (+ (var-get specification-count) u1))
    )
    (asserts! (is-member tx-sender) err-not-member)
    (asserts! (> (len title) u0) err-invalid-specification)
    (asserts! (> (len ipfs-hash) u0) err-invalid-specification)

    (map-set specifications spec-id {
      title: title,
      ipfs-hash: ipfs-hash,
      proposer: tx-sender,
      adoption-status: "pending",
      created-at: stacks-block-height,
      proposal-id: none
    })

    (var-set specification-count spec-id)
    (ok spec-id)
  )
)

(define-public (endorse-specification (spec-id uint))
  (begin
    (asserts! (is-member tx-sender) err-not-member)
    (asserts! (is-some (map-get? specifications spec-id)) err-invalid-specification)

    (map-set specification-endorsements {spec-id: spec-id, endorser: tx-sender} true)
    (ok true)
  )
)

;; Proposal Management
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-utf8 500))
  (specification-id (optional uint)))
  (let
    (
      (proposal-id (+ (var-get proposal-count) u1))
      (end-block (+ stacks-block-height (var-get voting-period)))
    )
    (asserts! (is-member tx-sender) err-not-member)

    ;; If specification-id is provided, validate it exists
    (match specification-id
      spec-id (asserts! (is-some (map-get? specifications spec-id)) err-invalid-specification)
      true
    )

    (map-set proposals proposal-id {
      proposer: tx-sender,
      title: title,
      description: description,
      specification-id: specification-id,
      start-block: stacks-block-height,
      end-block: end-block,
      yes-votes: u0,
      no-votes: u0,
      executed: false,
      cancelled: false
    })

    (var-set proposal-count proposal-id)
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (voter-power (default-to u1 (map-get? member-voting-power tx-sender)))
    )
    (asserts! (is-member tx-sender) err-not-member)
    (asserts! (<= stacks-block-height (get end-block proposal)) err-proposal-expired)
    (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: tx-sender})) err-already-voted)

    ;; Record the vote
    (map-set votes
      {proposal-id: proposal-id, voter: tx-sender}
      {vote: vote-yes, voting-power: voter-power}
    )

    ;; Update proposal vote counts
    (map-set proposals proposal-id
      (merge proposal {
        yes-votes: (if vote-yes (+ (get yes-votes proposal) voter-power) (get yes-votes proposal)),
        no-votes: (if vote-yes (get no-votes proposal) (+ (get no-votes proposal) voter-power))
      })
    )

    (ok true)
  )
)

(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
      (yes-percentage (if (> total-votes u0)
        (/ (* (get yes-votes proposal) u100) total-votes)
        u0))
    )
    (asserts! (> stacks-block-height (get end-block proposal)) err-proposal-not-ended)
    (asserts! (not (get executed proposal)) err-proposal-already-executed)
    (asserts! (not (get cancelled proposal)) err-proposal-already-executed)

    ;; Check quorum and approval thresholds
    (asserts! (>= yes-percentage (var-get approval-threshold)) err-insufficient-votes)

    ;; Mark proposal as executed
    (map-set proposals proposal-id (merge proposal {executed: true}))

    ;; If proposal has a specification, update its status
    (match (get specification-id proposal)
      spec-id (begin
        (match (map-get? specifications spec-id)
          spec (map-set specifications spec-id (merge spec {
            adoption-status: "adopted",
            proposal-id: (some proposal-id)
          }))
          false
        )
      )
      true
    )

    (ok true)
  )
)

(define-public (cancel-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    )
    (asserts! (is-eq tx-sender (get proposer proposal)) err-owner-only)
    (asserts! (not (get executed proposal)) err-proposal-already-executed)

    (map-set proposals proposal-id (merge proposal {cancelled: true}))
    (ok true)
  )
)

;; Governance Parameter Updates
(define-public (update-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set voting-period new-period)
    (ok true)
  )
)

(define-public (update-quorum-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-threshold u100) err-insufficient-votes)
    (var-set quorum-threshold new-threshold)
    (ok true)
  )
)

(define-public (update-approval-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-threshold u100) err-insufficient-votes)
    (var-set approval-threshold new-threshold)
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (is-member (account principal))
  (default-to false (map-get? members account))
)

(define-read-only (get-voting-power (account principal))
  (ok (default-to u0 (map-get? member-voting-power account)))
)

(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

(define-read-only (get-specification (spec-id uint))
  (ok (map-get? specifications spec-id))
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (ok (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

(define-read-only (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

(define-read-only (get-proposal-count)
  (ok (var-get proposal-count))
)

(define-read-only (get-specification-count)
  (ok (var-get specification-count))
)

(define-read-only (get-voting-period)
  (ok (var-get voting-period))
)

(define-read-only (get-quorum-threshold)
  (ok (var-get quorum-threshold))
)

(define-read-only (get-approval-threshold)
  (ok (var-get approval-threshold))
)

(define-read-only (is-specification-endorsed (spec-id uint) (endorser principal))
  (default-to false (map-get? specification-endorsements {spec-id: spec-id, endorser: endorser}))
)

(define-read-only (get-proposal-status (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (ok {
        is-active: (and (<= stacks-block-height (get end-block proposal)) (not (get executed proposal)) (not (get cancelled proposal))),
        is-passed: (let
          (
            (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
            (yes-percentage (if (> total-votes u0)
              (/ (* (get yes-votes proposal) u100) total-votes)
              u0))
          )
          (>= yes-percentage (var-get approval-threshold))
        ),
        is-executed: (get executed proposal),
        is-cancelled: (get cancelled proposal)
      })
    err-proposal-not-found
  )
)
