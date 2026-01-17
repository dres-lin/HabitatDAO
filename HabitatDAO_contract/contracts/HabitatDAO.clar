;; title: HabitatDAO
;; version: 1.0.0
;; summary: Conservation governance platform for protected area designation
;; description: Enables stakeholder participation in habitat preservation decisions
;;              with expert oracle validation for protected area voting

;; ============================================
;; CONSTANTS
;; ============================================

;; Contract owner (deployer)
(define-constant CONTRACT_OWNER tx-sender)

;; Error codes
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_ALREADY_REGISTERED (err u101))
(define-constant ERR_NOT_REGISTERED (err u102))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u103))
(define-constant ERR_PROPOSAL_NOT_ACTIVE (err u104))
(define-constant ERR_ALREADY_VOTED (err u105))
(define-constant ERR_VOTING_ENDED (err u106))
(define-constant ERR_VOTING_NOT_ENDED (err u107))
(define-constant ERR_INVALID_PROPOSAL (err u108))
(define-constant ERR_NOT_ORACLE (err u109))
(define-constant ERR_ALREADY_VALIDATED (err u110))
(define-constant ERR_INSUFFICIENT_STAKE (err u111))
(define-constant ERR_PROPOSAL_ALREADY_FINALIZED (err u112))
(define-constant ERR_INVALID_INPUT (err u113))

;; Proposal status constants
(define-constant STATUS_PENDING u0)
(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_APPROVED u2)
(define-constant STATUS_REJECTED u3)
(define-constant STATUS_VALIDATED u4)

;; Voting parameters
(define-constant VOTING_PERIOD u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-constant MIN_STAKE_AMOUNT u1000000) ;; Minimum stake to participate (1 STX in microSTX)
(define-constant QUORUM_PERCENTAGE u30) ;; 30% quorum required
(define-constant APPROVAL_THRESHOLD u60) ;; 60% approval needed

;; ============================================
;; DATA VARIABLES
;; ============================================

;; Counter for proposal IDs
(define-data-var proposal-counter uint u0)

;; Total registered stakeholders
(define-data-var total-stakeholders uint u0)

;; Total staked amount across all stakeholders
(define-data-var total-staked uint u0)

;; ============================================
;; DATA MAPS
;; ============================================

;; Stakeholder registry with their stake amount and voting power
(define-map stakeholders
    principal
    {
        stake-amount: uint,
        registration-block: uint,
        is-active: bool
    }
)

;; Expert oracles who can validate proposals
(define-map oracles
    principal
    {
        name: (string-ascii 64),
        expertise: (string-ascii 128),
        is-active: bool,
        validations-count: uint
    }
)

;; Protected area proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 128),
        description: (string-ascii 512),
        area-name: (string-ascii 128),
        area-size-hectares: uint,
        conservation-type: (string-ascii 64),
        start-block: uint,
        end-block: uint,
        status: uint,
        votes-for: uint,
        votes-against: uint,
        total-voters: uint,
        oracle-validated: bool,
        validation-score: uint
    }
)

;; Track individual votes
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote: bool,
        vote-weight: uint,
        vote-block: uint
    }
)

;; Oracle validations for proposals
(define-map oracle-validations
    { proposal-id: uint, oracle: principal }
    {
        is-valid: bool,
        score: uint,
        comments: (string-ascii 256),
        validation-block: uint
    }
)

;; ============================================
;; PRIVATE FUNCTIONS
;; ============================================

;; Check if caller is contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT_OWNER)
)

;; Check if caller is registered stakeholder
(define-private (is-stakeholder (account principal))
    (match (map-get? stakeholders account)
        stakeholder (get is-active stakeholder)
        false
    )
)

;; Check if caller is registered oracle
(define-private (is-oracle (account principal))
    (match (map-get? oracles account)
        oracle (get is-active oracle)
        false
    )
)

;; Get stakeholder voting power based on stake
(define-private (get-voting-power (account principal))
    (match (map-get? stakeholders account)
        stakeholder (get stake-amount stakeholder)
        u0
    )
)

;; Check if voting period is active
(define-private (is-voting-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (is-eq (get status proposal) STATUS_ACTIVE)
            (<= stacks-block-height (get end-block proposal))
        )
        false
    )
)

;; ============================================
;; PUBLIC FUNCTIONS - Stakeholder Management
;; ============================================

;; Register as a stakeholder with stake
(define-public (register-stakeholder (stake uint))
    (begin
        ;; Check minimum stake
        (asserts! (>= stake MIN_STAKE_AMOUNT) ERR_INSUFFICIENT_STAKE)
        ;; Check not already registered
        (asserts! (is-none (map-get? stakeholders tx-sender)) ERR_ALREADY_REGISTERED)

        ;; Transfer stake to contract
        (try! (stx-transfer? stake tx-sender (as-contract tx-sender)))

        ;; Register stakeholder
        (map-set stakeholders tx-sender {
            stake-amount: stake,
            registration-block: stacks-block-height,
            is-active: true
        })

        ;; Update counters
        (var-set total-stakeholders (+ (var-get total-stakeholders) u1))
        (var-set total-staked (+ (var-get total-staked) stake))

        (ok true)
    )
)

