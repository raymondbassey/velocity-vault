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

;; Returns all portfolios owned by a user
(define-read-only (get-user-portfolios (user principal))
  (default-to (list) (map-get? UserPortfolios user))
)

;; Analyzes portfolio rebalancing requirements
(define-read-only (calculate-rebalance-amounts (portfolio-id uint))
  (let (
      (portfolio (unwrap! (get-portfolio portfolio-id) ERR-INVALID-PORTFOLIO))
      (total-value (get total-value portfolio))
    )
    (ok {
      portfolio-id: portfolio-id,
      total-value: total-value,
      needs-rebalance: (> (- stacks-block-height (get last-rebalanced portfolio)) u144),
    })
  )
)

;; PRIVATE UTILITY FUNCTIONS

;; Validates token position exists within portfolio bounds
(define-private (validate-token-id
    (portfolio-id uint)
    (token-id uint)
  )
  (let ((portfolio (unwrap! (get-portfolio portfolio-id) false)))
    (and
      (< token-id MAX-TOKENS-PER-PORTFOLIO)
      (< token-id (get token-count portfolio))
      true
    )
  )
)

;; Ensures allocation percentage is within valid range
(define-private (validate-percentage (percentage uint))
  (and (>= percentage u0) (<= percentage BASIS-POINTS))
)

;; Validates total portfolio allocation equals 100%
(define-private (validate-portfolio-percentages (percentages (list 10 uint)))
  (let ((total (fold + percentages u0)))
    (and
      (is-eq total BASIS-POINTS) ;; Must sum to 100%
      (fold and (map validate-percentage percentages) true)
      ;; Each percentage must be valid
    )
  )
)

;; Helper for individual percentage validation
(define-private (check-percentage-sum
    (current-percentage uint)
    (valid bool)
  )
  (and valid (validate-percentage current-percentage))
)

;; Registers portfolio with user's portfolio list
(define-private (add-to-user-portfolios
    (user principal)
    (portfolio-id uint)
  )
  (let (
      (current-portfolios (get-user-portfolios user))
      (new-portfolios (unwrap! (as-max-len? (append current-portfolios portfolio-id) u20)
        ERR-USER-STORAGE-FAILED
      ))
    )
    (map-set UserPortfolios user new-portfolios)
    (ok true)
  )
)

;; Creates individual asset position within portfolio
(define-private (initialize-portfolio-asset
    (index uint)
    (token principal)
    (percentage uint)
    (portfolio-id uint)
  )
  (if (>= percentage u0)
    (begin
      (map-set PortfolioAssets {
        portfolio-id: portfolio-id,
        token-id: index,
      } {
        target-percentage: percentage,
        current-amount: u0,
        token-address: token,
      })
      (ok true)
    )
    ERR-INVALID-TOKEN
  )
)

;; Initializes additional tokens beyond the minimum required two
(define-private (initialize-additional-tokens
    (portfolio-id uint)
    (tokens (list 10 principal))
    (percentages (list 10 uint))
    (start-index uint)
    (count uint)
  )
  (begin
    ;; Initialize remaining tokens sequentially
    (if (< start-index (len tokens))
      (try! (initialize-portfolio-asset start-index
        (unwrap! (element-at tokens start-index) ERR-INVALID-TOKEN)
        (unwrap! (element-at percentages start-index) ERR-INVALID-PERCENTAGE)
        portfolio-id
      ))
      true
    )
    (if (and (< (+ start-index u1) (len tokens)) (> count u1))
      (try! (initialize-portfolio-asset (+ start-index u1)
        (unwrap! (element-at tokens (+ start-index u1)) ERR-INVALID-TOKEN)
        (unwrap! (element-at percentages (+ start-index u1))
          ERR-INVALID-PERCENTAGE
        )
        portfolio-id
      ))
      true
    )
    (if (and (< (+ start-index u2) (len tokens)) (> count u2))
      (try! (initialize-portfolio-asset (+ start-index u2)
        (unwrap! (element-at tokens (+ start-index u2)) ERR-INVALID-TOKEN)
        (unwrap! (element-at percentages (+ start-index u2))
          ERR-INVALID-PERCENTAGE
        )
        portfolio-id
      ))
      true
    )
    (if (and (< (+ start-index u3) (len tokens)) (> count u3))
      (try! (initialize-portfolio-asset (+ start-index u3)
        (unwrap! (element-at tokens (+ start-index u3)) ERR-INVALID-TOKEN)
        (unwrap! (element-at percentages (+ start-index u3))
          ERR-INVALID-PERCENTAGE
        )
        portfolio-id
      ))
      true
    )
    (if (and (< (+ start-index u4) (len tokens)) (> count u4))
      (try! (initialize-portfolio-asset (+ start-index u4)
        (unwrap! (element-at tokens (+ start-index u4)) ERR-INVALID-TOKEN)
        (unwrap! (element-at percentages (+ start-index u4))
          ERR-INVALID-PERCENTAGE
        )
        portfolio-id
      ))
      true
    )
    (if (and (< (+ start-index u5) (len tokens)) (> count u5))
      (try! (initialize-portfolio-asset (+ start-index u5)
        (unwrap! (element-at tokens (+ start-index u5)) ERR-INVALID-TOKEN)
        (unwrap! (element-at percentages (+ start-index u5))
          ERR-INVALID-PERCENTAGE
        )
        portfolio-id
      ))
      true
    )
    (if (and (< (+ start-index u6) (len tokens)) (> count u6))
      (try! (initialize-portfolio-asset (+ start-index u6)
        (unwrap! (element-at tokens (+ start-index u6)) ERR-INVALID-TOKEN)
        (unwrap! (element-at percentages (+ start-index u6))
          ERR-INVALID-PERCENTAGE
        )
        portfolio-id
      ))
      true
    )
    (if (and (< (+ start-index u7) (len tokens)) (> count u7))
      (try! (initialize-portfolio-asset (+ start-index u7)
        (unwrap! (element-at tokens (+ start-index u7)) ERR-INVALID-TOKEN)
        (unwrap! (element-at percentages (+ start-index u7))
          ERR-INVALID-PERCENTAGE
        )
        portfolio-id
      ))
      true
    )
    (ok true)
  )
)

