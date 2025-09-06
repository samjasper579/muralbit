;; Muralbit Discovery Engine Contract
;; Geolocation-based art discovery, tours, and community engagement

;; ===========================
;; CONSTANTS & ERRORS
;; ===========================

(define-constant contract-owner tx-sender)
(define-constant ERR-UNAUTHORIZED (err u200))
(define-constant ERR-NOT-FOUND (err u201))
(define-constant ERR-ALREADY-EXISTS (err u202))
(define-constant ERR-INVALID-TOUR (err u203))
(define-constant ERR-TOUR-FULL (err u204))
(define-constant ERR-INVALID-RADIUS (err u205))
(define-constant ERR-INVALID-COORDINATES (err u206))
(define-constant ERR-INSUFFICIENT-REWARDS (err u207))

;; Discovery and tour constants
(define-constant MAX-TOUR-ARTWORKS u20)
(define-constant MAX-TOUR-PARTICIPANTS u100)
(define-constant DEFAULT-SEARCH-RADIUS u5000)  ;; 5km in meters
(define-constant REWARD-MULTIPLIER u10)       ;; Base reward multiplier
(define-constant MIN-TOUR-ARTWORKS u3)        ;; Minimum artworks for valid tour

;; ===========================
;; DATA STRUCTURES
;; ===========================

;; Fungible token for discovery rewards
(define-fungible-token discovery-tokens)

;; Art discovery tours
(define-map art-tours
  { tour-id: uint }
  {
    title: (string-utf8 128),
    description: (string-utf8 512),
    creator: principal,
    artwork-list: (list 20 uint),
    participant-count: uint,
    creation-date: uint,
    estimated-duration: uint,  ;; in minutes
    difficulty-level: uint,    ;; 1-5 scale
    is-active: bool,
    category: (string-utf8 64),
    total-distance: uint       ;; in meters
  }
)

;; Tour participation tracking
(define-map tour-participants
  { tour-id: uint, participant: principal }
  {
    join-date: uint,
    completion-date: (optional uint),
    progress: uint,            ;; Number of artworks visited
    rating: (optional uint),   ;; 1-5 star rating
    review: (optional (string-utf8 256))
  }
)

;; Geographic regions for discovery
(define-map discovery-regions
  { region-id: uint }
  {
    name: (string-utf8 64),
    center-latitude: int,
    center-longitude: int,
    radius: uint,              ;; in meters
    artwork-count: uint,
    created-by: principal,
    is-active: bool
  }
)

;; User discovery achievements
(define-map user-achievements
  { user: principal }
  {
    artworks-discovered: uint,
    tours-completed: uint,
    tours-created: uint,
    total-distance-traveled: uint,
    rewards-earned: uint,
    discovery-level: uint,
    last-activity: uint
  }
)

;; Discovery rewards tracking
(define-map discovery-rewards
  { reward-id: uint }
  {
    recipient: principal,
    reward-type: (string-utf8 32),  ;; "discovery", "tour", "creation"
    amount: uint,
    artwork-id: (optional uint),
    tour-id: (optional uint),
    reward-date: uint
  }
)

;; Nearby artwork cache for performance
(define-map proximity-cache
  { latitude: int, longitude: int, radius: uint }
  {
    artwork-ids: (list 50 uint),
    cache-date: uint,
    cache-size: uint
  }
)

;; Global counters
(define-data-var tour-counter uint u0)
(define-data-var region-counter uint u0)
(define-data-var reward-counter uint u0)
(define-data-var total-discovery-rewards uint u0)

;; System settings
(define-data-var rewards-enabled bool true)
(define-data-var tour-creation-enabled bool true)
(define-data-var discovery-bonus uint u100)  ;; Base discovery reward

;; ===========================
;; AUTHORIZATION FUNCTIONS
;; ===========================

(define-read-only (is-contract-owner (user principal))
  (is-eq user contract-owner)
)

;; ===========================
;; DISCOVERY FUNCTIONS
;; ===========================

