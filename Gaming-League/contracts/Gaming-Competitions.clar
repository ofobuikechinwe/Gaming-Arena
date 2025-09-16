;; Esports Tournament Platform Smart Contract
;; A comprehensive decentralized platform for managing competitive gaming tournaments
;; with automated player registration, bracket management, real-time scoring,
;; transparent prize distribution, and community governance features

;; Error code definitions for comprehensive error handling
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-TOURNAMENT-NOT-FOUND (err u101))
(define-constant ERR-PLAYER-ALREADY-REGISTERED (err u102))
(define-constant ERR-REGISTRATION-CLOSED (err u103))
(define-constant ERR-MATCH-NOT-FOUND (err u104))
(define-constant ERR-MATCH-ALREADY-RECORDED (err u105))
(define-constant ERR-TOURNAMENT-ACTIVE (err u106))
(define-constant ERR-TOURNAMENT-NOT-ACTIVE (err u107))
(define-constant ERR-INVALID-PARTICIPANT (err u108))
(define-constant ERR-INSUFFICIENT-BALANCE (err u109))
(define-constant ERR-PRIZE-ALREADY-CLAIMED (err u110))
(define-constant ERR-NOT-ELIGIBLE-FOR-PRIZE (err u111))
(define-constant ERR-INVALID-PHASE-TRANSITION (err u112))
(define-constant ERR-TOURNAMENT-COMPLETE (err u113))
(define-constant ERR-PLATFORM-MAINTENANCE (err u114))
(define-constant ERR-TOURNAMENT-NOT-COMPLETE (err u115))
(define-constant ERR-INVALID-TIME-RANGE (err u120))
(define-constant ERR-START-TIME-IN-PAST (err u121))
(define-constant ERR-INSUFFICIENT-CAPACITY (err u122))
(define-constant ERR-MINIMUM-PLAYERS-REQUIRED (err u123))
(define-constant ERR-END-TIME-NOT-REACHED (err u124))
(define-constant ERR-INVALID-INPUT (err u125))
(define-constant ERR-INVALID-PRINCIPAL (err u126))
(define-constant ERR-INVALID-STRING (err u127))
(define-constant ERR-INVALID-MATCH-ID (err u128))

;; Tournament phase constants for lifecycle management
(define-constant phase-registration u0)
(define-constant phase-active u1)
(define-constant phase-complete u2)

;; Scoring system constants
(define-constant points-for-win u3)
(define-constant points-for-loss u0)
(define-constant minimum-players u2)

;; System limits and validation constants
(define-constant max-name-length u50)
(define-constant max-description-length u255)
(define-constant max-participant-capacity u1000)
(define-constant max-entry-fee u1000000000000)
(define-constant max-duration-blocks u525600)
(define-constant max-rounds u100)

;; Core data structures for tournament management
(define-map tournaments
  { tournament-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 255),
    organizer: principal,
    phase: uint,
    entry-fee: uint,
    prize-pool: uint,
    start-block: uint,
    end-block: uint,
    max-participants: uint,
    participant-count: uint
  }
)

(define-map players
  { tournament-id: uint, player: principal }
  {
    registration-block: uint,
    score: uint,
    matches-played: uint,
    wins: uint
  }
)

(define-map matches
  { tournament-id: uint, match-id: uint }
  {
    player-one: principal,
    player-two: principal,
    winner: (optional principal),
    completion-block: (optional uint),
    round: uint
  }
)

(define-map prize-claims
  { tournament-id: uint, player: principal }
  { 
    claimed: bool, 
    amount: uint 
  }
)

(define-map tournament-totals
  { tournament-id: uint }
  { 
    total-score: uint 
  }
)

(define-map match-counters
  { tournament-id: uint }
  { 
    next-match-id: uint 
  }
)

;; Global contract state variables
(define-data-var next-tournament-id uint u0)
(define-data-var platform-admin principal tx-sender)
(define-data-var maintenance-mode bool false)

;; Input validation functions
(define-private (is-valid-name (name (string-ascii 50)))
  (and (> (len name) u0) (<= (len name) max-name-length))
)

