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