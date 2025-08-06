;; AquaVault - Ocean-Themed STX Liquidity Protocol
;; Channels STX liquidity through deep sea staking trenches

;; Ocean guardian
(define-constant OCEAN-GUARDIAN tx-sender)

;; Storm warnings
(define-constant ERR-UNAUTHORIZED-DIVER (err u200))
(define-constant ERR-INSUFFICIENT-CURRENT (err u201))
(define-constant ERR-TRENCH-NOT-FOUND (err u202))
(define-constant ERR-MINIMUM-TIDE (err u203))
(define-constant ERR-INVALID-DEPTH (err u204))
(define-constant ERR-TRENCH-OVERFLOW (err u205))
(define-constant ERR-TREASURE-LOCKED (err u206))
(define-constant ERR-REEF-EXISTS (err u207))

;; Ocean constants
(define-constant MIN-TIDE-DEPTH u1000000) ;; 1 STX minimum tide
(define-constant OCEAN-TAX u250) ;; 2.5% ocean tax (basis points)
(define-constant MAX-TRENCHES u10)
(define-constant TIDAL-CYCLES u2100) ;; Blocks per tidal cycle

;; Ocean data
(define-data-var total-ocean-depth uint u0)
(define-data-var treasure-vault uint u0)
(define-data-var active-trenches uint u0)
(define-data-var storm-warning bool false)

;; Deep sea trenches
(define-map ocean-trenches
  { trench-id: uint }
  {
    coral-reef: { version: (buff 1), hashbytes: (buff 32) },
    depth-staked: uint,
    divers: uint,
    current-cycle: uint,
    flow-state: (string-ascii 20), ;; "flowing", "staking", "resting"
    tide-yield: uint, ;; Basis points
    max-depth: uint,
    lock-tides: uint,
    spawned-at: uint
  }
)

;; Diver expeditions
(define-map diver-expeditions
  { diver: principal, trench-id: uint }
  {
    depth-contributed: uint,
    pearl-shares: uint,
    dove-at: uint,
    last-harvest: uint,
    surface-at: uint
  }
)

;; Trench performance logs
(define-map trench-performance
  { trench-id: uint, tide: uint }
  {
    treasures-found: uint,
    total-depth: uint,
    actual-yield: uint
  }
)

;; Diver's total treasures
(define-map diver-treasures
  { diver: principal }
  {
    total-depth: uint,
    total-pearls: uint,
    total-treasures: uint
  }
)

;; Current events
(define-data-var last-wave-id uint u0)

;; Pearl share calculations
(define-private (calculate-pearl-shares (depth uint) (trench-total uint) (total-pearls uint))
  (if (is-eq total-pearls u0)
    depth ;; First dive gets 1:1 pearls
    (/ (* depth total-pearls) trench-total)
  )
)

;; Create a new ocean trench
(define-public (spawn-trench 
  (trench-id uint)
  (coral-reef { version: (buff 1), hashbytes: (buff 32) })
  (max-depth uint)
  (lock-tides uint)
  (estimated-yield uint))
  (begin
    (asserts! (is-eq tx-sender OCEAN-GUARDIAN) ERR-UNAUTHORIZED-DIVER)
    (asserts! (< (var-get active-trenches) MAX-TRENCHES) ERR-TRENCH-OVERFLOW)
    (asserts! (is-none (map-get? ocean-trenches { trench-id: trench-id })) ERR-REEF-EXISTS)
    
    (map-set ocean-trenches
      { trench-id: trench-id }
      {
        coral-reef: coral-reef,
        depth-staked: u0,
        divers: u0,
        current-cycle: u0,
        flow-state: "flowing",
        tide-yield: estimated-yield,
        max-depth: max-depth,
        lock-tides: lock-tides,
        spawned-at: stacks-block-height
      }
    )
    
    (var-set active-trenches (+ (var-get active-trenches) u1))
    (ok trench-id)
  )
)