(define-private (is-valid-description (description (string-ascii 255)))
  (and (> (len description) u0) (<= (len description) max-description-length))
)

(define-private (is-valid-entry-fee (fee uint))
  (<= fee max-entry-fee)
)

(define-private (is-valid-capacity (capacity uint))
  (and (> capacity u1) (<= capacity max-participant-capacity))
)

(define-private (is-valid-timeline (start uint) (end uint))
  (and (< start end) 
       (<= (- end start) max-duration-blocks))
)

(define-private (is-valid-principal (address principal))
  (not (is-eq address (as-contract tx-sender)))
)

(define-private (tournament-exists (tournament-id uint))
  (is-some (map-get? tournaments { tournament-id: tournament-id }))
)

(define-private (match-exists (tournament-id uint) (match-id uint))
  (is-some (map-get? matches { tournament-id: tournament-id, match-id: match-id }))
)

(define-private (is-valid-round (round uint))
  (<= round max-rounds)
)

;; Authorization functions
(define-private (is-platform-admin)
  (is-eq tx-sender (var-get platform-admin))
)

(define-private (is-tournament-organizer (tournament-id uint))
  (match (map-get? tournaments { tournament-id: tournament-id })
    tournament-data (is-eq tx-sender (get organizer tournament-data))
    false
  )
)

(define-private (is-tournament-valid (tournament-id uint))
  (is-some (map-get? tournaments { tournament-id: tournament-id }))
)

(define-private (is-platform-operational)
  (not (var-get maintenance-mode))
)

;; Platform administration functions
(define-public (transfer-admin-role (new-admin principal))
  (begin
    (asserts! (is-platform-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal new-admin) ERR-INVALID-PRINCIPAL)
    (ok (var-set platform-admin new-admin))
  )
)

(define-public (set-maintenance-mode (status bool))
  (begin
    (asserts! (is-platform-admin) ERR-UNAUTHORIZED-ACCESS)
    (ok (var-set maintenance-mode status))
  )
)

;; Tournament creation and management
(define-public (create-tournament
    (name (string-ascii 50))
    (description (string-ascii 255))
    (entry-fee uint)
    (start-block uint)
    (end-block uint)
    (max-participants uint)
  )
  (let (
    (new-tournament-id (+ (var-get next-tournament-id) u1))
  )
    (asserts! (is-platform-operational) ERR-PLATFORM-MAINTENANCE)
    (asserts! (is-valid-name name) ERR-INVALID-STRING)
    (asserts! (is-valid-description description) ERR-INVALID-STRING)
    (asserts! (is-valid-entry-fee entry-fee) ERR-INVALID-INPUT)
    (asserts! (is-valid-capacity max-participants) ERR-INSUFFICIENT-CAPACITY)
    (asserts! (is-valid-timeline start-block end-block) ERR-INVALID-TIME-RANGE)
    (asserts! (>= start-block block-height) ERR-START-TIME-IN-PAST)

    (map-set tournaments
      { tournament-id: new-tournament-id }
      {
        name: name,
        description: description,
        organizer: tx-sender,
        phase: phase-registration,
        entry-fee: entry-fee,
        prize-pool: u0,
        start-block: start-block,
        end-block: end-block,
        max-participants: max-participants,
        participant-count: u0
      }
    )
    (var-set next-tournament-id new-tournament-id)
    (ok new-tournament-id)
  )
)