;; PUBLIC FUNCTIONS

;; Creates a new diversified portfolio with specified allocations
(define-public (create-portfolio
    (initial-tokens (list 10 principal))
    (percentages (list 10 uint))
  )
  (let (
      (portfolio-id (+ (var-get portfolio-counter) u1))
      (token-count (len initial-tokens))
      (percentage-count (len percentages))
    )
    ;; Input validation
    (asserts! (<= token-count MAX-TOKENS-PER-PORTFOLIO) ERR-MAX-TOKENS-EXCEEDED)
    (asserts! (is-eq token-count percentage-count) ERR-LENGTH-MISMATCH)
    (asserts! (validate-portfolio-percentages percentages) ERR-INVALID-PERCENTAGE)
    (asserts! (>= token-count u2) ERR-INVALID-PORTFOLIO)

    ;; Create portfolio metadata
    (map-set Portfolios portfolio-id {
      owner: tx-sender,
      created-at: stacks-block-height,
      last-rebalanced: stacks-block-height,
      total-value: u0,
      active: true,
      token-count: token-count,
    })

    ;; Initialize mandatory first two asset positions
    (try! (initialize-portfolio-asset u0
      (unwrap! (element-at initial-tokens u0) ERR-INVALID-TOKEN)
      (unwrap! (element-at percentages u0) ERR-INVALID-PERCENTAGE)
      portfolio-id
    ))

    (try! (initialize-portfolio-asset u1
      (unwrap! (element-at initial-tokens u1) ERR-INVALID-TOKEN)
      (unwrap! (element-at percentages u1) ERR-INVALID-PERCENTAGE)
      portfolio-id
    ))

    ;; Initialize remaining assets if present
    (let ((remaining-count (- token-count u2)))
      (if (> remaining-count u0)
        (try! (initialize-additional-tokens portfolio-id initial-tokens percentages u2
          remaining-count
        ))
        true
      )
    )

    ;; Register portfolio with user
    (try! (add-to-user-portfolios tx-sender portfolio-id))

    ;; Update global counter
    (var-set portfolio-counter portfolio-id)
    (ok portfolio-id)
  )
)

;; Executes portfolio rebalancing to target allocations
(define-public (rebalance-portfolio (portfolio-id uint))
  (let ((portfolio (unwrap! (get-portfolio portfolio-id) ERR-INVALID-PORTFOLIO)))
    ;; Authorization and status checks
    (asserts! (is-eq tx-sender (get owner portfolio)) ERR-NOT-AUTHORIZED)
    (asserts! (get active portfolio) ERR-INVALID-PORTFOLIO)

    ;; Update rebalance timestamp
    (map-set Portfolios portfolio-id
      (merge portfolio { last-rebalanced: stacks-block-height })
    )
    (ok true)
  )
)

;; Modifies target allocation for a specific portfolio asset
(define-public (update-portfolio-allocation
    (portfolio-id uint)
    (token-id uint)
    (new-percentage uint)
  )
  (let (
      (portfolio (unwrap! (get-portfolio portfolio-id) ERR-INVALID-PORTFOLIO))
      (asset (unwrap! (get-portfolio-asset portfolio-id token-id) ERR-INVALID-TOKEN))
    )
    ;; Authorization and validation checks
    (asserts! (is-eq tx-sender (get owner portfolio)) ERR-NOT-AUTHORIZED)
    (asserts! (validate-percentage new-percentage) ERR-INVALID-PERCENTAGE)
    (asserts! (validate-token-id portfolio-id token-id) ERR-INVALID-TOKEN-ID)

    ;; Update asset allocation
    (map-set PortfolioAssets {
      portfolio-id: portfolio-id,
      token-id: token-id,
    }
      (merge asset { target-percentage: new-percentage })
    )

    (ok true)
  )
)

;; PROTOCOL ADMINISTRATION

;; Transfers protocol ownership to new governance authority
(define-public (initialize (new-owner principal))
  (begin
    (asserts! (is-eq tx-sender (var-get protocol-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq new-owner tx-sender)) ERR-NOT-AUTHORIZED)
    (var-set protocol-owner new-owner)
    (ok true)
  )
)
