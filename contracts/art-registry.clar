;; Muralbit Art Registry Contract
;; A comprehensive NFT system for public art ownership and verification

;; ===========================
;; CONSTANTS & ERRORS
;; ===========================

(define-constant contract-owner tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-LOCATION (err u103))
(define-constant ERR-INSUFFICIENT-VALIDATION (err u104))
(define-constant ERR-ARTWORK-CLAIMED (err u105))
(define-constant ERR-INVALID-COORDINATES (err u106))
(define-constant ERR-TRANSFER-RESTRICTED (err u107))

;; Location validation constants
(define-constant MAX-LATITUDE 90000000)   ;; 90 degrees * 1000000 for precision
(define-constant MIN-LATITUDE -90000000)  ;; -90 degrees * 1000000
(define-constant MAX-LONGITUDE 180000000) ;; 180 degrees * 1000000
(define-constant MIN-LONGITUDE -180000000) ;; -180 degrees * 1000000
(define-constant MIN-VALIDATION-VOTES u3) ;; Minimum votes for artwork validation

;; ===========================
;; DATA STRUCTURES
;; ===========================

;; NFT definition for public art pieces
(define-non-fungible-token public-art-nft uint)

;; Artwork metadata and location information
(define-map artworks
  { artwork-id: uint }
  {
    title: (string-utf8 128),
    description: (string-utf8 512),
    artist: (optional principal),
    claimant: principal,
    latitude: int,
    longitude: int,
    claim-date: uint,
    validation-votes: uint,
    is-validated: bool,
    is-active: bool,
    category: (string-utf8 64),
    image-url: (optional (string-utf8 256))
  }
)

;; Community validation votes
(define-map artwork-votes
  { artwork-id: uint, voter: principal }
  {
    vote-type: bool,  ;; true for valid, false for invalid
    vote-date: uint,
    comment: (optional (string-utf8 256))
  }
)

;; Location claims to prevent duplicate claims
(define-map location-claims
  { latitude: int, longitude: int }
  {
    artwork-id: uint,
    radius-claimed: uint  ;; Radius in meters
  }
)

;; Artist verification system
(define-map verified-artists
  { artist: principal }
  {
    verification-date: uint,
    verified-by: principal,
    portfolio-count: uint,
    reputation-score: uint
  }
)

;; Artwork transfer history
(define-map transfer-history
  { artwork-id: uint, transfer-index: uint }
  {
    from: principal,
    to: principal,
    transfer-date: uint,
    transfer-type: (string-utf8 32)  ;; "claim", "transfer", "gift"
  }
)

;; Global counters and settings
(define-data-var artwork-counter uint u0)
(define-data-var total-artworks uint u0)
(define-data-var validation-threshold uint u3)
(define-data-var claim-fee uint u1000000)  ;; 1 STX in microSTX
(define-data-var transfers-enabled bool false)

;; ===========================
;; AUTHORIZATION FUNCTIONS
;; ===========================

(define-read-only (is-contract-owner (user principal))
  (is-eq user contract-owner)
)

(define-read-only (is-verified-artist (artist principal))
  (is-some (map-get? verified-artists { artist: artist }))
)

;; ===========================
;; LOCATION VALIDATION
;; ===========================

(define-private (is-valid-coordinates (lat int) (lon int))
  (and 
    (and (>= lat MIN-LATITUDE) (<= lat MAX-LATITUDE))
    (and (>= lon MIN-LONGITUDE) (<= lon MAX-LONGITUDE))
  )
)

(define-private (calculate-distance-squared (lat1 int) (lon1 int) (lat2 int) (lon2 int))
  (let
    (
      (lat-diff (- lat1 lat2))
      (lon-diff (- lon1 lon2))
    )
    (+ (* lat-diff lat-diff) (* lon-diff lon-diff))
  )
)

(define-private (is-location-available (lat int) (lon int) (min-distance-squared uint))
  (let
    (
      (existing-claim (map-get? location-claims { latitude: lat, longitude: lon }))
    )
    (is-none existing-claim)
  )
)

;; ===========================
;; CORE NFT FUNCTIONS
;; ===========================

(define-public (claim-artwork
                 (title (string-utf8 128))
                 (description (string-utf8 512))
                 (latitude int)
                 (longitude int)
                 (category (string-utf8 64))
                 (artist (optional principal))
                 (image-url (optional (string-utf8 256))))
  (let
    (
      (new-artwork-id (+ (var-get artwork-counter) u1))
      (claim-block stacks-block-height)
    )
    (begin
      ;; Validate coordinates
      (asserts! (is-valid-coordinates latitude longitude) ERR-INVALID-COORDINATES)
      
      ;; Check if location is available (simplified check)
      (asserts! (is-location-available latitude longitude u0) ERR-ARTWORK-CLAIMED)
      
      ;; Mint the NFT
      (try! (nft-mint? public-art-nft new-artwork-id tx-sender))
      
      ;; Store artwork metadata
      (map-set artworks
        { artwork-id: new-artwork-id }
        {
          title: title,
          description: description,
          artist: artist,
          claimant: tx-sender,
          latitude: latitude,
          longitude: longitude,
          claim-date: claim-block,
          validation-votes: u0,
          is-validated: false,
          is-active: true,
          category: category,
          image-url: image-url
        }
      )
      
      ;; Claim location
      (map-set location-claims
        { latitude: latitude, longitude: longitude }
        {
          artwork-id: new-artwork-id,
          radius-claimed: u50  ;; 50 meter radius
        }
      )
      
      ;; Record transfer history
      (map-set transfer-history
        { artwork-id: new-artwork-id, transfer-index: u0 }
        {
          from: tx-sender,  ;; Self-claim
          to: tx-sender,
          transfer-date: claim-block,
          transfer-type: u"claim"
        }
      )
      
      ;; Update counters
      (var-set artwork-counter new-artwork-id)
      (var-set total-artworks (+ (var-get total-artworks) u1))
      
      (ok new-artwork-id)
    )
  )
)

