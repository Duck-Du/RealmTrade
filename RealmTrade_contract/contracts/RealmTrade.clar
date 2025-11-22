;; title: RealmTrade
;; version: 1.0.0
;; summary: Virtual real estate protocol for metaverse land tokenization
;; description: A decentralized protocol for tokenizing metaverse land parcels,
;;              enabling digital property markets and virtual world economic growth

;; traits
;;

;; token definitions
;; SIP-009 NFT trait for virtual land parcels
(define-non-fungible-token virtual-land uint)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-listing-not-found (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-parcel-not-found (err u104))
(define-constant err-invalid-price (err u105))
(define-constant err-parcel-already-exists (err u106))
(define-constant err-not-listed (err u107))
(define-constant err-invalid-coordinates (err u108))
(define-constant err-transfer-failed (err u109))

;; data vars
;;
(define-data-var next-parcel-id uint u1)
(define-data-var total-parcels uint u0)
(define-data-var total-volume uint u0)
(define-data-var platform-fee-percent uint u250) ;; 2.5% fee (250 basis points)

;; data maps
;;
;; Virtual land parcel metadata
(define-map parcels
    uint
    {
        owner: principal,
        world-id: (string-ascii 50),
        x-coordinate: int,
        y-coordinate: int,
        size: uint,
        created-at: uint,
        last-sale-price: uint
    }
)

;; Market listings for parcels
(define-map listings
    uint
    {
        seller: principal,
        price: uint,
        listed-at: uint
    }
)

;; Coordinate registry to prevent duplicate parcels
(define-map coordinate-registry
    {world-id: (string-ascii 50), x: int, y: int}
    uint
)

;; User parcel ownership tracking
(define-map user-parcel-count principal uint)

;; World metadata and statistics
(define-map world-stats
    (string-ascii 50)
    {
        total-parcels: uint,
        total-volume: uint
    }
)

;; public functions
;;

;; Mint a new virtual land parcel
(define-public (mint-parcel (world-id (string-ascii 50)) (x-coord int) (y-coord int) (size uint))
    (let
        (
            (parcel-id (var-get next-parcel-id))
            (coord-key {world-id: world-id, x: x-coord, y: y-coord})
        )
        ;; Validate coordinates
        (asserts! (and (>= x-coord -1000000) (<= x-coord 1000000)) err-invalid-coordinates)
        (asserts! (and (>= y-coord -1000000) (<= y-coord 1000000)) err-invalid-coordinates)

        ;; Check if coordinates are already occupied
        (asserts! (is-none (map-get? coordinate-registry coord-key)) err-parcel-already-exists)

        ;; Mint NFT
        (try! (nft-mint? virtual-land parcel-id tx-sender))

        ;; Store parcel metadata
        (map-set parcels parcel-id {
            owner: tx-sender,
            world-id: world-id,
            x-coordinate: x-coord,
            y-coordinate: y-coord,
            size: size,
            created-at: stacks-block-height,
            last-sale-price: u0
        })

        ;; Register coordinates
        (map-set coordinate-registry coord-key parcel-id)

        ;; Update counters
        (var-set next-parcel-id (+ parcel-id u1))
        (var-set total-parcels (+ (var-get total-parcels) u1))
        (update-user-parcel-count tx-sender true)
        (update-world-stats world-id u0 true)

        (ok parcel-id)
    )
)

;; List a parcel for sale
(define-public (list-parcel (parcel-id uint) (price uint))
    (let
        (
            (parcel (unwrap! (map-get? parcels parcel-id) err-parcel-not-found))
        )
        ;; Verify ownership
        (asserts! (is-eq (get owner parcel) tx-sender) err-not-token-owner)

        ;; Validate price
        (asserts! (> price u0) err-invalid-price)

        ;; Create listing
        (map-set listings parcel-id {
            seller: tx-sender,
            price: price,
            listed-at: stacks-block-height
        })

        (ok true)
    )
)

;; Remove a parcel listing
(define-public (unlist-parcel (parcel-id uint))
    (let
        (
            (listing (unwrap! (map-get? listings parcel-id) err-listing-not-found))
        )
        ;; Verify seller
        (asserts! (is-eq (get seller listing) tx-sender) err-not-token-owner)

        ;; Remove listing
        (map-delete listings parcel-id)

        (ok true)
    )
)

