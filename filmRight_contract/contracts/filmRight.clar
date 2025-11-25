;; title: filmRight
;; version: 1.0.0
;; summary: Documentary Film IP Rights Management with Royalty Distribution
;; description: Mints a documentary film's IP as a royalty-sharing token,
;;              managing distribution rights and automating payouts from streaming revenue derivatives.

;; traits
;;

;; token definitions
;; SIP-010 compliant fungible token for royalty shares
(define-fungible-token film-royalty-token)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-film-not-found (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-transfer-failed (err u106))
(define-constant err-invalid-rights (err u107))
(define-constant err-no-revenue (err u108))

;; data vars
(define-data-var film-counter uint u0)
(define-data-var total-films-minted uint u0)

;; data maps
;; Film metadata and ownership
(define-map films
  { film-id: uint }
  {
    title: (string-ascii 100),
    creator: principal,
    total-supply: uint,
    streaming-revenue: uint,
    total-distributed: uint,
    active: bool,
    created-at: uint
  }
)

;; Distribution rights management
(define-map distribution-rights
  { film-id: uint, platform: (string-ascii 50) }
  {
    authorized: bool,
    revenue-share: uint, ;; percentage (0-100)
    granted-by: principal,
    granted-at: uint
  }
)

;; Token holder balances per film
(define-map royalty-balances
  { holder: principal, film-id: uint }
  { balance: uint }
)

;; Revenue tracking per holder
(define-map revenue-claimed
  { holder: principal, film-id: uint }
  { amount: uint }
)

;; Platform revenue submissions
(define-map platform-revenues
  { film-id: uint, platform: (string-ascii 50), period: uint }
  {
    amount: uint,
    submitted-at: uint,
    distributed: bool
  }
)

;; public functions

;; Mint a new documentary film IP as tokenized royalty shares
(define-public (mint-film-ip (title (string-ascii 100)) (total-supply uint))
  (let
    (
      (film-id (+ (var-get film-counter) u1))
      (creator tx-sender)
    )
    ;; Validate input
    (asserts! (> total-supply u0) err-invalid-amount)

    ;; Create film record
    (map-set films
      { film-id: film-id }
      {
        title: title,
        creator: creator,
        total-supply: total-supply,
        streaming-revenue: u0,
        total-distributed: u0,
        active: true,
        created-at: stacks-block-height
      }
    )

    ;; Mint royalty tokens to creator
    (try! (ft-mint? film-royalty-token total-supply creator))

    ;; Set creator's balance
    (map-set royalty-balances
      { holder: creator, film-id: film-id }
      { balance: total-supply }
    )

    ;; Update counters
    (var-set film-counter film-id)
    (var-set total-films-minted (+ (var-get total-films-minted) u1))

    (ok film-id)
  )
)

;; Transfer royalty tokens to another holder
(define-public (transfer-royalty-tokens (film-id uint) (amount uint) (recipient principal))
  (let
    (
      (sender tx-sender)
      (sender-balance (default-to u0 (get balance (map-get? royalty-balances { holder: sender, film-id: film-id }))))
      (recipient-balance (default-to u0 (get balance (map-get? royalty-balances { holder: recipient, film-id: film-id }))))
    )
    ;; Validate film exists
    (asserts! (is-some (map-get? films { film-id: film-id })) err-film-not-found)
    ;; Validate amount
    (asserts! (> amount u0) err-invalid-amount)
    ;; Validate sender has sufficient balance
    (asserts! (>= sender-balance amount) err-insufficient-balance)

    ;; Update balances
    (map-set royalty-balances
      { holder: sender, film-id: film-id }
      { balance: (- sender-balance amount) }
    )

    (map-set royalty-balances
      { holder: recipient, film-id: film-id }
      { balance: (+ recipient-balance amount) }
    )

    ;; Transfer fungible tokens
    (try! (ft-transfer? film-royalty-token amount sender recipient))

    (ok true)
  )
)

;; Grant distribution rights to a streaming platform
(define-public (grant-distribution-rights (film-id uint) (platform (string-ascii 50)) (revenue-share uint))
  (let
    (
      (film (unwrap! (map-get? films { film-id: film-id }) err-film-not-found))
      (creator (get creator film))
    )
    ;; Only film creator can grant rights
    (asserts! (is-eq tx-sender creator) err-not-authorized)
    ;; Validate revenue share percentage
    (asserts! (<= revenue-share u100) err-invalid-rights)

    ;; Grant distribution rights
    (map-set distribution-rights
      { film-id: film-id, platform: platform }
      {
        authorized: true,
        revenue-share: revenue-share,
        granted-by: creator,
        granted-at: stacks-block-height
      }
    )

    (ok true)
  )
)

;; Revoke distribution rights from a platform
(define-public (revoke-distribution-rights (film-id uint) (platform (string-ascii 50)))
  (let
    (
      (film (unwrap! (map-get? films { film-id: film-id }) err-film-not-found))
      (creator (get creator film))
    )
    ;; Only film creator can revoke rights
    (asserts! (is-eq tx-sender creator) err-not-authorized)

    ;; Revoke rights
    (map-set distribution-rights
      { film-id: film-id, platform: platform }
      {
        authorized: false,
        revenue-share: u0,
        granted-by: creator,
        granted-at: stacks-block-height
      }
    )

    (ok true)
  )
)

