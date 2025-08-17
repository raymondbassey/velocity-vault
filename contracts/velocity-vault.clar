;; Title: VelocityVault - Adaptive Multi-Asset Treasury Protocol
;;
;; Summary: 
;; A cutting-edge decentralized treasury management system that empowers users to
;; create intelligent, self-adjusting investment portfolios secured by Bitcoin's
;; immutable ledger through Stacks Layer 2 infrastructure.
;;
;; Description:
;; VelocityVault revolutionizes digital asset management by introducing autonomous
;; portfolio intelligence directly into the Bitcoin ecosystem. This protocol delivers:
;;
;; - Algorithmic portfolio optimization with real-time market responsiveness
;; - Zero-custody architecture ensuring complete user asset sovereignty  
;; - Bitcoin-secured settlement finality via Stacks Layer 2 integration
;; - Gas-efficient multi-token swapping through advanced AMM aggregation
;; - Enterprise-grade multi-signature treasury governance
;; - Regulatory-compliant allocation tracking with immutable audit capabilities
;;
;; Built for the next generation of Bitcoin-native finance, VelocityVault bridges
;; traditional portfolio theory with decentralized execution, enabling sophisticated
;; investment strategies while preserving Bitcoin's trustless security guarantees.

;; ERROR CONSTANTS
(define-constant ERR-NOT-AUTHORIZED (err u100)) ;; Caller lacks required permissions
(define-constant ERR-INVALID-PORTFOLIO (err u101)) ;; Portfolio not found or inactive
(define-constant ERR-INSUFFICIENT-BALANCE (err u102)) ;; Token balance below required amount
(define-constant ERR-INVALID-TOKEN (err u103)) ;; Token contract not supported
(define-constant ERR-REBALANCE-FAILED (err u104)) ;; Rebalancing operation failed
(define-constant ERR-PORTFOLIO-EXISTS (err u105)) ;; Portfolio ID already in use
(define-constant ERR-INVALID-PERCENTAGE (err u106)) ;; Allocation outside valid range
(define-constant ERR-MAX-TOKENS-EXCEEDED (err u107)) ;; Portfolio token limit exceeded
(define-constant ERR-LENGTH-MISMATCH (err u108)) ;; Input arrays have different lengths
(define-constant ERR-USER-STORAGE-FAILED (err u109)) ;; User data update failed
(define-constant ERR-INVALID-TOKEN-ID (err u110)) ;; Token position does not exist

;; PROTOCOL CONFIGURATION
(define-data-var protocol-owner principal tx-sender) ;; Protocol governance authority
(define-data-var portfolio-counter uint u0) ;; Sequential portfolio identifier
(define-data-var protocol-fee uint u25) ;; Protocol fee: 0.25% (25 basis points)

;; DOMAIN CONSTANTS
(define-constant MAX-TOKENS-PER-PORTFOLIO u10) ;; Maximum assets per portfolio
(define-constant BASIS-POINTS u10000) ;; Percentage precision: 100% = 10,000

;; CORE DATA STRUCTURES

;; Portfolio metadata and state tracking
(define-map Portfolios
  uint ;; Portfolio unique identifier
  {
    owner: principal, ;; Portfolio owner address
    created-at: uint, ;; Creation block height
    last-rebalanced: uint, ;; Last rebalance block
    total-value: uint, ;; Total USD value (scaled by 100)
    active: bool, ;; Portfolio operational status
    token-count: uint, ;; Number of constituent assets
  }
)

;; Individual asset allocations within portfolios
(define-map PortfolioAssets
  {
    portfolio-id: uint,
    token-id: uint,
  } ;; Composite identifier
  {
    target-percentage: uint, ;; Target allocation (basis points)
    current-amount: uint, ;; Current token quantity
    token-address: principal, ;; SIP-010 token contract
  }
)

;; User-owned portfolio registry
(define-map UserPortfolios
  principal ;; User wallet address
  (list 20 uint) ;; Owned portfolio IDs
)

;; READ-ONLY FUNCTIONS

;; Retrieves complete portfolio information
(define-read-only (get-portfolio (portfolio-id uint))
  (map-get? Portfolios portfolio-id)
)

;; Fetches specific asset data within a portfolio
(define-read-only (get-portfolio-asset
    (portfolio-id uint)
    (token-id uint)
  )
  (map-get? PortfolioAssets {
    portfolio-id: portfolio-id,
    token-id: token-id,
  })
)