;; TourDAO - Blockchain DAO for Tourism
;; A decentralized platform for tokenized group travel experiences

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-INVALID-AMOUNT (err u102))
(define-constant ERR-TRIP-FULL (err u103))
(define-constant ERR-TRIP-INACTIVE (err u104))
(define-constant ERR-ALREADY-PARTICIPANT (err u105))
(define-constant ERR-NOT-PARTICIPANT (err u106))
(define-constant ERR-INSUFFICIENT-FUNDS (err u107))
(define-constant ERR-VOTING-CLOSED (err u108))
(define-constant ERR-ALREADY-VOTED (err u109))
(define-constant ERR-TRIP-NOT-CANCELLED (err u110))
(define-constant ERR-REFUND-FAILED (err u111))
(define-constant ERR-INVALID-DURATION (err u112))
(define-constant ERR-INVALID-PARTICIPANTS (err u113))

;; Trip status constants
(define-constant TRIP-STATUS-ACTIVE u1)
(define-constant TRIP-STATUS-CANCELLED u2)
(define-constant TRIP-STATUS-COMPLETED u3)
(define-constant TRIP-STATUS-VOTING u4)

;; Vote type constants
(define-constant VOTE-TYPE-DESTINATION u1)
(define-constant VOTE-TYPE-DATE u2)
(define-constant VOTE-TYPE-CANCEL u3)

;; Data Variables
(define-data-var next-trip-id uint u1)
(define-data-var next-proposal-id uint u1)
(define-data-var contract-paused bool false)
(define-data-var block-counter uint u0)

;; Data Maps
(define-map trips
  { trip-id: uint }
  {
    creator: principal,
    destination: (string-ascii 100),
    duration: uint,
    max-participants: uint,
    min-contribution: uint,
    total-funds: uint,
    participant-count: uint,
    status: uint,
    voting-deadline: uint,
    created-at: uint
  }
)

(define-map trip-participants
  { trip-id: uint, participant: principal }
  {
    contribution: uint,
    tokens: uint,
    joined-at: uint,
    reputation-score: uint
  }
)

(define-map proposals
  { proposal-id: uint }
  {
    trip-id: uint,
    proposer: principal,
    proposal-type: uint,
    description: (string-ascii 200),
    votes-for: uint,
    votes-against: uint,
    voting-deadline: uint,
    executed: bool,
    created-at: uint
  }
)

(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  {
    vote: bool,
    voting-power: uint,
    voted-at: uint
  }
)

(define-map user-reputation
  { user: principal }
  {
    total-trips: uint,
    successful-trips: uint,
    total-contributions: uint,
    reputation-score: uint
  }
)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-contract-paused)
  (var-get contract-paused)
)

(define-private (calculate-tokens (contribution uint) (min-contribution uint))
  (/ (* contribution u1000) min-contribution)
)

(define-private (calculate-voting-power (tokens uint) (total-tokens uint))
  (if (> total-tokens u0)
    (/ (* tokens u100) total-tokens)
    u0
  )
)

(define-private (update-user-reputation (user principal) (contribution uint))
  (let (
    (current-rep (default-to
      { total-trips: u0, successful-trips: u0, total-contributions: u0, reputation-score: u0 }
      (map-get? user-reputation { user: user })
    ))
  )
    (map-set user-reputation
      { user: user }
      {
        total-trips: (+ (get total-trips current-rep) u1),
        successful-trips: (get successful-trips current-rep),
        total-contributions: (+ (get total-contributions current-rep) contribution),
        reputation-score: (+ (get reputation-score current-rep) u1)
      }
    )
  )
)

(define-private (transfer-refund (recipient principal) (amount uint))
  (if (> amount u0)
    (as-contract (stx-transfer? amount tx-sender recipient))
    (ok true)
  )
)

;; Public Functions