(define-public (register-for-tournament (tournament-id uint))
  (let (
    (tournament-data (unwrap! (map-get? tournaments { tournament-id: tournament-id }) ERR-TOURNAMENT-NOT-FOUND))
    (registration-fee (get entry-fee tournament-data))
    (current-participants (get participant-count tournament-data))
    (max-capacity (get max-participants tournament-data))
  )
    (asserts! (is-platform-operational) ERR-PLATFORM-MAINTENANCE)
    (asserts! (tournament-exists tournament-id) ERR-TOURNAMENT-NOT-FOUND)
    (asserts! (is-eq (get phase tournament-data) phase-registration) ERR-REGISTRATION-CLOSED)
    (asserts! (< current-participants max-capacity) ERR-REGISTRATION-CLOSED)
    (asserts! (is-none (map-get? players { tournament-id: tournament-id, player: tx-sender })) ERR-PLAYER-ALREADY-REGISTERED)
    
    (if (> registration-fee u0)
      (begin
        (unwrap! (stx-transfer? registration-fee tx-sender (as-contract tx-sender)) ERR-INSUFFICIENT-BALANCE)
        (map-set tournaments
          { tournament-id: tournament-id }
          (merge tournament-data {
            prize-pool: (+ (get prize-pool tournament-data) registration-fee),
            participant-count: (+ current-participants u1)
          })
        )
      )
      (map-set tournaments
        { tournament-id: tournament-id }
        (merge tournament-data { participant-count: (+ current-participants u1) })
      )
    )
    
    (map-set players
      { tournament-id: tournament-id, player: tx-sender }
      {
        registration-block: block-height,
        score: u0,
        matches-played: u0,
        wins: u0
      }
    )
    
    (ok true)
  )
)

(define-public (start-tournament (tournament-id uint))
  (let (
    (tournament-data (unwrap! (map-get? tournaments { tournament-id: tournament-id }) ERR-TOURNAMENT-NOT-FOUND))
  )
    (asserts! (is-platform-operational) ERR-PLATFORM-MAINTENANCE)
    (asserts! (tournament-exists tournament-id) ERR-TOURNAMENT-NOT-FOUND)
    (asserts! (or (is-platform-admin) (is-eq tx-sender (get organizer tournament-data))) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get phase tournament-data) phase-registration) ERR-TOURNAMENT-ACTIVE)
    (asserts! (>= (get participant-count tournament-data) minimum-players) ERR-MINIMUM-PLAYERS-REQUIRED)
    
    (map-set tournaments
      { tournament-id: tournament-id }
      (merge tournament-data { phase: phase-active })
    )
    
    (ok true)
  )
)

(define-public (complete-tournament (tournament-id uint))
  (let (
    (tournament-data (unwrap! (map-get? tournaments { tournament-id: tournament-id }) ERR-TOURNAMENT-NOT-FOUND))
  )
    (asserts! (is-platform-operational) ERR-PLATFORM-MAINTENANCE)
    (asserts! (tournament-exists tournament-id) ERR-TOURNAMENT-NOT-FOUND)
    (asserts! (or (is-platform-admin) (is-eq tx-sender (get organizer tournament-data))) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get phase tournament-data) phase-active) ERR-TOURNAMENT-NOT-ACTIVE)
    (asserts! (>= block-height (get end-block tournament-data)) ERR-END-TIME-NOT-REACHED)
    
    (map-set tournaments
      { tournament-id: tournament-id }
      (merge tournament-data { phase: phase-complete })
    )
    
    (ok true)
  )
)

;; Match management functions
(define-private (get-next-match-id (tournament-id uint))
  (let (
    (counter-data (default-to { next-match-id: u0 } (map-get? match-counters { tournament-id: tournament-id })))
    (current-id (get next-match-id counter-data))
    (new-id (+ current-id u1))
  )
    (map-set match-counters
      { tournament-id: tournament-id }
      { next-match-id: new-id }
    )
    current-id
  )
)

