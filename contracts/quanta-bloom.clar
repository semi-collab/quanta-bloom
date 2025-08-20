;; Title: QuantaBloom Yield Engine
;; Summary:
;;   A next-gen, Bitcoin-secured yield orchestrator on Stacks that blends
;;   flexible staking, dynamic APY modulation, lock-based boosts, and
;;   analytics-built for power users and protocol integrators.
;;
;; Description:
;;   QuantaBloom is a modular yield engine that manages multiple pool types,
;;   enforces risk and lock constraints, supports compounding, and exposes
;;   rich read-only analytics. It is designed for long-horizon TVL, adaptive
;;   incentives, and programmatic integrations-while maintaining clear
;;   guardrails like fee caps, pool ceilings, and emergency shutdown.

;; Error Codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INSUFFICIENT-BALANCE (err u101))
(define-constant ERR-POOL-NOT-FOUND (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-POOL-FULL (err u104))
(define-constant ERR-LOCK-PERIOD-INVALID (err u105))
(define-constant ERR-NO-REWARDS (err u106))
(define-constant ERR-STILL-LOCKED (err u107))
(define-constant ERR-EMERGENCY-SHUTDOWN (err u108))
(define-constant ERR-SLIPPAGE-TOO-HIGH (err u109))
(define-constant ERR-NO-POSITION (err u110))
(define-constant ERR-INVALID-PARAMETER (err u111))
(define-constant ERR-POOL-INACTIVE (err u112))

;; Global Caps & Limits
(define-constant MAX-POOL-ID u1000)
(define-constant MAX-TYPE-ID u100)
(define-constant MAX-STRATEGY-PARAM u1000000000) ;; 1,000,000,000
(define-constant MAX-LOCK-BLOCKS u525600)        ;; ~1 year in blocks
(define-constant MAX-NAME-LENGTH u64)

;; Core Governance & Protocol Vars
(define-data-var contract-owner principal tx-sender)
(define-data-var protocol-fee-rate uint u50)           ;; 0.5% in basis points
(define-data-var emergency-shutdown bool false)
(define-data-var min-stake-amount uint u1000000)       ;; Minimum stake (uSTX)
(define-data-var max-pool-size uint u1000000000000)    ;; Pool TVL ceiling (uSTX)

;; Protocol telemetry
(define-data-var total-protocol-fees uint u0)
(define-data-var total-unique-stakers uint u0)
(define-data-var total-tvl uint u0)
(define-data-var last-rebalance-height uint u0)

;; Data Models
(define-map pool-types 
  { type-id: uint }
  {
    name: (string-ascii 64),
    risk-level: uint,
    min-lock-period: uint,
    max-lock-period: uint,
    base-apy: uint,
    is-active: bool
  }
)

(define-map pools 
  { pool-id: uint } 
  { 
    type-id: uint,
    current-apy: uint,
    total-staked: uint,
    staker-count: uint,
    is-active: bool,
    last-update-height: uint,
    total-rewards-distributed: uint,
    strategy-params: (list 10 uint)
  }
)

(define-map user-positions
  { user: principal, pool-id: uint }
  {
    staked-amount: uint,
    pending-rewards: uint,
    stake-height: uint,
    lock-until: uint,
    last-claim-height: uint,
    boost-multiplier: uint,
    compound-rewards: bool
  }
)

(define-map user-stats
  { user: principal }
  {
    total-staked: uint,
    total-claimed-rewards: uint,
    pools-participated: uint,
    first-stake-height: uint,
    last-action-height: uint
  }
)

;; Validation Helpers
(define-private (validate-pool-id (pool-id uint))
  (< pool-id MAX-POOL-ID)
)

(define-private (validate-type-id (type-id uint))
  (< type-id MAX-TYPE-ID)
)

(define-private (validate-strategy-param (param uint))
  (< param MAX-STRATEGY-PARAM)
)

(define-private (validate-strategy-params (params (list 10 uint)))
  (fold and-helper (map validate-strategy-param params) true)
)

;; Helper function for folding boolean AND operations
(define-private (and-helper (a bool) (b bool))
  (and a b)
)

(define-private (validate-name (name (string-ascii 64)))
  (<= (len name) MAX-NAME-LENGTH)
)

;; Governance & Admin
(define-public (set-contract-owner (new-owner principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq new-owner tx-sender)) ERR-INVALID-PARAMETER)
    (var-set contract-owner new-owner)
    (ok true)
  )
)