(define-public (create-trip 
  (destination (string-ascii 100))
  (duration uint) 
  (max-participants uint)
  (min-contribution uint)
  (voting-deadline uint)
)
  (let (
    (trip-id (var-get next-trip-id))
    (current-block (begin (var-set block-counter (+ (var-get block-counter) u1)) (var-get block-counter)))
  )
    (asserts! (not (is-contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (> duration u0) ERR-INVALID-DURATION)
    (asserts! (and (> max-participants u1) (<= max-participants u50)) ERR-INVALID-PARTICIPANTS)
    (asserts! (> min-contribution u0) ERR-INVALID-AMOUNT)
    (asserts! (> voting-deadline current-block) ERR-VOTING-CLOSED)
    
    (map-set trips
      { trip-id: trip-id }
      {
        creator: tx-sender,
        destination: destination,
        duration: duration,
        max-participants: max-participants,
        min-contribution: min-contribution,
        total-funds: u0,
        participant-count: u0,
        status: TRIP-STATUS-ACTIVE,
        voting-deadline: voting-deadline,
        created-at: current-block
      }
    )
    
    (var-set next-trip-id (+ trip-id u1))
    (update-user-reputation tx-sender u0)
    (ok trip-id)
  )
)

(define-public (join-trip (trip-id uint) (contribution uint))
  (let (
    (trip-info (unwrap! (map-get? trips { trip-id: trip-id }) ERR-NOT-FOUND))
    (participant-exists (is-some (map-get? trip-participants { trip-id: trip-id, participant: tx-sender })))
    (tokens (calculate-tokens contribution (get min-contribution trip-info)))
  )
    (asserts! (not (is-contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status trip-info) TRIP-STATUS-ACTIVE) ERR-TRIP-INACTIVE)
    (asserts! (not participant-exists) ERR-ALREADY-PARTICIPANT)
    (asserts! (< (get participant-count trip-info) (get max-participants trip-info)) ERR-TRIP-FULL)
    (asserts! (>= contribution (get min-contribution trip-info)) ERR-INVALID-AMOUNT)
    
    (try! (stx-transfer? contribution tx-sender (as-contract tx-sender)))
    
    (map-set trip-participants
      { trip-id: trip-id, participant: tx-sender }
      {
        contribution: contribution,
        tokens: tokens,
        joined-at: (begin (var-set block-counter (+ (var-get block-counter) u1)) (var-get block-counter)),
        reputation-score: u0
      }
    )
    
    (map-set trips
      { trip-id: trip-id }
      (merge trip-info {
        total-funds: (+ (get total-funds trip-info) contribution),
        participant-count: (+ (get participant-count trip-info) u1)
      })
    )
    
    (update-user-reputation tx-sender contribution)
    (ok tokens)
  )
)

(define-public (leave-trip (trip-id uint))
  (let (
    (trip-info (unwrap! (map-get? trips { trip-id: trip-id }) ERR-NOT-FOUND))
    (participant-info (unwrap! (map-get? trip-participants { trip-id: trip-id, participant: tx-sender }) ERR-NOT-PARTICIPANT))
    (refund-amount (get contribution participant-info))
  )
    (asserts! (not (is-contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status trip-info) TRIP-STATUS-ACTIVE) ERR-TRIP-INACTIVE)
    (asserts! (> (begin (var-set block-counter (+ (var-get block-counter) u1)) (var-get block-counter)) (+ (get created-at trip-info) u144)) ERR-UNAUTHORIZED) ;; 24 hours grace period
    
    (try! (transfer-refund tx-sender refund-amount))
    
    (map-delete trip-participants { trip-id: trip-id, participant: tx-sender })
    
    (map-set trips
      { trip-id: trip-id }
      (merge trip-info {
        total-funds: (- (get total-funds trip-info) refund-amount),
        participant-count: (- (get participant-count trip-info) u1)
      })
    )
    
    (ok refund-amount)
  )
)

(define-public (create-proposal 
  (trip-id uint)
  (proposal-type uint)
  (description (string-ascii 200))
  (voting-duration uint)
)
  (let (
    (trip-info (unwrap! (map-get? trips { trip-id: trip-id }) ERR-NOT-FOUND))
    (participant-info (unwrap! (map-get? trip-participants { trip-id: trip-id, participant: tx-sender }) ERR-NOT-PARTICIPANT))
    (proposal-id (var-get next-proposal-id))
    (voting-deadline (+ (begin (var-set block-counter (+ (var-get block-counter) u1)) (var-get block-counter)) voting-duration))
  )
    (asserts! (not (is-contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status trip-info) TRIP-STATUS-ACTIVE) ERR-TRIP-INACTIVE)
    (asserts! (> voting-duration u0) ERR-INVALID-AMOUNT)
    
    (map-set proposals
      { proposal-id: proposal-id }
      {
        trip-id: trip-id,
        proposer: tx-sender,
        proposal-type: proposal-type,
        description: description,
        votes-for: u0,
        votes-against: u0,
        voting-deadline: voting-deadline,
        executed: false,
        created-at: (begin (var-set block-counter (+ (var-get block-counter) u1)) (var-get block-counter))
      }
    )
    
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal (proposal-id uint) (vote bool))
  (let (
    (proposal-info (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-NOT-FOUND))
    (trip-id (get trip-id proposal-info))
    (participant-info (unwrap! (map-get? trip-participants { trip-id: trip-id, participant: tx-sender }) ERR-NOT-PARTICIPANT))
    (already-voted (is-some (map-get? proposal-votes { proposal-id: proposal-id, voter: tx-sender })))
    (voting-power (get tokens participant-info))
  )
    (asserts! (not (is-contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (< (begin (var-set block-counter (+ (var-get block-counter) u1)) (var-get block-counter)) (get voting-deadline proposal-info)) ERR-VOTING-CLOSED)
    (asserts! (not already-voted) ERR-ALREADY-VOTED)
    (asserts! (not (get executed proposal-info)) ERR-VOTING-CLOSED)
    
    (map-set proposal-votes
      { proposal-id: proposal-id, voter: tx-sender }
      {
        vote: vote,
        voting-power: voting-power,
        voted-at: (begin (var-set block-counter (+ (var-get block-counter) u1)) (var-get block-counter))
      }
    )
    
    (if vote
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal-info { votes-for: (+ (get votes-for proposal-info) voting-power) })
      )
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal-info { votes-against: (+ (get votes-against proposal-info) voting-power) })
      )
    )
    
    (ok true)
  )
)

