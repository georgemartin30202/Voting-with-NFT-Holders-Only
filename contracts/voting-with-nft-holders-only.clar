(define-non-fungible-token sample-nft uint)

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))

(define-constant ERR_VOTING_ENDED (err u103))
(define-constant ERR_VOTING_NOT_ENDED (err u104))
(define-constant ERR_ALREADY_VOTED (err u105))
(define-constant ERR_NOT_NFT_HOLDER (err u106))
(define-constant ERR_INVALID_VOTE (err u107))
(define-constant ERR_CANNOT_DELEGATE_TO_SELF (err u108))
(define-constant ERR_QUORUM_NOT_MET (err u109))
(define-constant ERR_INVALID_QUORUM (err u110))
(define-constant ERR_EXECUTION_LOCKED (err u111))
(define-constant ERR_INVALID_TIMELOCK (err u112))
(define-constant ERR_PROPOSAL_CANCELLED (err u113))
(define-constant ERR_CANNOT_CANCEL (err u114))
(define-constant ERR_CONTRACT_PAUSED (err u115))

(define-data-var token-id-nonce uint u0)
(define-data-var total-nft-supply uint u0)
(define-data-var default-quorum-percentage uint u20)
(define-data-var default-timelock-delay uint u1440)
(define-data-var voting-paused bool false)

(define-read-only (get-last-token-id)
  (ok (var-get token-id-nonce))
)

(define-read-only (get-token-uri (token-id uint))
  (ok none)
)

(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? sample-nft token-id))
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) ERR_NOT_AUTHORIZED)
    (nft-transfer? sample-nft token-id sender recipient)
  )
)

(define-public (mint (recipient principal))
  (let ((token-id (+ (var-get token-id-nonce) u1)))
    (try! (nft-mint? sample-nft token-id recipient))
    (var-set token-id-nonce token-id)
    (var-set total-nft-supply (+ (var-get total-nft-supply) u1))
    (ok token-id)
  )
)

(define-public (burn (token-id uint))
  (begin
    (asserts! (is-eq (some tx-sender) (nft-get-owner? sample-nft token-id)) ERR_NOT_AUTHORIZED)
    (var-set total-nft-supply (- (var-get total-nft-supply) u1))
    (nft-burn? sample-nft token-id tx-sender)
  )
)



(define-data-var nft-contract principal .voting-with-nft-holders-only)
(define-data-var proposal-count uint u0)

(define-map proposals
  { proposal-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    creator: principal,
    start-block: uint,
    end-block: uint,
    yes-votes: uint,
    no-votes: uint,
    executed: bool,
    quorum-required: uint,
    proposal-type: (string-ascii 20),
    execution-delay: uint,
    executable-at: uint,
    cancelled: bool
  }
)

(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, weight: uint, is-delegated: bool }
)

(define-map delegations
  { delegator: principal }
  { delegate: principal, active: bool }
)

(define-map delegate-voting-power
  { delegate: principal, proposal-id: uint }
  { power: uint }
)

(define-map quorum-settings
  { proposal-type: (string-ascii 20) }
  { quorum-percentage: uint }
)

(define-map timelock-settings
  { proposal-type: (string-ascii 20) }
  { delay-blocks: uint }
)

(define-map cancellation-records
  { proposal-id: uint }
  { cancelled-by: principal, cancelled-at: uint, reason: (string-ascii 200) }
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-delegation (delegator principal))
  (map-get? delegations { delegator: delegator })
)

(define-read-only (get-delegate-power (delegate principal) (proposal-id uint))
  (default-to { power: u0 } (map-get? delegate-voting-power { delegate: delegate, proposal-id: proposal-id }))
)

(define-read-only (get-total-supply)
  (ok (var-get total-nft-supply))
)

(define-read-only (is-paused)
  (var-get voting-paused)
)

(define-read-only (get-quorum-percentage (proposal-type (string-ascii 20)))
  (default-to 
    { quorum-percentage: (var-get default-quorum-percentage) }
    (map-get? quorum-settings { proposal-type: proposal-type })
  )
)

(define-read-only (calculate-quorum-threshold (proposal-type (string-ascii 20)))
  (let (
    (total-supply (var-get total-nft-supply))
    (quorum-pct (get quorum-percentage (get-quorum-percentage proposal-type)))
  )
    (/ (* total-supply quorum-pct) u100)
  )
)