;; Add additional stake
(define-public (add-stake (amount uint))
    (let (
        (stakeholder (unwrap! (map-get? stakeholders tx-sender) ERR_NOT_REGISTERED))
    )
        (asserts! (get is-active stakeholder) ERR_NOT_REGISTERED)

        ;; Transfer additional stake
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update stake amount
        (map-set stakeholders tx-sender (merge stakeholder {
            stake-amount: (+ (get stake-amount stakeholder) amount)
        }))

        ;; Update total staked
        (var-set total-staked (+ (var-get total-staked) amount))

        (ok true)
    )
)

;; Withdraw stake (deactivates stakeholder)
(define-public (withdraw-stake)
    (let (
        (stakeholder (unwrap! (map-get? stakeholders tx-sender) ERR_NOT_REGISTERED))
        (stake-amount (get stake-amount stakeholder))
    )
        (asserts! (get is-active stakeholder) ERR_NOT_REGISTERED)

        ;; Transfer stake back
        (try! (as-contract (stx-transfer? stake-amount tx-sender (as-contract tx-sender))))

        ;; Deactivate stakeholder
        (map-set stakeholders tx-sender (merge stakeholder {
            stake-amount: u0,
            is-active: false
        }))

        ;; Update counters
        (var-set total-stakeholders (- (var-get total-stakeholders) u1))
        (var-set total-staked (- (var-get total-staked) stake-amount))

        (ok stake-amount)
    )
)

;; ============================================
;; PUBLIC FUNCTIONS - Oracle Management
;; ============================================

;; Register an oracle (owner only)
(define-public (register-oracle (oracle-address principal) (name (string-ascii 64)) (expertise (string-ascii 128)))
    (begin
        (asserts! (is-contract-owner) ERR_NOT_AUTHORIZED)
        (asserts! (is-none (map-get? oracles oracle-address)) ERR_ALREADY_REGISTERED)

        (map-set oracles oracle-address {
            name: name,
            expertise: expertise,
            is-active: true,
            validations-count: u0
        })

        (ok true)
    )
)

;; Deactivate an oracle (owner only)
(define-public (deactivate-oracle (oracle-address principal))
    (let (
        (oracle (unwrap! (map-get? oracles oracle-address) ERR_NOT_REGISTERED))
    )
        (asserts! (is-contract-owner) ERR_NOT_AUTHORIZED)

        (map-set oracles oracle-address (merge oracle {
            is-active: false
        }))

        (ok true)
    )
)

;; ============================================
;; PUBLIC FUNCTIONS - Proposal Management
;; ============================================

;; Create a new protected area proposal
(define-public (create-proposal
    (title (string-ascii 128))
    (description (string-ascii 512))
    (area-name (string-ascii 128))
    (area-size-hectares uint)
    (conservation-type (string-ascii 64))
)
    (let (
        (proposal-id (+ (var-get proposal-counter) u1))
    )
        ;; Must be a registered stakeholder
        (asserts! (is-stakeholder tx-sender) ERR_NOT_REGISTERED)
        ;; Validate inputs
        (asserts! (> (len title) u0) ERR_INVALID_INPUT)
        (asserts! (> area-size-hectares u0) ERR_INVALID_INPUT)

        ;; Create proposal
        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            area-name: area-name,
            area-size-hectares: area-size-hectares,
            conservation-type: conservation-type,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height VOTING_PERIOD),
            status: STATUS_ACTIVE,
            votes-for: u0,
            votes-against: u0,
            total-voters: u0,
            oracle-validated: false,
            validation-score: u0
        })

        ;; Increment counter
        (var-set proposal-counter proposal-id)

        (ok proposal-id)
    )
)

;; ============================================
;; PUBLIC FUNCTIONS - Voting
;; ============================================

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-for bool))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
        (voter-power (get-voting-power tx-sender))
    )
        ;; Must be active stakeholder
        (asserts! (is-stakeholder tx-sender) ERR_NOT_REGISTERED)
        ;; Proposal must be active
        (asserts! (is-eq (get status proposal) STATUS_ACTIVE) ERR_PROPOSAL_NOT_ACTIVE)
        ;; Voting period must not have ended
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR_VOTING_ENDED)
        ;; Must not have already voted
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR_ALREADY_VOTED)

        ;; Record vote
        (map-set votes { proposal-id: proposal-id, voter: tx-sender } {
            vote: vote-for,
            vote-weight: voter-power,
            vote-block: stacks-block-height
        })

        ;; Update proposal vote counts
        (map-set proposals proposal-id (merge proposal {
            votes-for: (if vote-for
                (+ (get votes-for proposal) voter-power)
                (get votes-for proposal)),
            votes-against: (if vote-for
                (get votes-against proposal)
                (+ (get votes-against proposal) voter-power)),
            total-voters: (+ (get total-voters proposal) u1)
        }))

        (ok true)
    )
)