;; Dive into specific trench
(define-public (dive-into-trench (trench-id uint) (depth uint))
  (let (
    (trench (unwrap! (map-get? ocean-trenches { trench-id: trench-id }) ERR-TRENCH-NOT-FOUND))
    (diver-exp (default-to 
      { depth-contributed: u0, pearl-shares: u0, dove-at: u0, last-harvest: u0, surface-at: u0 }
      (map-get? diver-expeditions { diver: tx-sender, trench-id: trench-id })))
    (current-pearls (calculate-pearl-shares depth (get depth-staked trench) (get depth-staked trench)))
  )
    (asserts! (not (var-get storm-warning)) ERR-UNAUTHORIZED-DIVER)
    (asserts! (>= depth MIN-TIDE-DEPTH) ERR-MINIMUM-TIDE)
    (asserts! (is-eq (get flow-state trench) "flowing") ERR-TRENCH-NOT-FOUND)
    (asserts! (<= (+ (get depth-staked trench) depth) (get max-depth trench)) ERR-TRENCH-OVERFLOW)
    
    ;; Transfer STX from diver
    (try! (stx-transfer? depth tx-sender (as-contract tx-sender)))
    
    ;; Update trench data
    (map-set ocean-trenches
      { trench-id: trench-id }
      (merge trench {
        depth-staked: (+ (get depth-staked trench) depth),
        divers: (if (is-eq (get depth-contributed diver-exp) u0) 
                 (+ (get divers trench) u1)
                 (get divers trench))
      })
    )
    
    ;; Update diver expedition
    (map-set diver-expeditions
      { diver: tx-sender, trench-id: trench-id }
      {
        depth-contributed: (+ (get depth-contributed diver-exp) depth),
        pearl-shares: (+ (get pearl-shares diver-exp) current-pearls),
        dove-at: (if (is-eq (get depth-contributed diver-exp) u0) stacks-block-height (get dove-at diver-exp)),
        last-harvest: stacks-block-height,
        surface-at: (+ stacks-block-height (* (get lock-tides trench) TIDAL-CYCLES))
      }
    )
    
    ;; Update ocean totals
    (var-set total-ocean-depth (+ (var-get total-ocean-depth) depth))
    
    (ok current-pearls)
  )
)

;; Smart dive - automatically finds best trench
(define-public (smart-dive (depth uint))
  (let (
    (best-trench (find-deepest-trench))
  )
    (asserts! (is-some best-trench) ERR-TRENCH-NOT-FOUND)
    (dive-into-trench (unwrap-panic best-trench) depth)
  )
)

;; Find the deepest available trench
(define-private (find-deepest-trench)
  (let (
    (trench-1 (map-get? ocean-trenches { trench-id: u1 }))
    (trench-2 (map-get? ocean-trenches { trench-id: u2 }))
    (trench-3 (map-get? ocean-trenches { trench-id: u3 }))
  )
    (if (and (is-some trench-1) 
             (is-eq (get flow-state (unwrap-panic trench-1)) "flowing")
             (< (get depth-staked (unwrap-panic trench-1)) (get max-depth (unwrap-panic trench-1))))
      (some u1)
      (if (and (is-some trench-2) 
               (is-eq (get flow-state (unwrap-panic trench-2)) "flowing")
               (< (get depth-staked (unwrap-panic trench-2)) (get max-depth (unwrap-panic trench-2))))
        (some u2)
        (if (and (is-some trench-3) 
                 (is-eq (get flow-state (unwrap-panic trench-3)) "flowing")
                 (< (get depth-staked (unwrap-panic trench-3)) (get max-depth (unwrap-panic trench-3))))
          (some u3)
          none
        )
      )
    )
  )
)