;; Purchase a listed parcel
(define-public (buy-parcel (parcel-id uint))
    (let
        (
            (listing (unwrap! (map-get? listings parcel-id) err-listing-not-found))
            (parcel (unwrap! (map-get? parcels parcel-id) err-parcel-not-found))
            (price (get price listing))
            (seller (get seller listing))
            (platform-fee (/ (* price (var-get platform-fee-percent)) u10000))
            (seller-proceeds (- price platform-fee))
        )
        ;; Transfer payment to seller
        (try! (stx-transfer? seller-proceeds tx-sender seller))

        ;; Transfer platform fee to contract owner
        (try! (stx-transfer? platform-fee tx-sender contract-owner))

        ;; Transfer NFT to buyer
        (try! (nft-transfer? virtual-land parcel-id seller tx-sender))

        ;; Update parcel metadata
        (map-set parcels parcel-id (merge parcel {
            owner: tx-sender,
            last-sale-price: price
        }))

        ;; Remove listing
        (map-delete listings parcel-id)

        ;; Update statistics
        (var-set total-volume (+ (var-get total-volume) price))
        (update-user-parcel-count seller false)
        (update-user-parcel-count tx-sender true)
        (update-world-stats (get world-id parcel) price false)

        (ok true)
    )
)

;; Transfer a parcel to another user
(define-public (transfer-parcel (parcel-id uint) (recipient principal))
    (let
        (
            (parcel (unwrap! (map-get? parcels parcel-id) err-parcel-not-found))
        )
        ;; Verify ownership
        (asserts! (is-eq (get owner parcel) tx-sender) err-not-token-owner)

        ;; Remove any active listing
        (map-delete listings parcel-id)

        ;; Transfer NFT
        (try! (nft-transfer? virtual-land parcel-id tx-sender recipient))

        ;; Update parcel metadata
        (map-set parcels parcel-id (merge parcel {owner: recipient}))

        ;; Update user counters
        (update-user-parcel-count tx-sender false)
        (update-user-parcel-count recipient true)

        (ok true)
    )
)

;; Update platform fee (owner only)
(define-public (set-platform-fee (new-fee-percent uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee-percent u1000) err-invalid-price) ;; Max 10%
        (var-set platform-fee-percent new-fee-percent)
        (ok true)
    )
)

;; read only functions
;;

;; Get parcel details
(define-read-only (get-parcel (parcel-id uint))
    (map-get? parcels parcel-id)
)

;; Get listing details
(define-read-only (get-listing (parcel-id uint))
    (map-get? listings parcel-id)
)

;; Get parcel owner
(define-read-only (get-owner (parcel-id uint))
    (ok (nft-get-owner? virtual-land parcel-id))
)

;; Get parcel by coordinates
(define-read-only (get-parcel-by-coordinates (world-id (string-ascii 50)) (x-coord int) (y-coord int))
    (let
        (
            (parcel-id (map-get? coordinate-registry {world-id: world-id, x: x-coord, y: y-coord}))
        )
        (match parcel-id
            id (map-get? parcels id)
            none
        )
    )
)

;; Get user's parcel count
(define-read-only (get-user-parcel-count (user principal))
    (default-to u0 (map-get? user-parcel-count user))
)

;; Get world statistics
(define-read-only (get-world-stats (world-id (string-ascii 50)))
    (map-get? world-stats world-id)
)

;; Get platform statistics
(define-read-only (get-platform-stats)
    (ok {
        total-parcels: (var-get total-parcels),
        total-volume: (var-get total-volume),
        next-parcel-id: (var-get next-parcel-id)
    })
)

;; Get platform fee
(define-read-only (get-platform-fee)
    (ok (var-get platform-fee-percent))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok contract-owner)
)

;; private functions
;;

;; Update user parcel count
(define-private (update-user-parcel-count (user principal) (increment bool))
    (let
        (
            (current-count (default-to u0 (map-get? user-parcel-count user)))
        )
        (map-set user-parcel-count user
            (if increment
                (+ current-count u1)
                (if (> current-count u0) (- current-count u1) u0)
            )
        )
    )
)

;; Update world statistics
(define-private (update-world-stats (world-id (string-ascii 50)) (sale-volume uint) (increment-parcels bool))
    (let
        (
            (current-stats (default-to {total-parcels: u0, total-volume: u0} (map-get? world-stats world-id)))
        )
        (map-set world-stats world-id {
            total-parcels: (if increment-parcels
                (+ (get total-parcels current-stats) u1)
                (get total-parcels current-stats)
            ),
            total-volume: (+ (get total-volume current-stats) sale-volume)
        })
    )
)