(define-public (discover-artwork
                 (artwork-id uint)
                 (user-latitude int)
                 (user-longitude int))
  (let
    (
      (user-stats (default-to 
        {
          artworks-discovered: u0,
          tours-completed: u0,
          tours-created: u0,
          total-distance-traveled: u0,
          rewards-earned: u0,
          discovery-level: u1,
          last-activity: u0
        }
        (map-get? user-achievements { user: tx-sender })
      ))
      (discovery-reward (var-get discovery-bonus))
    )
    (begin
      ;; Update user achievements
      (map-set user-achievements
        { user: tx-sender }
        (merge user-stats {
          artworks-discovered: (+ (get artworks-discovered user-stats) u1),
          rewards-earned: (+ (get rewards-earned user-stats) discovery-reward),
          last-activity: stacks-block-height
        })
      )
      
      ;; Award discovery tokens if rewards enabled
      (if (var-get rewards-enabled)
        (begin
          (try! (ft-mint? discovery-tokens discovery-reward tx-sender))
          (var-set total-discovery-rewards (+ (var-get total-discovery-rewards) discovery-reward))
          
          ;; Record reward
          (let
            (
              (new-reward-id (+ (var-get reward-counter) u1))
            )
            (map-set discovery-rewards
              { reward-id: new-reward-id }
              {
                recipient: tx-sender,
                reward-type: u"discovery",
                amount: discovery-reward,
                artwork-id: (some artwork-id),
                tour-id: none,
                reward-date: stacks-block-height
              }
            )
            (var-set reward-counter new-reward-id)
          )
        )
        true
      )
      
      (ok discovery-reward)
    )
  )
)

;; ===========================
;; TOUR MANAGEMENT
;; ===========================

(define-public (create-art-tour
                 (title (string-utf8 128))
                 (description (string-utf8 512))
                 (artwork-list (list 20 uint))
                 (estimated-duration uint)
                 (difficulty-level uint)
                 (category (string-utf8 64)))
  (let
    (
      (new-tour-id (+ (var-get tour-counter) u1))
      (artwork-count (len artwork-list))
    )
    (begin
      (asserts! (var-get tour-creation-enabled) ERR-UNAUTHORIZED)
      (asserts! (>= artwork-count MIN-TOUR-ARTWORKS) ERR-INVALID-TOUR)
      (asserts! (<= artwork-count MAX-TOUR-ARTWORKS) ERR-INVALID-TOUR)
      (asserts! (and (>= difficulty-level u1) (<= difficulty-level u5)) ERR-INVALID-TOUR)
      
      ;; Create tour
      (map-set art-tours
        { tour-id: new-tour-id }
        {
          title: title,
          description: description,
          creator: tx-sender,
          artwork-list: artwork-list,
          participant-count: u0,
          creation-date: stacks-block-height,
          estimated-duration: estimated-duration,
          difficulty-level: difficulty-level,
          is-active: true,
          category: category,
          total-distance: u0  ;; Would be calculated in real implementation
        }
      )
      
      ;; Update creator achievements
      (let
        (
          (creator-stats (default-to
            {
              artworks-discovered: u0,
              tours-completed: u0,
              tours-created: u0,
              total-distance-traveled: u0,
              rewards-earned: u0,
              discovery-level: u1,
              last-activity: u0
            }
            (map-get? user-achievements { user: tx-sender })
          ))
          (creation-reward (* (var-get discovery-bonus) u5))  ;; 5x base reward
        )
        (map-set user-achievements
          { user: tx-sender }
          (merge creator-stats {
            tours-created: (+ (get tours-created creator-stats) u1),
            rewards-earned: (+ (get rewards-earned creator-stats) creation-reward),
            last-activity: stacks-block-height
          })
        )
        
        ;; Award creation reward
        (if (var-get rewards-enabled)
          (try! (ft-mint? discovery-tokens creation-reward tx-sender))
          true
        )
      )
      
      (var-set tour-counter new-tour-id)
      (ok new-tour-id)
    )
  )
)

(define-public (join-tour (tour-id uint))
  (let
    (
      (tour-data (unwrap! (map-get? art-tours { tour-id: tour-id }) ERR-NOT-FOUND))
    )
    (begin
      (asserts! (get is-active tour-data) ERR-INVALID-TOUR)
      (asserts! (< (get participant-count tour-data) MAX-TOUR-PARTICIPANTS) ERR-TOUR-FULL)
      
      ;; Check if user already joined
      (asserts!
        (is-none (map-get? tour-participants { tour-id: tour-id, participant: tx-sender }))
        ERR-ALREADY-EXISTS
      )
      
      ;; Add participant
      (map-set tour-participants
        { tour-id: tour-id, participant: tx-sender }
        {
          join-date: stacks-block-height,
          completion-date: none,
          progress: u0,
          rating: none,
          review: none
        }
      )
      
      ;; Update tour participant count
      (map-set art-tours
        { tour-id: tour-id }
        (merge tour-data {
          participant-count: (+ (get participant-count tour-data) u1)
        })
      )
      
      (ok true)
    )
  )
)