(define-public (create-match (tournament-id uint) (player-one principal) (player-two principal) (round uint))
  (let (
    (tournament-data (unwrap! (map-get? tournaments { tournament-id: tournament-id }) ERR-TOURNAMENT-NOT-FOUND))
    (match-id (get-next-match-id tournament-id))
  )
    (asserts! (is-platform-operational) ERR-PLATFORM-MAINTENANCE)
    (asserts! (tournament-exists tournament-id) ERR-TOURNAMENT-NOT-FOUND)
    (asserts! (is-valid-principal player-one) ERR-INVALID-PRINCIPAL)
    (asserts! (is-valid-principal player-two) ERR-INVALID-PRINCIPAL)
    (asserts! (is-valid-round round) ERR-INVALID-INPUT)
    (asserts! (not (is-eq player-one player-two)) ERR-INVALID-PARTICIPANT)
    (asserts! (or (is-platform-admin) (is-eq tx-sender (get organizer tournament-data))) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get phase tournament-data) phase-active) ERR-TOURNAMENT-NOT-ACTIVE)
    (asserts! (is-some (map-get? players { tournament-id: tournament-id, player: player-one })) ERR-INVALID-PARTICIPANT)
    (asserts! (is-some (map-get? players { tournament-id: tournament-id, player: player-two })) ERR-INVALID-PARTICIPANT)
    
    (map-set matches
      { tournament-id: tournament-id, match-id: match-id }
      {
        player-one: player-one,
        player-two: player-two,
        winner: none,
        completion-block: none,
        round: round
      }
    )
    
    (ok match-id)
  )
)

(define-public (record-match-result (tournament-id uint) (match-id uint) (winner principal))
  (let (
    (tournament-data (unwrap! (map-get? tournaments { tournament-id: tournament-id }) ERR-TOURNAMENT-NOT-FOUND))
    (match-data (unwrap! (map-get? matches { tournament-id: tournament-id, match-id: match-id }) ERR-MATCH-NOT-FOUND))
    (player-one-addr (get player-one match-data))
    (player-two-addr (get player-two match-data))
    (player-one-data (unwrap! (map-get? players { tournament-id: tournament-id, player: player-one-addr }) ERR-INVALID-PARTICIPANT))
    (player-two-data (unwrap! (map-get? players { tournament-id: tournament-id, player: player-two-addr }) ERR-INVALID-PARTICIPANT))
    (current-total (get-tournament-total-score tournament-id))
  )
    (asserts! (is-platform-operational) ERR-PLATFORM-MAINTENANCE)
    (asserts! (tournament-exists tournament-id) ERR-TOURNAMENT-NOT-FOUND)
    (asserts! (match-exists tournament-id match-id) ERR-INVALID-MATCH-ID)
    (asserts! (is-valid-principal winner) ERR-INVALID-PRINCIPAL)
    (asserts! (or (is-platform-admin) (is-eq tx-sender (get organizer tournament-data))) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get phase tournament-data) phase-active) ERR-TOURNAMENT-NOT-ACTIVE)
    (asserts! (is-none (get winner match-data)) ERR-MATCH-ALREADY-RECORDED)
    (asserts! (or (is-eq winner player-one-addr) (is-eq winner player-two-addr)) ERR-INVALID-PARTICIPANT)
    
    (map-set matches
      { tournament-id: tournament-id, match-id: match-id }
      (merge match-data {
        winner: (some winner),
        completion-block: (some block-height)
      })
    )
    
    (if (is-eq winner player-one-addr)
      (begin
        (map-set players
          { tournament-id: tournament-id, player: player-one-addr }
          {
            registration-block: (get registration-block player-one-data),
            score: (+ (get score player-one-data) points-for-win),
            matches-played: (+ (get matches-played player-one-data) u1),
            wins: (+ (get wins player-one-data) u1)
          }
        )
        (map-set players
          { tournament-id: tournament-id, player: player-two-addr }
          {
            registration-block: (get registration-block player-two-data),
            score: (+ (get score player-two-data) points-for-loss),
            matches-played: (+ (get matches-played player-two-data) u1),
            wins: (get wins player-two-data)
          }
        )
        (map-set tournament-totals
          { tournament-id: tournament-id }
          { total-score: (+ current-total points-for-win) }
        )
      )
      (begin
        (map-set players
          { tournament-id: tournament-id, player: player-one-addr }
          {
            registration-block: (get registration-block player-one-data),
            score: (+ (get score player-one-data) points-for-loss),
            matches-played: (+ (get matches-played player-one-data) u1),
            wins: (get wins player-one-data)
          }
        )
        (map-set players
          { tournament-id: tournament-id, player: player-two-addr }
          {
            registration-block: (get registration-block player-two-data),
            score: (+ (get score player-two-data) points-for-win),
            matches-played: (+ (get matches-played player-two-data) u1),
            wins: (+ (get wins player-two-data) u1)
          }
        )
        (map-set tournament-totals
          { tournament-id: tournament-id }
          { total-score: (+ current-total points-for-win) }
        )
      )
    )
    
    (ok true)
  )
)