(define-public (set-protocol-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-fee u1000) ERR-INVALID-PARAMETER) ;; Max 10%
    (var-set protocol-fee-rate new-fee)
    (ok true)
  )
)

(define-public (toggle-emergency-shutdown)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (var-set emergency-shutdown (not (var-get emergency-shutdown)))
    (ok true)
  )
)

;; Pool Lifecycle
(define-public (create-pool-type 
  (type-id uint) 
  (name (string-ascii 64))
  (risk-level uint)
  (min-lock uint)
  (max-lock uint)
  (base-apy uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (validate-type-id type-id) ERR-INVALID-PARAMETER)
    (asserts! (validate-name name) ERR-INVALID-PARAMETER)
    (asserts! (<= risk-level u10) ERR-INVALID-PARAMETER)
    (asserts! (< min-lock max-lock) ERR-INVALID-PARAMETER)
    (asserts! (<= max-lock MAX-LOCK-BLOCKS) ERR-INVALID-PARAMETER)
    (asserts! (<= base-apy u10000) ERR-INVALID-PARAMETER)
    
    (map-set pool-types
      { type-id: type-id }
      {
        name: name,
        risk-level: risk-level,
        min-lock-period: min-lock,
        max-lock-period: max-lock,
        base-apy: base-apy,
        is-active: true
      }
    )
    (ok true)
  )
)

(define-public (create-pool 
  (pool-id uint) 
  (type-id uint)
  (strategy-params (list 10 uint)))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (validate-pool-id pool-id) ERR-INVALID-PARAMETER)
    (asserts! (validate-type-id type-id) ERR-INVALID-PARAMETER)
    (asserts! (validate-strategy-params strategy-params) ERR-INVALID-PARAMETER)
    (asserts! (is-some (map-get? pool-types { type-id: type-id })) ERR-INVALID-PARAMETER)
    
    (let ((pool-type (unwrap! (map-get? pool-types { type-id: type-id }) ERR-INVALID-PARAMETER)))
      (map-set pools
        { pool-id: pool-id }
        {
          type-id: type-id,
          current-apy: (get base-apy pool-type),
          total-staked: u0,
          staker-count: u0,
          is-active: true,
          last-update-height: stacks-block-height,
          total-rewards-distributed: u0,
          strategy-params: strategy-params
        }
      )
      (ok true)
    )
  )
)