(define-public (complete-tour
                 (tour-id uint)
                 (rating uint)
                 (review (optional (string-utf8 256))))
  (let
    (
      (participation-data (unwrap! 
        (map-get? tour-participants { tour-id: tour-id, participant: tx-sender }) 
        ERR-NOT-FOUND
      ))
      (tour-data (unwrap! (map-get? art-tours { tour-id: tour-id }) ERR-NOT-FOUND))
      (completion-reward (* (var-get discovery-bonus) (len (get artwork-list tour-data))))
    )
    (begin
      (asserts! (and (>= rating u1) (<= rating u5)) ERR-INVALID-TOUR)
      (asserts! (is-none (get completion-date participation-data)) ERR-ALREADY-EXISTS)
      
      ;; Mark tour as completed
      (map-set tour-participants
        { tour-id: tour-id, participant: tx-sender }
        (merge participation-data {
          completion-date: (some stacks-block-height),
          rating: (some rating),
          review: review
        })
      )
      
      ;; Update user achievements
      (let
        (
          (user-stats (default-to
            {
              artworks-discovered: u0,
              tours-completed: u0,
              tours-created: u0,
              total-distance-traveled: u0,
              rewards-earned: u0,
              discovery-level: u1,
              last-activity: u0
            }
            (map-get? user-achievements { user: tx-sender })
          ))
        )
        (map-set user-achievements
          { user: tx-sender }
          (merge user-stats {
            tours-completed: (+ (get tours-completed user-stats) u1),
            rewards-earned: (+ (get rewards-earned user-stats) completion-reward),
            total-distance-traveled: (+ (get total-distance-traveled user-stats) (get total-distance tour-data)),
            last-activity: stacks-block-height
          })
        )
      )
      
      ;; Award completion reward
      (if (var-get rewards-enabled)
        (try! (ft-mint? discovery-tokens completion-reward tx-sender))
        true
      )
      
      (ok completion-reward)
    )
  )
)

;; ===========================
;; REGION MANAGEMENT
;; ===========================

(define-public (create-discovery-region
                 (name (string-utf8 64))
                 (center-latitude int)
                 (center-longitude int)
                 (radius uint))
  (let
    (
      (new-region-id (+ (var-get region-counter) u1))
    )
    (begin
      (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED)
      (asserts! (> radius u0) ERR-INVALID-RADIUS)
      (asserts! (<= radius u50000) ERR-INVALID-RADIUS)  ;; Max 50km radius
      
      (map-set discovery-regions
        { region-id: new-region-id }
        {
          name: name,
          center-latitude: center-latitude,
          center-longitude: center-longitude,
          radius: radius,
          artwork-count: u0,
          created-by: tx-sender,
          is-active: true
        }
      )
      
      (var-set region-counter new-region-id)
      (ok new-region-id)
    )
  )
)

;; ===========================
;; READ-ONLY FUNCTIONS
;; ===========================

(define-read-only (get-tour-info (tour-id uint))
  (map-get? art-tours { tour-id: tour-id })
)

(define-read-only (get-tour-participation (tour-id uint) (participant principal))
  (map-get? tour-participants { tour-id: tour-id, participant: participant })
)

(define-read-only (get-user-achievements (user principal))
  (map-get? user-achievements { user: user })
)

(define-read-only (get-discovery-region (region-id uint))
  (map-get? discovery-regions { region-id: region-id })
)

(define-read-only (get-discovery-tokens-balance (user principal))
  (ft-get-balance discovery-tokens user)
)

(define-read-only (get-reward-info (reward-id uint))
  (map-get? discovery-rewards { reward-id: reward-id })
)

(define-read-only (get-total-tours)
  (var-get tour-counter)
)

(define-read-only (get-total-regions)
  (var-get region-counter)
)

(define-read-only (get-total-discovery-rewards)
  (var-get total-discovery-rewards)
)

(define-read-only (are-rewards-enabled)
  (var-get rewards-enabled)
)

(define-read-only (is-tour-creation-enabled)
  (var-get tour-creation-enabled)
)

;; ===========================
;; ADMINISTRATIVE FUNCTIONS
;; ===========================

(define-public (toggle-rewards)
  (begin
    (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED)
    (var-set rewards-enabled (not (var-get rewards-enabled)))
    (ok (var-get rewards-enabled))
  )
)

(define-public (toggle-tour-creation)
  (begin
    (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED)
    (var-set tour-creation-enabled (not (var-get tour-creation-enabled)))
    (ok (var-get tour-creation-enabled))
  )
)

(define-public (update-discovery-bonus (new-bonus uint))
  (begin
    (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED)
    (var-set discovery-bonus new-bonus)
    (ok true)
  )
)