(define-public (finalize-trip (trip-id uint))
  (let (
    (trip-info (unwrap! (map-get? trips { trip-id: trip-id }) ERR-NOT-FOUND))
  )
    (asserts! (not (is-contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (or (is-eq tx-sender (get creator trip-info)) (is-contract-owner)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status trip-info) TRIP-STATUS-ACTIVE) ERR-TRIP-INACTIVE)
    
    (map-set trips
      { trip-id: trip-id }
      (merge trip-info { status: TRIP-STATUS-COMPLETED })
    )
    
    (ok true)
  )
)

(define-public (cancel-trip (trip-id uint))
  (let (
    (trip-info (unwrap! (map-get? trips { trip-id: trip-id }) ERR-NOT-FOUND))
  )
    (asserts! (not (is-contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (or (is-eq tx-sender (get creator trip-info)) (is-contract-owner)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status trip-info) TRIP-STATUS-ACTIVE) ERR-TRIP-INACTIVE)
    
    (map-set trips
      { trip-id: trip-id }
      (merge trip-info { status: TRIP-STATUS-CANCELLED })
    )
    
    (ok true)
  )
)

(define-public (claim-refund (trip-id uint))
  (let (
    (trip-info (unwrap! (map-get? trips { trip-id: trip-id }) ERR-NOT-FOUND))
    (participant-info (unwrap! (map-get? trip-participants { trip-id: trip-id, participant: tx-sender }) ERR-NOT-PARTICIPANT))
    (refund-amount (get contribution participant-info))
  )
    (asserts! (not (is-contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status trip-info) TRIP-STATUS-CANCELLED) ERR-TRIP-NOT-CANCELLED)
    
    (try! (transfer-refund tx-sender refund-amount))
    
    (map-delete trip-participants { trip-id: trip-id, participant: tx-sender })
    
    (ok refund-amount)
  )
)

;; Admin Functions
(define-public (pause-contract)
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-trip-info (trip-id uint))
  (map-get? trips { trip-id: trip-id })
)

(define-read-only (get-participant-info (trip-id uint) (participant principal))
  (map-get? trip-participants { trip-id: trip-id, participant: participant })
)

(define-read-only (get-proposal-info (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

(define-read-only (get-vote-info (proposal-id uint) (voter principal))
  (map-get? proposal-votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-user-reputation (user principal))
  (map-get? user-reputation { user: user })
)

(define-read-only (get-total-trips)
  (- (var-get next-trip-id) u1)
)

(define-read-only (get-total-proposals)
  (- (var-get next-proposal-id) u1)
)

(define-read-only (is-participant (trip-id uint) (user principal))
  (is-some (map-get? trip-participants { trip-id: trip-id, participant: user }))
)

(define-read-only (get-contract-info)
  {
    total-trips: (get-total-trips),
    total-proposals: (get-total-proposals),
    contract-paused: (var-get contract-paused),
    contract-owner: CONTRACT-OWNER
  }
)
