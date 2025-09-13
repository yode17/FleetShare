;; FleetShare - Decentralized Truck Sharing Platform
;; Enables logistics companies to rent unused fleet capacity with automated payments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-rental-active (err u106))
(define-constant err-rental-expired (err u107))
(define-constant err-invalid-input (err u108))

;; Data Variables
(define-data-var platform-fee-rate uint u250) ;; 2.5% in basis points
(define-data-var next-fleet-id uint u1)
(define-data-var next-rental-id uint u1)

;; Data Maps
(define-map fleets
  { fleet-id: uint }
  {
    owner: principal,
    truck-type: (string-ascii 50),
    capacity-tons: uint,
    location: (string-ascii 100),
    daily-rate: uint,
    available: bool,
    created-at: uint
  }
)

(define-map rentals
  { rental-id: uint }
  {
    fleet-id: uint,
    renter: principal,
    owner: principal,
    start-date: uint,
    end-date: uint,
    total-amount: uint,
    status: (string-ascii 20),
    created-at: uint
  }
)

(define-map company-profiles
  { company: principal }
  {
    name: (string-ascii 100),
    verified: bool,
    total-rentals: uint,
    reputation-score: uint
  }
)

;; Read-only functions
(define-read-only (get-fleet (fleet-id uint))
  (map-get? fleets { fleet-id: fleet-id })
)

(define-read-only (get-rental (rental-id uint))
  (map-get? rentals { rental-id: rental-id })
)

(define-read-only (get-company-profile (company principal))
  (map-get? company-profiles { company: company })
)

(define-read-only (get-platform-fee-rate)
  (var-get platform-fee-rate)
)

(define-read-only (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-rate)) u10000)
)

;; Public functions
(define-public (register-company (name (string-ascii 100)))
  (let ((existing-profile (map-get? company-profiles { company: tx-sender })))
    (begin
      (asserts! (> (len name) u0) err-invalid-input)
      (if (is-some existing-profile)
        err-already-exists
        (ok (map-set company-profiles
          { company: tx-sender }
          {
            name: name,
            verified: false,
            total-rentals: u0,
            reputation-score: u100
          }
        ))
      )
    )
  )
)

(define-public (list-fleet (truck-type (string-ascii 50)) (capacity-tons uint) (location (string-ascii 100)) (daily-rate uint))
  (let ((fleet-id (var-get next-fleet-id)))
    (begin
      (asserts! (> (len truck-type) u0) err-invalid-input)
      (asserts! (> (len location) u0) err-invalid-input)
      (asserts! (> daily-rate u0) err-invalid-amount)
      (asserts! (> capacity-tons u0) err-invalid-amount)
      (map-set fleets
        { fleet-id: fleet-id }
        {
          owner: tx-sender,
          truck-type: truck-type,
          capacity-tons: capacity-tons,
          location: location,
          daily-rate: daily-rate,
          available: true,
          created-at: block-height
        }
      )
      (var-set next-fleet-id (+ fleet-id u1))
      (ok fleet-id)
    )
  )
)

(define-public (rent-fleet (fleet-id uint) (days uint))
  (let (
    (fleet (unwrap! (map-get? fleets { fleet-id: fleet-id }) err-not-found))
    (rental-id (var-get next-rental-id))
    (daily-rate (get daily-rate fleet))
    (total-amount (* daily-rate days))
    (platform-fee (calculate-platform-fee total-amount))
    (owner-amount (- total-amount platform-fee))
  )
    (begin
      (asserts! (> fleet-id u0) err-invalid-input)
      (asserts! (get available fleet) err-rental-active)
      (asserts! (> days u0) err-invalid-amount)
      (asserts! (not (is-eq tx-sender (get owner fleet))) err-unauthorized)

      ;; Transfer payment
      (try! (stx-transfer? total-amount tx-sender (as-contract tx-sender)))
      (try! (as-contract (stx-transfer? owner-amount tx-sender (get owner fleet))))

      ;; Create rental record
      (map-set rentals
        { rental-id: rental-id }
        {
          fleet-id: fleet-id,
          renter: tx-sender,
          owner: (get owner fleet),
          start-date: block-height,
          end-date: (+ block-height (* days u144)), ;; Assuming ~144 blocks per day
          total-amount: total-amount,
          status: "active",
          created-at: block-height
        }
      )

      ;; Mark fleet as unavailable
      (map-set fleets
        { fleet-id: fleet-id }
        (merge fleet { available: false })
      )

      ;; Update company stats
      (update-company-stats tx-sender)

      (var-set next-rental-id (+ rental-id u1))
      (ok rental-id)
    )
  )
)

(define-public (complete-rental (rental-id uint))
  (let (
    (rental (unwrap! (map-get? rentals { rental-id: rental-id }) err-not-found))
    (fleet-id (get fleet-id rental))
    (fleet (unwrap! (map-get? fleets { fleet-id: fleet-id }) err-not-found))
  )
    (begin
      (asserts! (> rental-id u0) err-invalid-input)
      (asserts! (or (is-eq tx-sender (get renter rental)) (is-eq tx-sender (get owner rental))) err-unauthorized)
      (asserts! (is-eq (get status rental) "active") err-not-found)

      ;; Update rental status
      (map-set rentals
        { rental-id: rental-id }
        (merge rental { status: "completed" })
      )

      ;; Make fleet available again
      (map-set fleets
        { fleet-id: fleet-id }
        (merge fleet { available: true })
      )

      (ok true)
    )
  )
)

(define-public (update-fleet-availability (fleet-id uint) (available bool))
  (let ((fleet (unwrap! (map-get? fleets { fleet-id: fleet-id }) err-not-found)))
    (begin
      (asserts! (> fleet-id u0) err-invalid-input)
      (asserts! (is-eq tx-sender (get owner fleet)) err-unauthorized)
      (map-set fleets
        { fleet-id: fleet-id }
        (merge fleet { available: available })
      )
      (ok true)
    )
  )
)

;; Private functions
(define-private (update-company-stats (company principal))
  (let ((profile (default-to 
    { name: "", verified: false, total-rentals: u0, reputation-score: u100 }
    (map-get? company-profiles { company: company })
  )))
    (map-set company-profiles
      { company: company }
      (merge profile { total-rentals: (+ (get total-rentals profile) u1) })
    )
  )
)

;; Admin functions
(define-public (set-platform-fee-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-rate u1000) err-invalid-amount) ;; Max 10%
    (var-set platform-fee-rate new-rate)
    (ok true)
  )
)

(define-public (verify-company (company principal))
  (let ((profile (unwrap! (map-get? company-profiles { company: company }) err-not-found)))
    (begin
      (asserts! (is-eq tx-sender contract-owner) err-owner-only)
      (asserts! (not (is-eq company tx-sender)) err-invalid-input)
      (map-set company-profiles
        { company: company }
        (merge profile { verified: true })
      )
      (ok true)
    )
  )
)

;; Emergency functions
(define-public (withdraw-platform-fees)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (as-contract (stx-transfer? (stx-get-balance tx-sender) tx-sender contract-owner))
  )
)