;; Surface from trench (after lock period)
(define-public (surface-from-trench (trench-id uint) (pearls-to-cash uint))
  (let (
    (trench (unwrap! (map-get? ocean-trenches { trench-id: trench-id }) ERR-TRENCH-NOT-FOUND))
    (diver-exp (unwrap! (map-get? diver-expeditions { diver: tx-sender, trench-id: trench-id }) ERR-INSUFFICIENT-CURRENT))
    (surface-amount (/ (* pearls-to-cash (get depth-staked trench)) (get depth-staked trench)))
    (ocean-tax-amount (/ (* surface-amount OCEAN-TAX) u10000))
    (diver-amount (- surface-amount ocean-tax-amount))
  )
    (asserts! (>= stacks-block-height (get surface-at diver-exp)) ERR-TREASURE-LOCKED)
    (asserts! (>= (get pearl-shares diver-exp) pearls-to-cash) ERR-INSUFFICIENT-CURRENT)
    (asserts! (is-eq (get flow-state trench) "flowing") ERR-TRENCH-NOT-FOUND)
    
    ;; Update diver expedition
    (map-set diver-expeditions
      { diver: tx-sender, trench-id: trench-id }
      (merge diver-exp {
        depth-contributed: (- (get depth-contributed diver-exp) surface-amount),
        pearl-shares: (- (get pearl-shares diver-exp) pearls-to-cash)
      })
    )
    
    ;; Update trench
    (map-set ocean-trenches
      { trench-id: trench-id }
      (merge trench {
        depth-staked: (- (get depth-staked trench) surface-amount)
      })
    )
    
    ;; Transfer STX to diver and collect tax
    (try! (as-contract (stx-transfer? diver-amount tx-sender tx-sender)))
    (var-set treasure-vault (+ (var-get treasure-vault) ocean-tax-amount))
    (var-set total-ocean-depth (- (var-get total-ocean-depth) surface-amount))
    
    (ok diver-amount)
  )
)

;; Harvest ocean treasures
(define-public (harvest-treasures (trench-id uint))
  (let (
    (trench (unwrap! (map-get? ocean-trenches { trench-id: trench-id }) ERR-TRENCH-NOT-FOUND))
    (diver-exp (unwrap! (map-get? diver-expeditions { diver: tx-sender, trench-id: trench-id }) ERR-INSUFFICIENT-CURRENT))
    (estimated-treasures (/ (* (get depth-contributed diver-exp) (get tide-yield trench)) u10000))
  )
    ;; Update last harvest
    (map-set diver-expeditions
      { diver: tx-sender, trench-id: trench-id }
      (merge diver-exp { last-harvest: stacks-block-height })
    )
    
    (ok estimated-treasures)
  )
)

;; Admin function to update trench flow
(define-public (update-trench-flow (trench-id uint) (new-flow (string-ascii 20)))
  (let (
    (trench (unwrap! (map-get? ocean-trenches { trench-id: trench-id }) ERR-TRENCH-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender OCEAN-GUARDIAN) ERR-UNAUTHORIZED-DIVER)
    
    (map-set ocean-trenches
      { trench-id: trench-id }
      (merge trench { flow-state: new-flow })
    )
    
    (ok true)
  )
)

;; Storm warning toggle
(define-public (toggle-storm-warning)
  (begin
    (asserts! (is-eq tx-sender OCEAN-GUARDIAN) ERR-UNAUTHORIZED-DIVER)
    (var-set storm-warning (not (var-get storm-warning)))
    (ok (var-get storm-warning))
  )
)

;; Read-only functions

;; Get trench information
(define-read-only (get-trench-info (trench-id uint))
  (map-get? ocean-trenches { trench-id: trench-id })
)

;; Get diver expedition information
(define-read-only (get-diver-expedition (diver principal) (trench-id uint))
  (map-get? diver-expeditions { diver: diver, trench-id: trench-id })
)

;; Get ocean protocol stats
(define-read-only (get-ocean-stats)
  {
    total-ocean-depth: (var-get total-ocean-depth),
    active-trenches: (var-get active-trenches),
    treasure-vault: (var-get treasure-vault),
    storm-warning: (var-get storm-warning)
  }
)

;; Calculate potential treasure yield
(define-read-only (calculate-treasure-yield (trench-id uint) (depth uint) (tides uint))
  (let (
    (trench (unwrap! (map-get? ocean-trenches { trench-id: trench-id }) ERR-TRENCH-NOT-FOUND))
    (annual-treasures (/ (* depth (get tide-yield trench)) u10000))
    (tide-treasures (/ (* annual-treasures tides) u26))
  )
    (ok tide-treasures)
  )
)

;; Get all flowing trenches
(define-read-only (get-flowing-trenches)
  {
    trench-1: (map-get? ocean-trenches { trench-id: u1 }),
    trench-2: (map-get? ocean-trenches { trench-id: u2 }),
    trench-3: (map-get? ocean-trenches { trench-id: u3 })
  }
)