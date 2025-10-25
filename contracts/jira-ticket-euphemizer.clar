;; title: jira-ticket-euphemizer
;; version: 1.0.0
;; summary: Transforms candid status updates into professional standup language
;; description: A smart contract that converts honest progress descriptions into
;;              impressive-sounding architectural terminology for daily standups.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_PHRASE_NOT_FOUND (err u101))
(define-constant ERR_PHRASE_EXISTS (err u102))
(define-constant ERR_INVALID_INPUT (err u103))
(define-constant ERR_PHRASE_TOO_LONG (err u104))
(define-constant MAX_PHRASE_LENGTH u500)

;; Data Variables
(define-data-var phrase-counter uint u0)
(define-data-var total-transformations uint u0)
(define-data-var contract-enabled bool true)

;; Data Maps
;; Store original phrases mapped to professional equivalents
(define-map phrase-transformations
    { phrase-id: uint }
    {
        original: (string-ascii 500),
        transformed: (string-ascii 500),
        usage-count: uint,
        created-by: principal,
        created-at: uint
    }
)

;; Map original phrases to their IDs for quick lookup
(define-map phrase-lookup
    { original-phrase: (string-ascii 500) }
    { phrase-id: uint }
)

;; Track user transformation history
(define-map user-transformations
    { user: principal }
    { total-uses: uint, last-used: uint }
)

;; Predefined professional phrase mappings
(define-map predefined-phrases
    { key: (string-ascii 100) }
    { value: (string-ascii 500) }
)

;; Initialize predefined phrase transformations
(map-set predefined-phrases { key: "still stuck" } 
    { value: "exploring alternative architectural approaches" })
(map-set predefined-phrases { key: "no progress" } 
    { value: "conducting comprehensive technical research" })
(map-set predefined-phrases { key: "didn't start" } 
    { value: "finalizing prerequisite strategic planning" })
(map-set predefined-phrases { key: "fixing bugs" } 
    { value: "optimizing system resilience and stability" })
(map-set predefined-phrases { key: "reading docs" } 
    { value: "deepening domain expertise through technical literature" })
(map-set predefined-phrases { key: "code review" } 
    { value: "performing critical architectural analysis" })
(map-set predefined-phrases { key: "meeting" } 
    { value: "engaging in cross-functional stakeholder alignment" })
(map-set predefined-phrases { key: "waiting" } 
    { value: "monitoring upstream dependency resolution" })

;; Public Functions

;; Transform a candid status into professional language
(define-public (transform-status (original (string-ascii 500)))
    (let
        (
            (lookup-result (map-get? phrase-lookup { original-phrase: original }))
            (predefined-key (if (<= (len original) u100) (unwrap-panic (as-max-len? original u100)) ""))
            (predefined-result (if (> (len predefined-key) u0) 
                (map-get? predefined-phrases { key: predefined-key }) none))
            (user-stats (default-to { total-uses: u0, last-used: u0 } 
                (map-get? user-transformations { user: tx-sender })))
        )
        ;; Check if contract is enabled
        (asserts! (var-get contract-enabled) ERR_UNAUTHORIZED)
        
        ;; Validate input length
        (asserts! (> (len original) u0) ERR_INVALID_INPUT)
        (asserts! (<= (len original) MAX_PHRASE_LENGTH) ERR_PHRASE_TOO_LONG)
        
        ;; Update user stats
        (map-set user-transformations
            { user: tx-sender }
            { 
                total-uses: (+ (get total-uses user-stats) u1),
                last-used: burn-block-height
            }
        )
        
        ;; Update global counter
        (var-set total-transformations (+ (var-get total-transformations) u1))
        
        ;; Return transformation
        (if (is-some lookup-result)
            (let
                (
                    (phrase-id (get phrase-id (unwrap-panic lookup-result)))
                    (phrase-data (unwrap-panic (map-get? phrase-transformations 
                        { phrase-id: phrase-id })))
                )
                ;; Update usage count
                (map-set phrase-transformations
                    { phrase-id: phrase-id }
                    (merge phrase-data { usage-count: (+ (get usage-count phrase-data) u1) })
                )
                (ok (get transformed phrase-data))
            )
            ;; Check predefined phrases
            (if (is-some predefined-result)
                (ok (get value (unwrap-panic predefined-result)))
                ;; Default transformation
                (ok "conducting in-depth analysis of implementation strategies")
            )
        )
    )
)

;; Add a custom phrase transformation (owner only)
(define-public (add-phrase-mapping 
    (original (string-ascii 500)) 
    (transformed (string-ascii 500)))
    (let
        (
            (new-id (+ (var-get phrase-counter) u1))
            (existing (map-get? phrase-lookup { original-phrase: original }))
        )
        ;; Only contract owner can add phrases
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        
        ;; Check phrase doesn't already exist
        (asserts! (is-none existing) ERR_PHRASE_EXISTS)
        
        ;; Validate inputs
        (asserts! (and (> (len original) u0) (> (len transformed) u0)) ERR_INVALID_INPUT)
        (asserts! (and (<= (len original) MAX_PHRASE_LENGTH) 
                      (<= (len transformed) MAX_PHRASE_LENGTH)) ERR_PHRASE_TOO_LONG)
        
        ;; Store the mapping
        (map-set phrase-transformations
            { phrase-id: new-id }
            {
                original: original,
                transformed: transformed,
                usage-count: u0,
                created-by: tx-sender,
                created-at: burn-block-height
            }
        )
        
        ;; Create lookup entry
        (map-set phrase-lookup
            { original-phrase: original }
            { phrase-id: new-id }
        )
        
        ;; Increment counter
        (var-set phrase-counter new-id)
        
        (ok new-id)
    )
)

;; Toggle contract enabled state (owner only)
(define-public (set-contract-enabled (enabled bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set contract-enabled enabled)
        (ok enabled)
    )
)

;; Read-Only Functions

;; Get phrase transformation by ID
(define-read-only (get-phrase-by-id (phrase-id uint))
    (map-get? phrase-transformations { phrase-id: phrase-id })
)

;; Get phrase ID by original text
(define-read-only (get-phrase-id (original (string-ascii 500)))
    (map-get? phrase-lookup { original-phrase: original })
)

;; Get predefined phrase transformation
(define-read-only (get-predefined-phrase (key (string-ascii 100)))
    (map-get? predefined-phrases { key: key })
)

;; Get user transformation statistics
(define-read-only (get-user-stats (user principal))
    (map-get? user-transformations { user: user })
)

;; Get total number of custom phrases
(define-read-only (get-phrase-count)
    (ok (var-get phrase-counter))
)

;; Get total transformations performed
(define-read-only (get-total-transformations)
    (ok (var-get total-transformations))
)

;; Check if contract is enabled
(define-read-only (is-contract-enabled)
    (ok (var-get contract-enabled))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok CONTRACT_OWNER)
)