;; Prize distribution system
(define-read-only (get-tournament-total-score (tournament-id uint))
  (get total-score (default-to { total-score: u0 } (map-get? tournament-totals { tournament-id: tournament-id })))
)

(define-read-only (calculate-prize-share (tournament-id uint) (player principal))
  (let (
    (tournament-data (unwrap! (map-get? tournaments { tournament-id: tournament-id }) ERR-TOURNAMENT-NOT-FOUND))
    (player-data (unwrap! (map-get? players { tournament-id: tournament-id, player: player }) ERR-INVALID-PARTICIPANT))
    (total-pool (get prize-pool tournament-data))
    (player-score (get score player-data))
  )
    (asserts! (is-eq (get phase tournament-data) phase-complete) ERR-TOURNAMENT-NOT-COMPLETE)
    
    (if (> player-score u0)
      (let (
        (tournament-total (get-tournament-total-score tournament-id))
        (prize-amount (/ (* total-pool player-score) tournament-total))
      )
        (ok prize-amount)
      )
      (ok u0)
    )
  )
)

(define-public (claim-prize (tournament-id uint))
  (let (
    (tournament-data (unwrap! (map-get? tournaments { tournament-id: tournament-id }) ERR-TOURNAMENT-NOT-FOUND))
    (player-data (unwrap! (map-get? players { tournament-id: tournament-id, player: tx-sender }) ERR-INVALID-PARTICIPANT))
    (claim-data (default-to { claimed: false, amount: u0 } (map-get? prize-claims { tournament-id: tournament-id, player: tx-sender })))
    (prize-amount (unwrap! (calculate-prize-share tournament-id tx-sender) ERR-NOT-ELIGIBLE-FOR-PRIZE))
  )
    (asserts! (is-platform-operational) ERR-PLATFORM-MAINTENANCE)
    (asserts! (tournament-exists tournament-id) ERR-TOURNAMENT-NOT-FOUND)
    (asserts! (is-eq (get phase tournament-data) phase-complete) ERR-TOURNAMENT-NOT-COMPLETE)
    (asserts! (not (get claimed claim-data)) ERR-PRIZE-ALREADY-CLAIMED)
    (asserts! (> prize-amount u0) ERR-NOT-ELIGIBLE-FOR-PRIZE)
    
    (map-set prize-claims
      { tournament-id: tournament-id, player: tx-sender }
      { claimed: true, amount: prize-amount }
    )
    
    (unwrap! (as-contract (stx-transfer? prize-amount (as-contract tx-sender) tx-sender)) ERR-INSUFFICIENT-BALANCE)
    
    (ok prize-amount)
  )
)

;; Read-only query functions
(define-read-only (get-tournament-info (tournament-id uint))
  (map-get? tournaments { tournament-id: tournament-id })
)

(define-read-only (get-player-info (tournament-id uint) (player principal))
  (map-get? players { tournament-id: tournament-id, player: player })
)

(define-read-only (get-match-info (tournament-id uint) (match-id uint))
  (map-get? matches { tournament-id: tournament-id, match-id: match-id })
)

(define-read-only (get-match-counter (tournament-id uint))
  (get next-match-id (default-to { next-match-id: u0 } (map-get? match-counters { tournament-id: tournament-id })))
)

;; Player analytics functions
(define-private (player-in-match (player principal) (match-data {player-one: principal, player-two: principal, winner: (optional principal), completion-block: (optional uint), round: uint}))
  (or (is-eq player (get player-one match-data))
      (is-eq player (get player-two match-data)))
)

(define-read-only (get-player-matches (tournament-id uint) (player principal))
  (filter-player-matches tournament-id player)
)