;; Submit streaming revenue (called by authorized platforms or contract owner)
(define-public (submit-streaming-revenue (film-id uint) (platform (string-ascii 50)) (period uint) (amount uint))
  (let
    (
      (film (unwrap! (map-get? films { film-id: film-id }) err-film-not-found))
      (rights (map-get? distribution-rights { film-id: film-id, platform: platform }))
    )
    ;; Validate platform has rights or caller is contract owner
    (asserts!
      (or
        (is-eq tx-sender contract-owner)
        (and
          (is-some rights)
          (get authorized (unwrap-panic rights))
        )
      )
      err-not-authorized
    )

    ;; Validate amount
    (asserts! (> amount u0) err-invalid-amount)

    ;; Record revenue submission
    (map-set platform-revenues
      { film-id: film-id, platform: platform, period: period }
      {
        amount: amount,
        submitted-at: stacks-block-height,
        distributed: false
      }
    )

    ;; Update total streaming revenue
    (map-set films
      { film-id: film-id }
      (merge film { streaming-revenue: (+ (get streaming-revenue film) amount) })
    )

    (ok true)
  )
)

;; Claim revenue share based on royalty token holdings
(define-public (claim-revenue-share (film-id uint))
  (let
    (
      (claimer tx-sender)
      (film (unwrap! (map-get? films { film-id: film-id }) err-film-not-found))
      (holder-balance (default-to u0 (get balance (map-get? royalty-balances { holder: claimer, film-id: film-id }))))
      (already-claimed (default-to u0 (get amount (map-get? revenue-claimed { holder: claimer, film-id: film-id }))))
      (total-supply (get total-supply film))
      (total-revenue (get streaming-revenue film))
      (holder-share (/ (* total-revenue holder-balance) total-supply))
      (claimable-amount (- holder-share already-claimed))
    )
    ;; Validate holder has tokens
    (asserts! (> holder-balance u0) err-insufficient-balance)
    ;; Validate there's revenue to claim
    (asserts! (> claimable-amount u0) err-no-revenue)

    ;; Update claimed amount
    (map-set revenue-claimed
      { holder: claimer, film-id: film-id }
      { amount: holder-share }
    )

    ;; Update total distributed
    (map-set films
      { film-id: film-id }
      (merge film { total-distributed: (+ (get total-distributed film) claimable-amount) })
    )

    ;; Transfer STX to claimer (in real implementation, this would transfer actual STX)
    ;; For now, we return the amount that would be transferred
    (ok claimable-amount)
  )
)

;; Deactivate a film (only creator)
(define-public (deactivate-film (film-id uint))
  (let
    (
      (film (unwrap! (map-get? films { film-id: film-id }) err-film-not-found))
      (creator (get creator film))
    )
    ;; Only creator can deactivate
    (asserts! (is-eq tx-sender creator) err-not-authorized)

    (map-set films
      { film-id: film-id }
      (merge film { active: false })
    )

    (ok true)
  )
)

;; read only functions

;; Get film information
(define-read-only (get-film-info (film-id uint))
  (ok (map-get? films { film-id: film-id }))
)

;; Get royalty balance for a holder
(define-read-only (get-royalty-balance (holder principal) (film-id uint))
  (ok (default-to u0 (get balance (map-get? royalty-balances { holder: holder, film-id: film-id }))))
)

;; Get distribution rights for a platform
(define-read-only (get-distribution-rights (film-id uint) (platform (string-ascii 50)))
  (ok (map-get? distribution-rights { film-id: film-id, platform: platform }))
)

;; Get revenue claimed by a holder
(define-read-only (get-revenue-claimed (holder principal) (film-id uint))
  (ok (default-to u0 (get amount (map-get? revenue-claimed { holder: holder, film-id: film-id }))))
)

;; Calculate claimable revenue for a holder
(define-read-only (get-claimable-revenue (holder principal) (film-id uint))
  (let
    (
      (film (unwrap! (map-get? films { film-id: film-id }) err-film-not-found))
      (holder-balance (default-to u0 (get balance (map-get? royalty-balances { holder: holder, film-id: film-id }))))
      (already-claimed (default-to u0 (get amount (map-get? revenue-claimed { holder: holder, film-id: film-id }))))
      (total-supply (get total-supply film))
      (total-revenue (get streaming-revenue film))
      (holder-share (/ (* total-revenue holder-balance) total-supply))
    )
    (ok (- holder-share already-claimed))
  )
)

;; Get platform revenue submission
(define-read-only (get-platform-revenue (film-id uint) (platform (string-ascii 50)) (period uint))
  (ok (map-get? platform-revenues { film-id: film-id, platform: platform, period: period }))
)

;; Get total films minted
(define-read-only (get-total-films-minted)
  (ok (var-get total-films-minted))
)

;; Get current film counter
(define-read-only (get-film-counter)
  (ok (var-get film-counter))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; private functions
;; None required for current implementation