;; ===========================
;; COMMUNITY VALIDATION
;; ===========================

(define-public (vote-on-artwork
                 (artwork-id uint)
                 (is-valid bool)
                 (comment (optional (string-utf8 256))))
  (let
    (
      (artwork-data (unwrap! (map-get? artworks { artwork-id: artwork-id }) ERR-NOT-FOUND))
    )
    (begin
      ;; Check if user already voted
      (asserts! 
        (is-none (map-get? artwork-votes { artwork-id: artwork-id, voter: tx-sender }))
        ERR-ALREADY-EXISTS
      )
      
      ;; Record vote
      (map-set artwork-votes
        { artwork-id: artwork-id, voter: tx-sender }
        {
          vote-type: is-valid,
          vote-date: stacks-block-height,
          comment: comment
        }
      )
      
      ;; Update artwork validation count if positive vote
      (if is-valid
        (let
          (
            (new-vote-count (+ (get validation-votes artwork-data) u1))
            (is-now-validated (>= new-vote-count (var-get validation-threshold)))
          )
          (map-set artworks
            { artwork-id: artwork-id }
            (merge artwork-data {
              validation-votes: new-vote-count,
              is-validated: is-now-validated
            })
          )
        )
        true
      )
      
      (ok true)
    )
  )
)

;; ===========================
;; ARTIST VERIFICATION
;; ===========================

(define-public (verify-artist
                 (artist principal)
                 (initial-reputation uint))
  (begin
    (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED)
    (asserts! (is-none (map-get? verified-artists { artist: artist })) ERR-ALREADY-EXISTS)
    
    (map-set verified-artists
      { artist: artist }
      {
        verification-date: stacks-block-height,
        verified-by: tx-sender,
        portfolio-count: u0,
        reputation-score: initial-reputation
      }
    )
    
    (ok true)
  )
)

;; ===========================
;; TRANSFER FUNCTIONS
;; ===========================

(define-public (transfer-artwork (artwork-id uint) (recipient principal))
  (let
    (
      (current-owner (unwrap! (nft-get-owner? public-art-nft artwork-id) ERR-NOT-FOUND))
      (transfer-count (get-transfer-count artwork-id))
    )
    (begin
      ;; Check if transfers are enabled
      (asserts! (var-get transfers-enabled) ERR-TRANSFER-RESTRICTED)
      
      ;; Only current owner can transfer
      (asserts! (is-eq tx-sender current-owner) ERR-UNAUTHORIZED)
      
      ;; Execute transfer
      (try! (nft-transfer? public-art-nft artwork-id current-owner recipient))
      
      ;; Record transfer history
      (map-set transfer-history
        { artwork-id: artwork-id, transfer-index: (+ transfer-count u1) }
        {
          from: current-owner,
          to: recipient,
          transfer-date: stacks-block-height,
          transfer-type: u"transfer"
        }
      )
      
      (ok true)
    )
  )
)

;; ===========================
;; READ-ONLY FUNCTIONS
;; ===========================

(define-read-only (get-artwork-info (artwork-id uint))
  (map-get? artworks { artwork-id: artwork-id })
)

(define-read-only (get-artwork-owner (artwork-id uint))
  (nft-get-owner? public-art-nft artwork-id)
)

(define-read-only (get-artwork-vote (artwork-id uint) (voter principal))
  (map-get? artwork-votes { artwork-id: artwork-id, voter: voter })
)

(define-read-only (get-location-claim (latitude int) (longitude int))
  (map-get? location-claims { latitude: latitude, longitude: longitude })
)

(define-read-only (get-artist-info (artist principal))
  (map-get? verified-artists { artist: artist })
)

(define-read-only (get-transfer-history (artwork-id uint) (transfer-index uint))
  (map-get? transfer-history { artwork-id: artwork-id, transfer-index: transfer-index })
)

(define-read-only (get-total-artworks)
  (var-get total-artworks)
)

(define-read-only (get-validation-threshold)
  (var-get validation-threshold)
)

(define-read-only (are-transfers-enabled)
  (var-get transfers-enabled)
)

;; ===========================
;; UTILITY FUNCTIONS
;; ===========================

(define-private (get-transfer-count (artwork-id uint))
  (let
    (
      (check-index u0)
    )
    ;; Simplified transfer count (in real implementation, would iterate)
    u0
  )
)

;; ===========================
;; ADMINISTRATIVE FUNCTIONS
;; ===========================

(define-public (set-validation-threshold (new-threshold uint))
  (begin
    (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED)
    (asserts! (> new-threshold u0) ERR-INVALID-LOCATION)
    (var-set validation-threshold new-threshold)
    (ok true)
  )
)

(define-public (toggle-transfers)
  (begin
    (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED)
    (var-set transfers-enabled (not (var-get transfers-enabled)))
    (ok (var-get transfers-enabled))
  )
)

(define-public (update-claim-fee (new-fee uint))
  (begin
    (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED)
    (var-set claim-fee new-fee)
    (ok true)
  )
)

