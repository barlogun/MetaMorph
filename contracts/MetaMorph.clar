;; Title: MetaMorph Protocol
;; 
;; Summary: A Bitcoin Layer 2 cross-game asset interoperability protocol
;;
;; Description:
;; MetaMorph Protocol establishes a trustless infrastructure for gaming NFTs
;; to seamlessly transform and traverse across different gaming metaverses on
;; Stacks. By leveraging Bitcoin's security through Stacks Layer 2, this
;; protocol enables game developers to create interoperable digital assets
;; with verifiable provenance, programmable royalties, and dynamic cross-game
;; representations.
;;
;; Core Features:
;; - Decentralized game registry with developer verification
;; - NFT asset registration with Bitcoin-secured provenance
;; - Dynamic trait and capability system for rich asset metadata
;; - Cross-game conversion rules enabling asset metamorphosis
;; - Royalty enforcement for sustainable creator economics
;; - Granular authorization controls for developers and creators
;;
;; Use Cases:
;; - Weapons/items usable across multiple RPG games
;; - Character skins that adapt to different game aesthetics
;; - Collectibles with game-specific utilities
;; - Achievement tokens recognized in partner ecosystems

;; ERROR CONSTANTS

(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-GAME-ALREADY-REGISTERED (err u101))
(define-constant ERR-GAME-NOT-FOUND (err u102))
(define-constant ERR-NFT-ALREADY-REGISTERED (err u103))
(define-constant ERR-NFT-NOT-FOUND (err u104))
(define-constant ERR-TRAIT-CATEGORY-NOT-FOUND (err u105))
(define-constant ERR-CAPABILITY-NOT-FOUND (err u106))
(define-constant ERR-CONVERSION-RULE-EXISTS (err u107))
(define-constant ERR-CONVERSION-RULE-NOT-FOUND (err u108))
(define-constant ERR-INVALID-ROYALTY-PERCENTAGE (err u109))
(define-constant ERR-INVALID-PARAMETERS (err u110))
(define-constant ERR-CAPABILITY-ALREADY-EXISTS (err u111))
(define-constant ERR-TRAIT-CATEGORY-ALREADY-EXISTS (err u112))

;; DATA STRUCTURES

;; ----------------------------------------------------------------------------
;; Contract Administration
;; ----------------------------------------------------------------------------

;; Protocol administrator with elevated permissions
(define-data-var contract-owner principal tx-sender)

;; ----------------------------------------------------------------------------
;; Game Registry
;; ----------------------------------------------------------------------------

;; Comprehensive game metadata and verification
(define-map games
  { game-id: (string-ascii 50) }
  {
    name: (string-ascii 100),
    developer: principal,
    website-url: (optional (string-ascii 255)),
    description: (string-utf8 500),
    registered-at: uint,
    active: bool
  }
)

;; Developer-to-games lookup for efficient querying
(define-map game-ids-by-developer
  { developer: principal }
  { game-ids: (list 20 (string-ascii 50)) }
)

;; ----------------------------------------------------------------------------
;; NFT Asset Registry
;; ----------------------------------------------------------------------------

;; Core NFT metadata with provenance tracking
(define-map nfts
  { nft-id: (string-ascii 50) }
  {
    name: (string-ascii 100),
    origin-game-id: (string-ascii 50),
    creator: principal,
    creation-block: uint,
    metadata-url: (string-ascii 255),
    royalty-percentage: uint,  ;; Basis points (e.g., 250 = 2.5%)
    active: bool
  }
)

;; ----------------------------------------------------------------------------
;; Trait System
;; ----------------------------------------------------------------------------

;; Reusable trait categories for consistent asset classification
(define-map trait-categories
  { category-id: (string-ascii 50) }
  {
    name: (string-ascii 100),
    description: (string-utf8 500),
    created-by: principal,
    created-at: uint
  }
)

;; NFT-specific trait values mapped to categories
(define-map nft-traits
  { nft-id: (string-ascii 50), category-id: (string-ascii 50) }
  { value: (string-utf8 255) }
)

;; ----------------------------------------------------------------------------
;; Capability System
;; ----------------------------------------------------------------------------

;; Reusable capability definitions for NFT functionality
(define-map capabilities
  { capability-id: (string-ascii 50) }
  {
    name: (string-ascii 100),
    description: (string-utf8 500),
    created-by: principal,
    created-at: uint
  }
)