(define-read-only (meets-quorum (proposal-id uint))
  (match (get-proposal proposal-id)
    proposal 
      (let (
        (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
        (required-quorum (get quorum-required proposal))
      )
        (>= total-votes required-quorum)
      )
    false
  )
)

(define-read-only (get-timelock-delay (proposal-type (string-ascii 20)))
  (default-to 
    { delay-blocks: (var-get default-timelock-delay) }
    (map-get? timelock-settings { proposal-type: proposal-type })
  )
)

(define-read-only (is-execution-ready (proposal-id uint))
  (match (get-proposal proposal-id)
    proposal (>= stacks-block-height (get executable-at proposal))
    false
  )
)

(define-read-only (is-cancelled (proposal-id uint))
  (match (get-proposal proposal-id)
    proposal (get cancelled proposal)
    false
  )
)

(define-read-only (get-cancellation-record (proposal-id uint))
  (map-get? cancellation-records { proposal-id: proposal-id })
)

(define-read-only (can-cancel-proposal (proposal-id uint) (caller principal))
  (match (get-proposal proposal-id)
    proposal 
      (and
        (not (get cancelled proposal))
        (not (get executed proposal))
        (or
          (is-eq caller (get creator proposal))
          (is-eq caller CONTRACT_OWNER)
        )
      )
    false
  )
)

(define-read-only (get-nft-balance (holder principal))
  u1
)

(define-read-only (get-voting-power (holder principal) (proposal-id uint))
  (let ((delegation (get-delegation holder)))
    (if (and (is-some delegation) (get active (unwrap-panic delegation)))
      u0
      (get-nft-balance holder)
    )
  )
)

(define-read-only (is-proposal-active (proposal-id uint))
  (match (get-proposal proposal-id)
    proposal (and (>= stacks-block-height (get start-block proposal))
                  (< stacks-block-height (get end-block proposal)))
    false
  )
)

(define-read-only (has-voting-ended (proposal-id uint))
  (match (get-proposal proposal-id)
    proposal (>= stacks-block-height (get end-block proposal))
    false
  )
)

(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (duration uint) (proposal-type (string-ascii 20)))
  (let (
    (proposal-id (+ (var-get proposal-count) u1))
    (quorum-threshold (calculate-quorum-threshold proposal-type))
    (execution-delay (get delay-blocks (get-timelock-delay proposal-type)))
    (end-block (+ stacks-block-height duration))
  )
    (asserts! (not (var-get voting-paused)) ERR_CONTRACT_PAUSED)
    (map-set proposals
      { proposal-id: proposal-id }
      {
        title: title,
        description: description,
        creator: tx-sender,
        start-block: stacks-block-height,
        end-block: end-block,
        yes-votes: u0,
        no-votes: u0,
        executed: false,
        quorum-required: quorum-threshold,
        proposal-type: proposal-type,
        execution-delay: execution-delay,
        executable-at: (+ end-block execution-delay),
        cancelled: false
      }
    )
    (var-set proposal-count proposal-id)
    (ok proposal-id)
  )
)

(define-public (delegate-vote-power (delegate principal))
  (begin
    (asserts! (not (is-eq tx-sender delegate)) ERR_CANNOT_DELEGATE_TO_SELF)
    (map-set delegations
      { delegator: tx-sender }
      { delegate: delegate, active: true }
    )
    (ok true)
  )
)

(define-public (revoke-delegation)
  (begin
    (map-delete delegations { delegator: tx-sender })
    (ok true)
  )
)

(define-public (vote (proposal-id uint) (vote-choice bool))
  (let (
    (proposal (unwrap! (get-proposal proposal-id) ERR_NOT_FOUND))
    (voter-power (get-voting-power tx-sender proposal-id))
    (delegate-power (get power (get-delegate-power tx-sender proposal-id)))
    (total-power (+ voter-power delegate-power))
  )
    (asserts! (not (var-get voting-paused)) ERR_CONTRACT_PAUSED)
    (asserts! (not (get cancelled proposal)) ERR_PROPOSAL_CANCELLED)
    (asserts! (> total-power u0) ERR_NOT_NFT_HOLDER)
    (asserts! (is-proposal-active proposal-id) ERR_VOTING_ENDED)
    (asserts! (is-none (get-vote proposal-id tx-sender)) ERR_ALREADY_VOTED)
    
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-choice, weight: total-power, is-delegated: (> delegate-power u0) }
    )
    
    (if vote-choice
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { yes-votes: (+ (get yes-votes proposal) total-power) })
      )
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { no-votes: (+ (get no-votes proposal) total-power) })
      )
    )
    
    (if (> delegate-power u0)
      (map-delete delegate-voting-power { delegate: tx-sender, proposal-id: proposal-id })
      true
    )
    
    (ok total-power)
  )
)

