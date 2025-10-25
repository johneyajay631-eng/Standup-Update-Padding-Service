;; title: blocker-excuse-randomizer
;; version: 1.0.0
;; summary: Generates realistic-sounding dependencies to justify project delays
;; description: A smart contract that provides plausible technical blockers and
;;              dependency excuses for when you need extra time on tasks.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_EXCUSE_NOT_FOUND (err u201))
(define-constant ERR_INVALID_CATEGORY (err u202))
(define-constant ERR_EXCUSE_EXISTS (err u203))
(define-constant ERR_INVALID_INPUT (err u204))
(define-constant MAX_EXCUSE_LENGTH u1000)

;; Excuse Categories
(define-constant CATEGORY_INFRASTRUCTURE u1)
(define-constant CATEGORY_DEPENDENCIES u2)
(define-constant CATEGORY_ENVIRONMENT u3)
(define-constant CATEGORY_INTEGRATION u4)
(define-constant CATEGORY_SECURITY u5)

;; Data Variables
(define-data-var excuse-counter uint u0)
(define-data-var total-excuses-generated uint u0)
(define-data-var randomness-seed uint u0)
(define-data-var contract-active bool true)

;; Data Maps

;; Store all excuses by ID
(define-map blocker-excuses
    { excuse-id: uint }
    {
        category: uint,
        excuse-text: (string-ascii 1000),
        severity: uint,
        usage-count: uint,
        added-by: principal,
        added-at: uint
    }
)

;; Track excuses by category for filtering
(define-map category-excuses
    { category: uint, index: uint }
    { excuse-id: uint }
)

;; Count excuses per category
(define-map category-counts
    { category: uint }
    { count: uint }
)

;; User usage statistics
(define-map user-excuse-stats
    { user: principal }
    {
        total-generated: uint,
        last-generated: uint,
        favorite-category: uint
    }
)

;; Excuse history for accountability
(define-map excuse-history
    { user: principal, timestamp: uint }
    { excuse-id: uint, category: uint }
)

;; Initialize predefined excuses
;; Infrastructure excuses
(map-set blocker-excuses { excuse-id: u1 }
    { category: CATEGORY_INFRASTRUCTURE, 
      excuse-text: "Critical database migration pending approval from DevOps team",
      severity: u8, usage-count: u0, added-by: CONTRACT_OWNER, added-at: u0 })
(map-set blocker-excuses { excuse-id: u2 }
    { category: CATEGORY_INFRASTRUCTURE,
      excuse-text: "Staging environment experiencing intermittent connectivity issues",
      severity: u7, usage-count: u0, added-by: CONTRACT_OWNER, added-at: u0 })
(map-set blocker-excuses { excuse-id: u3 }
    { category: CATEGORY_INFRASTRUCTURE,
      excuse-text: "CI/CD pipeline requires configuration updates before deployment",
      severity: u6, usage-count: u0, added-by: CONTRACT_OWNER, added-at: u0 })

;; Dependency excuses
(map-set blocker-excuses { excuse-id: u4 }
    { category: CATEGORY_DEPENDENCIES,
      excuse-text: "Waiting for upstream API specification changes from partner team",
      severity: u9, usage-count: u0, added-by: CONTRACT_OWNER, added-at: u0 })
(map-set blocker-excuses { excuse-id: u5 }
    { category: CATEGORY_DEPENDENCIES,
      excuse-text: "Third-party library upgrade blocked by breaking changes in v2.0",
      severity: u8, usage-count: u0, added-by: CONTRACT_OWNER, added-at: u0 })
(map-set blocker-excuses { excuse-id: u6 }
    { category: CATEGORY_DEPENDENCIES,
      excuse-text: "Awaiting security audit completion for new authentication module",
      severity: u10, usage-count: u0, added-by: CONTRACT_OWNER, added-at: u0 })

;; Environment excuses
(map-set blocker-excuses { excuse-id: u7 }
    { category: CATEGORY_ENVIRONMENT,
      excuse-text: "Local development environment requires Docker configuration updates",
      severity: u5, usage-count: u0, added-by: CONTRACT_OWNER, added-at: u0 })
(map-set blocker-excuses { excuse-id: u8 }
    { category: CATEGORY_ENVIRONMENT,
      excuse-text: "SSL certificates need renewal before testing can proceed",
      severity: u7, usage-count: u0, added-by: CONTRACT_OWNER, added-at: u0 })

;; Integration excuses
(map-set blocker-excuses { excuse-id: u9 }
    { category: CATEGORY_INTEGRATION,
      excuse-text: "Microservices communication protocol needs architectural review",
      severity: u9, usage-count: u0, added-by: CONTRACT_OWNER, added-at: u0 })
(map-set blocker-excuses { excuse-id: u10 }
    { category: CATEGORY_INTEGRATION,
      excuse-text: "Legacy system integration requires additional abstraction layer",
      severity: u8, usage-count: u0, added-by: CONTRACT_OWNER, added-at: u0 })

;; Security excuses
(map-set blocker-excuses { excuse-id: u11 }
    { category: CATEGORY_SECURITY,
      excuse-text: "Penetration testing revealed vulnerabilities requiring remediation",
      severity: u10, usage-count: u0, added-by: CONTRACT_OWNER, added-at: u0 })