;; NFT-specific capability configurations
(define-map nft-capabilities
  { nft-id: (string-ascii 50), capability-id: (string-ascii 50) }
  {
    enabled: bool,
    properties: (optional (string-utf8 1000))  ;; JSON-formatted metadata
  }
)

;; ----------------------------------------------------------------------------
;; Cross-Game Conversion Rules
;; ----------------------------------------------------------------------------

;; Asset transformation rules for cross-game compatibility
(define-map conversion-rules
  { 
    nft-id: (string-ascii 50), 
    source-game-id: (string-ascii 50), 
    target-game-id: (string-ascii 50) 
  }
  {
    display-name: (string-ascii 100),
    asset-url: (string-ascii 255), 
    properties: (string-utf8 1000),      ;; JSON-formatted game-specific data
    created-by: principal,
    created-at: uint,
    last-updated-at: uint
  }
)

;; PRIVATE HELPER FUNCTIONS

;; Verify caller is the protocol administrator
(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

;; Verify caller is the registered developer of a game
(define-private (is-game-developer (game-id (string-ascii 50)))
  (match (map-get? games { game-id: game-id })
    game (is-eq tx-sender (get developer game))
    false
  )
)

;; Verify caller has game-level authorization
(define-private (is-authorized-for-game (game-id (string-ascii 50)))
  (or (is-contract-owner) (is-game-developer game-id))
)

;; Verify caller is the original NFT creator
(define-private (is-nft-creator (nft-id (string-ascii 50)))
  (match (map-get? nfts { nft-id: nft-id })
    nft (is-eq tx-sender (get creator nft))
    false
  )
)

;; Verify caller has NFT-level authorization
(define-private (is-authorized-for-nft (nft-id (string-ascii 50)))
  (or (is-contract-owner) (is-nft-creator nft-id))
)

;; Update developer's game registry
(define-private (add-game-id-for-developer 
  (developer principal) 
  (game-id (string-ascii 50)))
  (match (map-get? game-ids-by-developer { developer: developer })
    existing-data 
      (map-set game-ids-by-developer 
        { developer: developer }
        { game-ids: (unwrap-panic (as-max-len? 
          (append (get game-ids existing-data) game-id) u20)) })
    (map-set game-ids-by-developer 
      { developer: developer }
      { game-ids: (list game-id) })
  )
)

;; READ-ONLY FUNCTIONS

;; Retrieve complete game information
(define-read-only (get-game (game-id (string-ascii 50)))
  (map-get? games { game-id: game-id })
)

;; Get all games registered by a specific developer
(define-read-only (get-games-by-developer (developer principal))
  (match (map-get? game-ids-by-developer { developer: developer })
    game-data (get game-ids game-data)
    (list)
  )
)

;; Retrieve complete NFT information
(define-read-only (get-nft (nft-id (string-ascii 50)))
  (map-get? nfts { nft-id: nft-id })
)

;; Retrieve trait category definition
(define-read-only (get-trait-category (category-id (string-ascii 50)))
  (map-get? trait-categories { category-id: category-id })
)

;; Get specific NFT trait value
(define-read-only (get-nft-trait 
  (nft-id (string-ascii 50)) 
  (category-id (string-ascii 50)))
  (map-get? nft-traits { nft-id: nft-id, category-id: category-id })
)

;; Retrieve capability definition
(define-read-only (get-capability (capability-id (string-ascii 50)))
  (map-get? capabilities { capability-id: capability-id })
)

;; Get specific NFT capability configuration
(define-read-only (get-nft-capability 
  (nft-id (string-ascii 50)) 
  (capability-id (string-ascii 50)))
  (map-get? nft-capabilities { nft-id: nft-id, capability-id: capability-id })
)

;; Retrieve cross-game conversion rule
(define-read-only (get-conversion-rule 
  (nft-id (string-ascii 50)) 
  (source-game-id (string-ascii 50)) 
  (target-game-id (string-ascii 50)))
  (map-get? conversion-rules { 
    nft-id: nft-id, 
    source-game-id: source-game-id, 
    target-game-id: target-game-id 
  })
)

;; Check if an NFT can be used in a specific game
(define-read-only (is-nft-compatible-with-game 
  (nft-id (string-ascii 50)) 
  (game-id (string-ascii 50)))
  (match (map-get? nfts { nft-id: nft-id })
    nft-data 
      (if (is-eq (get origin-game-id nft-data) game-id)
        true
        (is-some (map-get? conversion-rules { 
          nft-id: nft-id, 
          source-game-id: (get origin-game-id nft-data), 
          target-game-id: game-id 
        })))
    false
  )
)

;; PUBLIC FUNCTIONS - ADMINISTRATION

;; Transfer protocol ownership
(define-public (set-contract-owner (new-owner principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (ok (var-set contract-owner new-owner))
  )
)

;; PUBLIC FUNCTIONS - GAME REGISTRATION

;; Register a new game in the MetaMorph ecosystem
(define-public (register-game 
  (game-id (string-ascii 50)) 
  (name (string-ascii 100)) 
  (website-url (optional (string-ascii 255))) 
  (description (string-utf8 500)))
  (begin
    ;; Verify game doesn't already exist
    (asserts! (is-none (map-get? games { game-id: game-id })) 
      ERR-GAME-ALREADY-REGISTERED)
    
    ;; Create game registration
    (map-set games 
      { game-id: game-id }
      {
        name: name,
        developer: tx-sender,
        website-url: website-url,
        description: description,
        registered-at: stacks-block-height,
        active: true
      }
    )
    
    ;; Update developer registry
    (add-game-id-for-developer tx-sender game-id)
    
    (ok true)
  )
)

;; PUBLIC FUNCTIONS - NFT REGISTRATION

;; Register a new NFT asset in the protocol
(define-public (register-nft 
  (nft-id (string-ascii 50))
  (name (string-ascii 100))
  (origin-game-id (string-ascii 50))
  (metadata-url (string-ascii 255))
  (royalty-percentage uint))
  (begin
    ;; Verify origin game exists
    (asserts! (is-some (map-get? games { game-id: origin-game-id })) 
      ERR-GAME-NOT-FOUND)
    
    ;; Verify caller authorization
    (asserts! (is-authorized-for-game origin-game-id) 
      ERR-NOT-AUTHORIZED)
    
    ;; Verify NFT doesn't already exist
    (asserts! (is-none (map-get? nfts { nft-id: nft-id })) 
      ERR-NFT-ALREADY-REGISTERED)
    
    ;; Validate royalty percentage (maximum 30%)
    (asserts! (<= royalty-percentage u3000) 
      ERR-INVALID-ROYALTY-PERCENTAGE)
    
    ;; Create NFT registration
    (map-set nfts
      { nft-id: nft-id }
      {
        name: name,
        origin-game-id: origin-game-id,
        creator: tx-sender,
        creation-block: stacks-block-height,
        metadata-url: metadata-url,
        royalty-percentage: royalty-percentage,
        active: true
      }
    )
    
    (ok true)
  )
)

;; PUBLIC FUNCTIONS - TRAIT MANAGEMENT

;; Create a new trait category (admin only)
(define-public (register-trait-category
  (category-id (string-ascii 50))
  (name (string-ascii 100))
  (description (string-utf8 500)))
  (begin
    ;; Verify admin authorization
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    
    ;; Verify category doesn't exist
    (asserts! (is-none (map-get? trait-categories { category-id: category-id })) 
      ERR-TRAIT-CATEGORY-ALREADY-EXISTS)
    
    ;; Create trait category
    (map-set trait-categories
      { category-id: category-id }
      {
        name: name,
        description: description,
        created-by: tx-sender,
        created-at: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Assign a trait value to an NFT
(define-public (set-nft-trait
  (nft-id (string-ascii 50))
  (category-id (string-ascii 50))
  (value (string-utf8 255)))
  (begin
    ;; Verify NFT exists
    (asserts! (is-some (map-get? nfts { nft-id: nft-id })) 
      ERR-NFT-NOT-FOUND)
    
    ;; Verify trait category exists
    (asserts! (is-some (map-get? trait-categories { category-id: category-id })) 
      ERR-TRAIT-CATEGORY-NOT-FOUND)
    
    ;; Verify authorization
    (asserts! (is-authorized-for-nft nft-id) 
      ERR-NOT-AUTHORIZED)
    
    ;; Set trait value
    (map-set nft-traits
      { nft-id: nft-id, category-id: category-id }
      { value: value }
    )
    
    (ok true)
  )
)

;; PUBLIC FUNCTIONS - CAPABILITY MANAGEMENT

;; Create a new capability definition (admin only)
(define-public (register-capability
  (capability-id (string-ascii 50))
  (name (string-ascii 100))
  (description (string-utf8 500)))
  (begin
    ;; Verify admin authorization
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    
    ;; Verify capability doesn't exist
    (asserts! (is-none (map-get? capabilities { capability-id: capability-id })) 
      ERR-CAPABILITY-ALREADY-EXISTS)
    
    ;; Create capability
    (map-set capabilities
      { capability-id: capability-id }
      {
        name: name,
        description: description,
        created-by: tx-sender,
        created-at: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Configure a capability for an NFT
(define-public (set-nft-capability
  (nft-id (string-ascii 50))
  (capability-id (string-ascii 50))
  (enabled bool)
  (properties (optional (string-utf8 1000))))
  (begin
    ;; Verify NFT exists
    (asserts! (is-some (map-get? nfts { nft-id: nft-id })) 
      ERR-NFT-NOT-FOUND)
    
    ;; Verify capability exists
    (asserts! (is-some (map-get? capabilities { capability-id: capability-id })) 
      ERR-CAPABILITY-NOT-FOUND)
    
    ;; Verify authorization
    (asserts! (is-authorized-for-nft nft-id) 
      ERR-NOT-AUTHORIZED)
    
    ;; Configure capability
    (map-set nft-capabilities
      { nft-id: nft-id, capability-id: capability-id }
      { 
        enabled: enabled,
        properties: properties
      }
    )
    
    (ok true)
  )
)

;; PUBLIC FUNCTIONS - CROSS-GAME CONVERSION

;; Create a conversion rule for cross-game asset usage
(define-public (create-conversion-rule
  (nft-id (string-ascii 50))
  (target-game-id (string-ascii 50))
  (display-name (string-ascii 100))
  (asset-url (string-ascii 255))
  (properties (string-utf8 1000)))
  (begin
    ;; Verify NFT exists
    (asserts! (is-some (map-get? nfts { nft-id: nft-id })) 
      ERR-NFT-NOT-FOUND)
    
    ;; Verify target game exists
    (asserts! (is-some (map-get? games { game-id: target-game-id })) 
      ERR-GAME-NOT-FOUND)
    
    ;; Process conversion rule creation
    (match (map-get? nfts { nft-id: nft-id })
      nft-data
        (let ((source-game-id (get origin-game-id nft-data)))
          ;; Verify authorization (NFT creator or target game developer)
          (asserts! (or 
            (is-nft-creator nft-id) 
            (is-game-developer target-game-id)
            (is-contract-owner)
          ) ERR-NOT-AUTHORIZED)
          
          ;; Verify conversion rule doesn't exist
          (asserts! (is-none (map-get? conversion-rules { 
            nft-id: nft-id, 
            source-game-id: source-game-id, 
            target-game-id: target-game-id 
          })) ERR-CONVERSION-RULE-EXISTS)
          
          ;; Create conversion rule
          (map-set conversion-rules
            { 
              nft-id: nft-id, 
              source-game-id: source-game-id, 
              target-game-id: target-game-id 
            }
            {
              display-name: display-name,
              asset-url: asset-url,
              properties: properties,
              created-by: tx-sender,
              created-at: stacks-block-height,
              last-updated-at: stacks-block-height
            }
          )
          
          (ok true)
        )
      ERR-NFT-NOT-FOUND
    )
  )
)

;; Remove a conversion rule
(define-public (delete-conversion-rule
  (nft-id (string-ascii 50))
  (source-game-id (string-ascii 50))
  (target-game-id (string-ascii 50)))
  (begin
    ;; Verify conversion rule exists
    (asserts! (is-some (map-get? conversion-rules { 
      nft-id: nft-id, 
      source-game-id: source-game-id, 
      target-game-id: target-game-id 
    })) ERR-CONVERSION-RULE-NOT-FOUND)
    
    ;; Verify authorization (NFT creator or target game developer)
    (asserts! (or 
      (is-nft-creator nft-id) 
      (is-game-developer target-game-id)
      (is-contract-owner)
    ) ERR-NOT-AUTHORIZED)
    
    ;; Delete conversion rule
    (map-delete conversion-rules { 
      nft-id: nft-id, 
      source-game-id: source-game-id, 
      target-game-id: target-game-id 
    })
    
    (ok true)
  )
)