(define-public (delegate-vote (proposal-id uint) (vote-choice bool) (delegator principal))
  (let (
    (proposal (unwrap! (get-proposal proposal-id) ERR_NOT_FOUND))
    (delegation (unwrap! (get-delegation delegator) ERR_NOT_AUTHORIZED))
    (delegator-power (get-nft-balance delegator))
  )
    (asserts! (not (var-get voting-paused)) ERR_CONTRACT_PAUSED)
    (asserts! (get active delegation) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq tx-sender (get delegate delegation)) ERR_NOT_AUTHORIZED)
    (asserts! (> delegator-power u0) ERR_NOT_NFT_HOLDER)
    (asserts! (is-proposal-active proposal-id) ERR_VOTING_ENDED)
    (asserts! (is-none (get-vote proposal-id delegator)) ERR_ALREADY_VOTED)
    
    (let ((current-delegate-power (get power (get-delegate-power tx-sender proposal-id))))
      (map-set delegate-voting-power
        { delegate: tx-sender, proposal-id: proposal-id }
        { power: (+ current-delegate-power delegator-power) }
      )
      
      (map-set votes
        { proposal-id: proposal-id, voter: delegator }
        { vote: vote-choice, weight: delegator-power, is-delegated: true }
      )
      
      (if vote-choice
        (map-set proposals
          { proposal-id: proposal-id }
          (merge proposal { yes-votes: (+ (get yes-votes proposal) delegator-power) })
        )
        (map-set proposals
          { proposal-id: proposal-id }
          (merge proposal { no-votes: (+ (get no-votes proposal) delegator-power) })
        )
      )
      
      (ok delegator-power)
    )
  )
)

(define-public (set-quorum-percentage (proposal-type (string-ascii 20)) (percentage uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (and (>= percentage u1) (<= percentage u100)) ERR_INVALID_QUORUM)
    (map-set quorum-settings
      { proposal-type: proposal-type }
      { quorum-percentage: percentage }
    )
    (ok true)
  )
)

(define-public (update-total-supply (new-supply uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (var-set total-nft-supply new-supply)
    (ok true)
  )
)

(define-public (set-paused (paused bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (var-set voting-paused paused)
    (ok true)
  )
)

(define-public (set-timelock-delay (proposal-type (string-ascii 20)) (delay-blocks uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (> delay-blocks u0) ERR_INVALID_TIMELOCK)
    (map-set timelock-settings
      { proposal-type: proposal-type }
      { delay-blocks: delay-blocks }
    )
    (ok true)
  )
)

(define-public (cancel-proposal (proposal-id uint) (reason (string-ascii 200)))
  (let ((proposal (unwrap! (get-proposal proposal-id) ERR_NOT_FOUND)))
    (asserts! (can-cancel-proposal proposal-id tx-sender) ERR_CANNOT_CANCEL)
    
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { cancelled: true })
    )
    
    (map-set cancellation-records
      { proposal-id: proposal-id }
      { cancelled-by: tx-sender, cancelled-at: stacks-block-height, reason: reason }
    )
    
    (ok true)
  )
)

(define-public (execute-proposal (proposal-id uint))
  (let ((proposal (unwrap! (get-proposal proposal-id) ERR_NOT_FOUND)))
    (asserts! (not (var-get voting-paused)) ERR_CONTRACT_PAUSED)
    (asserts! (not (get cancelled proposal)) ERR_PROPOSAL_CANCELLED)
    (asserts! (has-voting-ended proposal-id) ERR_VOTING_NOT_ENDED)
    (asserts! (not (get executed proposal)) ERR_ALREADY_EXISTS)
    (asserts! (> (get yes-votes proposal) (get no-votes proposal)) ERR_INVALID_VOTE)
    (asserts! (meets-quorum proposal-id) ERR_QUORUM_NOT_MET)
    (asserts! (is-execution-ready proposal-id) ERR_EXECUTION_LOCKED)
    
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { executed: true })
    )
    (ok true)
  )
)

(define-read-only (get-proposal-results (proposal-id uint))
  (match (get-proposal proposal-id)
    proposal (ok {
      yes-votes: (get yes-votes proposal),
      no-votes: (get no-votes proposal),
      total-votes: (+ (get yes-votes proposal) (get no-votes proposal)),
      passed: (> (get yes-votes proposal) (get no-votes proposal)),
      executed: (get executed proposal),
      active: (is-proposal-active proposal-id),
      ended: (has-voting-ended proposal-id),
      quorum-met: (meets-quorum proposal-id),
      quorum-required: (get quorum-required proposal),
      proposal-type: (get proposal-type proposal),
      execution-delay: (get execution-delay proposal),
      executable-at: (get executable-at proposal),
      execution-ready: (is-execution-ready proposal-id),
      cancelled: (get cancelled proposal)
    })
    ERR_NOT_FOUND
  )
)