(define-private (filter-player-matches (tournament-id uint) (player principal))
  (let (
    (match-0 (map-get? matches { tournament-id: tournament-id, match-id: u0 }))
    (match-1 (map-get? matches { tournament-id: tournament-id, match-id: u1 }))
    (match-2 (map-get? matches { tournament-id: tournament-id, match-id: u2 }))
    (match-3 (map-get? matches { tournament-id: tournament-id, match-id: u3 }))
    (match-4 (map-get? matches { tournament-id: tournament-id, match-id: u4 }))
    (match-5 (map-get? matches { tournament-id: tournament-id, match-id: u5 }))
    (match-6 (map-get? matches { tournament-id: tournament-id, match-id: u6 }))
    (match-7 (map-get? matches { tournament-id: tournament-id, match-id: u7 }))
    (match-8 (map-get? matches { tournament-id: tournament-id, match-id: u8 }))
    (match-9 (map-get? matches { tournament-id: tournament-id, match-id: u9 }))
    
    (results-0 (if (and (is-some match-0) 
                       (player-in-match player (unwrap-panic match-0)))
                 (list u0)
                 (list)))
    (results-1 (if (and (is-some match-1)
                       (player-in-match player (unwrap-panic match-1)))
                 (append results-0 u1)
                 results-0))
    (results-2 (if (and (is-some match-2)
                       (player-in-match player (unwrap-panic match-2)))
                 (append results-1 u2)
                 results-1))
    (results-3 (if (and (is-some match-3)
                       (player-in-match player (unwrap-panic match-3)))
                 (append results-2 u3)
                 results-2))
    (results-4 (if (and (is-some match-4)
                       (player-in-match player (unwrap-panic match-4)))
                 (append results-3 u4)
                 results-3))
    (results-5 (if (and (is-some match-5)
                       (player-in-match player (unwrap-panic match-5)))
                 (append results-4 u5)
                 results-4))
    (results-6 (if (and (is-some match-6)
                       (player-in-match player (unwrap-panic match-6)))
                 (append results-5 u6)
                 results-5))
    (results-7 (if (and (is-some match-7)
                       (player-in-match player (unwrap-panic match-7)))
                 (append results-6 u7)
                 results-6))
    (results-8 (if (and (is-some match-8)
                       (player-in-match player (unwrap-panic match-8)))
                 (append results-7 u8)
                 results-7))
    (final-results (if (and (is-some match-9)
                           (player-in-match player (unwrap-panic match-9)))
                     (append results-8 u9)
                     results-8))
  )
    final-results
  )
)

(define-read-only (get-player-ranking (tournament-id uint) (player principal))
  (let (
    (player-data (map-get? players { tournament-id: tournament-id, player: player }))
  )
    (match player-data
      some-data 
        (let (
          (player-score (get score some-data))
          (player-wins (get wins some-data))
          (score-rank (/ player-score u3))
          (capped-rank (if (> score-rank u9) u9 score-rank))
        )
          (+ u1 (if (> player-score u0) 
                  (- u10 capped-rank)
                  u10))
        )
      u0
    )
  )
)

(define-read-only (get-tournament-stats (tournament-id uint))
  (let (
    (tournament-data (map-get? tournaments { tournament-id: tournament-id }))
  )
    (match tournament-data
      some-tournament (some {
        total-participants: (get participant-count some-tournament),
        prize-pool: (get prize-pool some-tournament),
        phase: (get phase some-tournament),
        total-points: (get-tournament-total-score tournament-id)
      })
      none
    )
  )
)

(define-read-only (get-player-win-rate (tournament-id uint) (player principal))
  (let (
    (player-data (map-get? players { tournament-id: tournament-id, player: player }))
  )
    (match player-data
      some-data
        (let (
          (total-matches (get matches-played some-data))
          (total-wins (get wins some-data))
        )
          (if (> total-matches u0)
            (/ (* total-wins u100) total-matches)
            u0
          )
        )
      u0
    )
  )
)

;; Contract initialization
(begin
  (var-set platform-admin tx-sender))