;; Staking & Rewards
(define-public (stake (pool-id uint) (amount uint) (lock-blocks uint))
  (begin
    (asserts! (validate-pool-id pool-id) ERR-INVALID-PARAMETER)
    (asserts! (<= lock-blocks MAX-LOCK-BLOCKS) ERR-INVALID-PARAMETER)
    
    (let (
      (pool (unwrap! (map-get? pools { pool-id: pool-id }) ERR-POOL-NOT-FOUND))
      (pool-type (unwrap! (map-get? pool-types { type-id: (get type-id pool) }) ERR-POOL-NOT-FOUND))
      (current-position (default-to 
        {
          staked-amount: u0,
          pending-rewards: u0,
          stake-height: stacks-block-height,
          lock-until: u0,
          last-claim-height: stacks-block-height,
          boost-multiplier: u100,
          compound-rewards: false
        }
        (map-get? user-positions { user: tx-sender, pool-id: pool-id })))
    )
      (asserts! (not (var-get emergency-shutdown)) ERR-EMERGENCY-SHUTDOWN)
      (asserts! (get is-active pool) ERR-POOL-INACTIVE)
      (asserts! (>= amount (var-get min-stake-amount)) ERR-INVALID-AMOUNT)
      (asserts! (<= (+ (get total-staked pool) amount) (var-get max-pool-size)) ERR-POOL-FULL)
      (asserts! 
        (and 
          (>= lock-blocks (get min-lock-period pool-type))
          (<= lock-blocks (get max-lock-period pool-type))
        )
        ERR-LOCK-PERIOD-INVALID
      )
      
      ;; Transfer STX to contract
      (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
      
      ;; Compute lock-based boost
      (let (
        (boost-multiplier (+ u100 (/ (* lock-blocks u100) (get max-lock-period pool-type))))
      )
        ;; Update position
        (map-set user-positions
          { user: tx-sender, pool-id: pool-id }
          {
            staked-amount: (+ (get staked-amount current-position) amount),
            pending-rewards: (get pending-rewards current-position),
            stake-height: stacks-block-height,
            lock-until: (+ stacks-block-height lock-blocks),
            last-claim-height: stacks-block-height,
            boost-multiplier: boost-multiplier,
            compound-rewards: (get compound-rewards current-position)
          }
        )
        
        ;; Update pool
        (map-set pools
          { pool-id: pool-id }
          (merge pool {
            total-staked: (+ (get total-staked pool) amount),
            staker-count: (if (is-eq (get staked-amount current-position) u0)
              (+ (get staker-count pool) u1)
              (get staker-count pool))
          })
        )
        
        ;; Global TVL
        (var-set total-tvl (+ (var-get total-tvl) amount))
        
        (ok true)
      )
    )
  )
)

(define-read-only (calculate-rewards (user principal) (pool-id uint))
  (let (
    (position (unwrap! (map-get? user-positions { user: user, pool-id: pool-id }) ERR-NO-POSITION))
    (pool (unwrap! (map-get? pools { pool-id: pool-id }) ERR-POOL-NOT-FOUND))
    (blocks-staked (- stacks-block-height (get last-claim-height position)))
    (base-amount (get staked-amount position))
  )
    (let (
      (base-rewards (* (* base-amount (get current-apy pool)) blocks-staked))
      (boosted-rewards (* base-rewards (get boost-multiplier position)))
      (compounded-rewards (if (get compound-rewards position)
        (+ boosted-rewards (* boosted-rewards (/ blocks-staked u52560)))
        boosted-rewards))
    )
      (ok (/ compounded-rewards u10000))
    )
  )
)

(define-public (claim-rewards (pool-id uint))
  (let (
    (position (unwrap! (map-get? user-positions { user: tx-sender, pool-id: pool-id }) ERR-NO-POSITION))
    (rewards (unwrap! (calculate-rewards tx-sender pool-id) ERR-NO-REWARDS))
  )
    (asserts! (not (var-get emergency-shutdown)) ERR-EMERGENCY-SHUTDOWN)
    (asserts! (> rewards u0) ERR-NO-REWARDS)
    
    (let (
      (fee (/ (* rewards (var-get protocol-fee-rate)) u10000))
      (net-rewards (- rewards fee))
    )
      ;; Distribute rewards (protocol retains fee)
      (try! (as-contract (stx-transfer? net-rewards tx-sender tx-sender)))
      (var-set total-protocol-fees (+ (var-get total-protocol-fees) fee))
      
      ;; Reset accrual window
      (map-set user-positions
        { user: tx-sender, pool-id: pool-id }
        (merge position {
          pending-rewards: u0,
          last-claim-height: stacks-block-height
        })
      )
      
      ;; Pool reward accounting
      (map-set pools
        { pool-id: pool-id }
        (merge (unwrap! (map-get? pools { pool-id: pool-id }) ERR-POOL-NOT-FOUND)
          { total-rewards-distributed: (+ (get total-rewards-distributed (unwrap! (map-get? pools { pool-id: pool-id }) ERR-POOL-NOT-FOUND)) rewards) }
        )
      )
      
      (ok rewards)
    )
  )
)

;; Rebalancing & Unstaking
(define-private (rebalance-pool (pool-id uint))
  (let (
    (pool (unwrap! (map-get? pools { pool-id: pool-id }) ERR-POOL-NOT-FOUND))
    (pool-type (unwrap! (map-get? pool-types { type-id: (get type-id pool) }) ERR-POOL-NOT-FOUND))
    (utilization-rate (/ (* (get total-staked pool) u10000) (var-get max-pool-size)))
  )
    (let (
      (new-apy (if (> utilization-rate u8000)
        (- (get base-apy pool-type) (/ (get base-apy pool-type) u4))  ;; dampen
        (+ (get base-apy pool-type) (/ (get base-apy pool-type) u4)))) ;; stimulate
    )
      (map-set pools
        { pool-id: pool-id }
        (merge pool {
          current-apy: new-apy,
          last-update-height: stacks-block-height
        })
      )
      (var-set last-rebalance-height stacks-block-height)
      (ok true)
    )
  )
)

(define-public (unstake (pool-id uint) (amount uint))
  (let (
    (position (unwrap! (map-get? user-positions { user: tx-sender, pool-id: pool-id }) ERR-NO-POSITION))
    (pool (unwrap! (map-get? pools { pool-id: pool-id }) ERR-POOL-NOT-FOUND))
  )
    (asserts! (<= amount (get staked-amount position)) ERR-INSUFFICIENT-BALANCE)
    (asserts! (>= stacks-block-height (get lock-until position)) ERR-STILL-LOCKED)
    
    (let (
      (penalty (if (< (- stacks-block-height (get stake-height position)) u52560)
        (/ amount u20) ;; 5% within first year
        u0))
      (withdrawal-amount (- amount penalty))
    )
      ;; Return funds
      (try! (as-contract (stx-transfer? withdrawal-amount tx-sender tx-sender)))
      
      ;; Update position
      (map-set user-positions
        { user: tx-sender, pool-id: pool-id }
        (merge position {
          staked-amount: (- (get staked-amount position) amount)
        })
      )
      
      ;; Update pool
      (map-set pools
        { pool-id: pool-id }
        (merge pool {
          total-staked: (- (get total-staked pool) amount)
        })
      )
      
      ;; TVL
      (var-set total-tvl (- (var-get total-tvl) amount))
      
      (ok withdrawal-amount)
    )
  )
)

;; Read-Only Analytics
(define-read-only (get-pool-info (pool-id uint))
  (ok (unwrap! (map-get? pools { pool-id: pool-id }) ERR-POOL-NOT-FOUND))
)

(define-read-only (get-pool-type-info (type-id uint))
  (ok (unwrap! (map-get? pool-types { type-id: type-id }) ERR-POOL-NOT-FOUND))
)

(define-read-only (get-user-position (user principal) (pool-id uint))
  (ok (unwrap! (map-get? user-positions { user: user, pool-id: pool-id }) ERR-NO-POSITION))
)

(define-read-only (get-user-stats (user principal))
  (ok (default-to
    {
      total-staked: u0,
      total-claimed-rewards: u0,
      pools-participated: u0,
      first-stake-height: u0,
      last-action-height: u0
    }
    (map-get? user-stats { user: user })))
)

(define-read-only (get-protocol-stats)
  (ok {
    total-tvl: (var-get total-tvl),
    total-protocol-fees: (var-get total-protocol-fees),
    total-unique-stakers: (var-get total-unique-stakers),
    last-rebalance-height: (var-get last-rebalance-height),
    emergency-shutdown: (var-get emergency-shutdown),
    protocol-fee-rate: (var-get protocol-fee-rate)
  })
)

(define-read-only (calculate-effective-apy (user principal) (pool-id uint))
  (let (
    (position (unwrap! (map-get? user-positions { user: user, pool-id: pool-id }) ERR-NO-POSITION))
    (pool (unwrap! (map-get? pools { pool-id: pool-id }) ERR-POOL-NOT-FOUND))
  )
    (ok (/ (* (get current-apy pool) (get boost-multiplier position)) u100))
  )
)

;; Historical Metrics
(define-map historical-metrics
  { pool-id: uint, height: uint }
  {
    tvl: uint,
    apy: uint,
    staker-count: uint,
    rewards-distributed: uint
  }
)

(define-public (record-metrics (pool-id uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (validate-pool-id pool-id) ERR-INVALID-PARAMETER)
    
    (let (
      (pool (unwrap! (map-get? pools { pool-id: pool-id }) ERR-POOL-NOT-FOUND))
    )
      (map-set historical-metrics
        { pool-id: pool-id, height: stacks-block-height }
        {
          tvl: (get total-staked pool),
          apy: (get current-apy pool),
          staker-count: (get staker-count pool),
          rewards-distributed: (get total-rewards-distributed pool)
        }
      )
      (ok true)
    )
  )
)

(define-read-only (get-historical-metrics (pool-id uint) (height uint))
  (ok (unwrap! 
    (map-get? historical-metrics { pool-id: pool-id, height: height })
    ERR-POOL-NOT-FOUND))
)

;; Performance & Risk Views
(define-read-only (analyze-user-performance (user principal) (pool-id uint))
  (let (
    (position (unwrap! (map-get? user-positions { user: user, pool-id: pool-id }) ERR-NO-POSITION))
    (pool (unwrap! (map-get? pools { pool-id: pool-id }) ERR-POOL-NOT-FOUND))
    (blocks-staked (- stacks-block-height (get stake-height position)))
  )
    (ok {
      staked-amount: (get staked-amount position),
      time-in-pool: blocks-staked,
      effective-apy: (/ (* (get current-apy pool) (get boost-multiplier position)) u100),
      lock-remaining: (if (> (get lock-until position) stacks-block-height)
        (- (get lock-until position) stacks-block-height)
        u0),
      compound-enabled: (get compound-rewards position)
    })
  )
)

(define-read-only (check-pool-health (pool-id uint))
  (let (
    (pool (unwrap! (map-get? pools { pool-id: pool-id }) ERR-POOL-NOT-FOUND))
    (utilization-rate (/ (* (get total-staked pool) u10000) (var-get max-pool-size)))
  )
    (ok {
      is-active: (get is-active pool),
      utilization-rate: utilization-rate,
      needs-rebalance: (> (- stacks-block-height (get last-update-height pool)) u1440),
      total-stakers: (get staker-count pool),
      health-status: (if (> utilization-rate u9500)
        "critical"
        (if (> utilization-rate u8000)
          "warning"
          "healthy"))
    })
  )
)

;; Math Utility
(define-private (get-absolute-value (n int))
  (if (< n 0)
    (* n -1)
    n)
)

;; Risk Assessment
(define-read-only (assess-pool-risk (pool-id uint))
  (let (
    (pool (unwrap! (map-get? pools { pool-id: pool-id }) ERR-POOL-NOT-FOUND))
    (pool-type (unwrap! (map-get? pool-types { type-id: (get type-id pool) }) ERR-POOL-NOT-FOUND))
    (current-apy (get current-apy pool))
    (base-apy (get base-apy pool-type))
  )
    (ok {
      base-risk: (get risk-level pool-type),
      utilization-risk: (/ (* (get total-staked pool) u100) (var-get max-pool-size)),
      apy-volatility: (if (> current-apy base-apy)
                        (- current-apy base-apy)
                        (- base-apy current-apy)),
      recommended-lock-period: (get min-lock-period pool-type)
    })
  )
)