;; ============================================
;; PUBLIC FUNCTIONS - Oracle Validation
;; ============================================

;; Oracle validates a proposal
(define-public (validate-proposal (proposal-id uint) (is-valid bool) (score uint) (comments (string-ascii 256)))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
        (oracle (unwrap! (map-get? oracles tx-sender) ERR_NOT_ORACLE))
    )
        ;; Must be active oracle
        (asserts! (get is-active oracle) ERR_NOT_ORACLE)
        ;; Score must be 0-100
        (asserts! (<= score u100) ERR_INVALID_INPUT)
        ;; Must not have already validated
        (asserts! (is-none (map-get? oracle-validations { proposal-id: proposal-id, oracle: tx-sender })) ERR_ALREADY_VALIDATED)

        ;; Record validation
        (map-set oracle-validations { proposal-id: proposal-id, oracle: tx-sender } {
            is-valid: is-valid,
            score: score,
            comments: comments,
            validation-block: stacks-block-height
        })

        ;; Update oracle stats
        (map-set oracles tx-sender (merge oracle {
            validations-count: (+ (get validations-count oracle) u1)
        }))

        ;; Update proposal with validation
        (map-set proposals proposal-id (merge proposal {
            oracle-validated: true,
            validation-score: score
        }))

        (ok true)
    )
)

;; ============================================
;; PUBLIC FUNCTIONS - Proposal Finalization
;; ============================================

;; Finalize a proposal after voting ends
(define-public (finalize-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
        (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
        (current-total-staked (var-get total-staked))
        (quorum-met (>= (* total-votes u100) (* current-total-staked QUORUM_PERCENTAGE)))
        (approval-met (if (> total-votes u0)
            (>= (* (get votes-for proposal) u100) (* total-votes APPROVAL_THRESHOLD))
            false))
    )
        ;; Proposal must be active
        (asserts! (is-eq (get status proposal) STATUS_ACTIVE) ERR_PROPOSAL_ALREADY_FINALIZED)
        ;; Voting period must have ended
        (asserts! (> stacks-block-height (get end-block proposal)) ERR_VOTING_NOT_ENDED)

        ;; Determine outcome
        (if (and quorum-met approval-met)
            ;; If oracle validated, mark as validated, otherwise just approved
            (if (get oracle-validated proposal)
                (map-set proposals proposal-id (merge proposal { status: STATUS_VALIDATED }))
                (map-set proposals proposal-id (merge proposal { status: STATUS_APPROVED }))
            )
            ;; Not approved
            (map-set proposals proposal-id (merge proposal { status: STATUS_REJECTED }))
        )

        (ok true)
    )
)

;; ============================================
;; READ-ONLY FUNCTIONS
;; ============================================

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get stakeholder info
(define-read-only (get-stakeholder (account principal))
    (map-get? stakeholders account)
)

;; Get oracle info
(define-read-only (get-oracle (account principal))
    (map-get? oracles account)
)

;; Get vote info
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get oracle validation
(define-read-only (get-oracle-validation (proposal-id uint) (oracle principal))
    (map-get? oracle-validations { proposal-id: proposal-id, oracle: oracle })
)

;; Get total stakeholders count
(define-read-only (get-total-stakeholders)
    (var-get total-stakeholders)
)

;; Get total staked amount
(define-read-only (get-total-staked)
    (var-get total-staked)
)

;; Get current proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Check if account is a stakeholder
(define-read-only (check-is-stakeholder (account principal))
    (is-stakeholder account)
)

;; Check if account is an oracle
(define-read-only (check-is-oracle (account principal))
    (is-oracle account)
)

;; Get voting status for a proposal
(define-read-only (get-voting-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal {
            is-active: (is-eq (get status proposal) STATUS_ACTIVE),
            blocks-remaining: (if (> (get end-block proposal) stacks-block-height)
                (- (get end-block proposal) stacks-block-height)
                u0),
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            total-voters: (get total-voters proposal),
            quorum-percentage: QUORUM_PERCENTAGE,
            approval-threshold: APPROVAL_THRESHOLD
        }
        {
            is-active: false,
            blocks-remaining: u0,
            votes-for: u0,
            votes-against: u0,
            total-voters: u0,
            quorum-percentage: QUORUM_PERCENTAGE,
            approval-threshold: APPROVAL_THRESHOLD
        }
    )
)

;; Get contract configuration
(define-read-only (get-config)
    {
        voting-period: VOTING_PERIOD,
        min-stake-amount: MIN_STAKE_AMOUNT,
        quorum-percentage: QUORUM_PERCENTAGE,
        approval-threshold: APPROVAL_THRESHOLD
    }
)