(map-set blocker-excuses { excuse-id: u12 }
    { category: CATEGORY_SECURITY,
      excuse-text: "GDPR compliance review needed before feature can be released",
      severity: u10, usage-count: u0, added-by: CONTRACT_OWNER, added-at: u0 })

;; Set initial counter
(var-set excuse-counter u12)

;; Public Functions

;; Generate a random excuse using block height as entropy
(define-public (generate-excuse)
    (let
        (
            (current-seed (var-get randomness-seed))
            (new-seed (+ current-seed burn-block-height))
            (excuse-count (var-get excuse-counter))
            (selected-id (+ (mod new-seed excuse-count) u1))
            (excuse-data (unwrap! (map-get? blocker-excuses { excuse-id: selected-id }) 
                ERR_EXCUSE_NOT_FOUND))
            (user-stats (default-to 
                { total-generated: u0, last-generated: u0, favorite-category: u0 }
                (map-get? user-excuse-stats { user: tx-sender })))
        )
        ;; Check if contract is active
        (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
        
        ;; Update randomness seed
        (var-set randomness-seed new-seed)
        
        ;; Update global counter
        (var-set total-excuses-generated (+ (var-get total-excuses-generated) u1))
        
        ;; Update usage count for this excuse
        (map-set blocker-excuses
            { excuse-id: selected-id }
            (merge excuse-data { usage-count: (+ (get usage-count excuse-data) u1) })
        )
        
        ;; Update user stats
        (map-set user-excuse-stats
            { user: tx-sender }
            {
                total-generated: (+ (get total-generated user-stats) u1),
                last-generated: burn-block-height,
                favorite-category: (get category excuse-data)
            }
        )
        
        ;; Record in history
        (map-set excuse-history
            { user: tx-sender, timestamp: burn-block-height }
            { excuse-id: selected-id, category: (get category excuse-data) }
        )
        
        (ok (get excuse-text excuse-data))
    )
)

;; Generate excuse from specific category
(define-public (generate-excuse-by-category (category uint))
    (let
        (
            (current-seed (var-get randomness-seed))
            (new-seed (+ current-seed burn-block-height))
            (excuse-count (var-get excuse-counter))
        )
        ;; Validate category
        (asserts! (and (>= category u1) (<= category u5)) ERR_INVALID_CATEGORY)
        (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
        
        ;; Update seed
        (var-set randomness-seed new-seed)
        
        ;; Simple category-based selection (in real implementation, would filter by category)
        (let
            (
                (base-id (* (- category u1) u3))
                (offset (mod new-seed u3))
                (selected-id (+ base-id offset u1))
                (excuse-data (unwrap! (map-get? blocker-excuses { excuse-id: selected-id })
                    ERR_EXCUSE_NOT_FOUND))
            )
            
            ;; Update counters
            (var-set total-excuses-generated (+ (var-get total-excuses-generated) u1))
            (map-set blocker-excuses
                { excuse-id: selected-id }
                (merge excuse-data { usage-count: (+ (get usage-count excuse-data) u1) })
            )
            
            (ok (get excuse-text excuse-data))
        )
    )
)

;; Add custom excuse (owner only)
(define-public (add-custom-excuse 
    (category uint)
    (excuse-text (string-ascii 1000))
    (severity uint))
    (let
        (
            (new-id (+ (var-get excuse-counter) u1))
        )
        ;; Only owner can add
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        
        ;; Validate inputs
        (asserts! (and (>= category u1) (<= category u5)) ERR_INVALID_CATEGORY)
        (asserts! (> (len excuse-text) u0) ERR_INVALID_INPUT)
        (asserts! (and (>= severity u1) (<= severity u10)) ERR_INVALID_INPUT)
        
        ;; Store excuse
        (map-set blocker-excuses
            { excuse-id: new-id }
            {
                category: category,
                excuse-text: excuse-text,
                severity: severity,
                usage-count: u0,
                added-by: tx-sender,
                added-at: burn-block-height
            }
        )
        
        ;; Update counter
        (var-set excuse-counter new-id)
        
        (ok new-id)
    )
)

;; Toggle contract active state (owner only)
(define-public (set-contract-active (active bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set contract-active active)
        (ok active)
    )
)

;; Read-Only Functions

;; Get excuse by ID
(define-read-only (get-excuse-by-id (excuse-id uint))
    (map-get? blocker-excuses { excuse-id: excuse-id })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
    (map-get? user-excuse-stats { user: user })
)

;; Get excuse from history
(define-read-only (get-excuse-history (user principal) (timestamp uint))
    (map-get? excuse-history { user: user, timestamp: timestamp })
)

;; Get total excuses count
(define-read-only (get-total-excuses)
    (ok (var-get excuse-counter))
)

;; Get total generated count
(define-read-only (get-total-generated)
    (ok (var-get total-excuses-generated))
)

;; Check if contract is active
(define-read-only (is-contract-active)
    (ok (var-get contract-active))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok CONTRACT_OWNER)
)

;; Get current randomness seed (for testing)
(define-read-only (get-randomness-seed)
    (ok (var-get randomness-seed))
)

