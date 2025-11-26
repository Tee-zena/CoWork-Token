;; CoWork Token - Advanced Coworking Space Membership Billing
;; A comprehensive smart contract for managing coworking space memberships with extended features

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-insufficient-payment (err u103))
(define-constant err-membership-expired (err u104))
(define-constant err-invalid-referral (err u105))
(define-constant err-desk-unavailable (err u106))
(define-constant err-already-checked-in (err u107))
(define-constant err-not-checked-in (err u108))
(define-constant err-booking-conflict (err u109))
(define-constant err-invalid-plan (err u110))
(define-constant err-max-guests-exceeded (err u111))

;; Membership pricing (in microSTX)
(define-data-var monthly-price uint u50000000)     ;; 50 STX
(define-data-var quarterly-price uint u135000000)  ;; 135 STX (10% discount)
(define-data-var annual-price uint u480000000)     ;; 480 STX (20% discount)
(define-data-var daily-price uint u2000000)        ;; 2 STX
(define-data-var guest-pass-price uint u1000000)   ;; 1 STX

;; Space management
(define-data-var total-desks uint u50)
(define-data-var available-desks uint u50)
(define-data-var total-meeting-rooms uint u5)

;; Loyalty and referral
(define-data-var referral-bonus uint u5000000)  ;; 5 STX reward
(define-data-var loyalty-points-rate uint u10)  ;; 10 points per STX spent

;; Data Maps

;; Core membership data
(define-map memberships
  principal
  {
    start-block: uint,
    end-block: uint,
    membership-type: (string-ascii 20),
    tier: (string-ascii 20),
    total-paid: uint,
    loyalty-points: uint,
    referral-count: uint,
    auto-renew: bool,
    desk-number: (optional uint)
  }
)

;; Check-in/out tracking
(define-map daily-checkins
  { member: principal, date: uint }
  { 
    checked-in: bool,
    check-in-block: uint,
    check-out-block: (optional uint),
    desk-used: (optional uint)
  }
)

;; Meeting room bookings
(define-map meeting-bookings
  { room-id: uint, date: uint, time-slot: uint }
  {
    booked-by: principal,
    duration: uint,
    participants: uint
  }
)

;; Desk assignments
(define-map desk-assignments
  uint
  {
    assigned-to: (optional principal),
    desk-type: (string-ascii 20)
  }
)

;; Guest passes
(define-map guest-passes
  { host: principal, guest: principal, date: uint }
  {
    used: bool,
    check-in-block: (optional uint)
  }
)

;; Referral tracking
(define-map referrals
  principal
  {
    referred-by: principal,
    reward-claimed: bool
  }
)

;; Service add-ons
(define-map service-usage
  { member: principal, service: (string-ascii 30) }
  {
    units-used: uint,
    total-cost: uint
  }
)

;; Notification preferences
(define-map member-preferences
  principal
  {
    notifications-enabled: bool,
    preferred-desk-zone: (string-ascii 20),
    newsletter-subscribed: bool
  }
)

;; Read-only functions

(define-read-only (get-all-prices)
  (ok {
    monthly: (var-get monthly-price),
    quarterly: (var-get quarterly-price),
    annual: (var-get annual-price),
    daily: (var-get daily-price),
    guest-pass: (var-get guest-pass-price)
  })
)

(define-read-only (get-membership (member principal))
  (ok (map-get? memberships member))
)

(define-read-only (is-member-active (member principal))
  (let ((membership (map-get? memberships member)))
    (match membership
      member-data
        (ok (>= (get end-block member-data) stacks-block-height))
      (ok false)
    )
  )
)

(define-read-only (get-member-tier (member principal))
  (let ((membership (map-get? memberships member)))
    (match membership
      member-data
        (ok (get tier member-data))
      (ok "none")
    )
  )
)

(define-read-only (get-loyalty-points (member principal))
  (let ((membership (map-get? memberships member)))
    (match membership
      member-data
        (ok (get loyalty-points member-data))
      (ok u0)
    )
  )
)

(define-read-only (get-desk-availability)
  (ok {
    total: (var-get total-desks),
    available: (var-get available-desks)
  })
)

(define-read-only (get-check-in-status (member principal) (date uint))
  (ok (map-get? daily-checkins { member: member, date: date }))
)

(define-read-only (get-meeting-booking (room-id uint) (date uint) (time-slot uint))
  (ok (map-get? meeting-bookings { room-id: room-id, date: date, time-slot: time-slot }))
)

(define-read-only (get-desk-assignment (desk-number uint))
  (ok (map-get? desk-assignments desk-number))
)

(define-read-only (get-referral-info (member principal))
  (ok (map-get? referrals member))
)

(define-read-only (get-contract-balance)
  (ok (stx-get-balance (as-contract tx-sender)))
)

;; Public functions - Membership Management

(define-public (purchase-membership (plan (string-ascii 20)) (referrer (optional principal)))
  (let
    (
      (price (if (is-eq plan "monthly")
                 (var-get monthly-price)
                 (if (is-eq plan "quarterly")
                     (var-get quarterly-price)
                     (if (is-eq plan "annual")
                         (var-get annual-price)
                         u0))))
      (duration (if (is-eq plan "monthly")
                    u4320
                    (if (is-eq plan "quarterly")
                        u12960
                        (if (is-eq plan "annual")
                            u51840
                            u0))))
      (tier (if (is-eq plan "annual") "gold" (if (is-eq plan "quarterly") "silver" "bronze")))
      (existing-member (map-get? memberships tx-sender))
      (loyalty-earned (* price (var-get loyalty-points-rate)))
    )
    ;; Validate plan
    (asserts! (> price u0) err-invalid-plan)
    (asserts! (is-none existing-member) err-already-member)
    
    ;; Transfer payment to contract
    (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
    
    ;; Process referral if provided
    (match referrer
      ref-principal
        (begin
          (if (is-some (map-get? memberships ref-principal))
              (begin
                (map-set referrals tx-sender {
                  referred-by: ref-principal,
                  reward-claimed: false
                })
                (let ((referrer-data (unwrap-panic (map-get? memberships ref-principal))))
                  (map-set memberships ref-principal
                    (merge referrer-data {
                      referral-count: (+ (get referral-count referrer-data) u1),
                      loyalty-points: (+ (get loyalty-points referrer-data) u100)
                    })
                  )
                )
              )
              false
          )
        )
      true
    )
    
    ;; Create membership
    (ok (map-set memberships tx-sender {
      start-block: stacks-block-height,
      end-block: (+ stacks-block-height duration),
      membership-type: plan,
      tier: tier,
      total-paid: price,
      loyalty-points: (/ loyalty-earned u1000000),
      referral-count: u0,
      auto-renew: false,
      desk-number: none
    }))
  )
)

(define-public (purchase-daily-pass)
  (let
    (
      (price (var-get daily-price))
      (blocks-per-day u144)
      (existing-member (map-get? memberships tx-sender))
    )
    (asserts! (is-none existing-member) err-already-member)
    (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
    
    (ok (map-set memberships tx-sender {
      start-block: stacks-block-height,
      end-block: (+ stacks-block-height blocks-per-day),
      membership-type: "daily",
      tier: "day-pass",
      total-paid: price,
      loyalty-points: u0,
      referral-count: u0,
      auto-renew: false,
      desk-number: none
    }))
  )
)

(define-public (renew-membership (plan (string-ascii 20)))
  (let
    (
      (price (if (is-eq plan "monthly")
                 (var-get monthly-price)
                 (if (is-eq plan "quarterly")
                     (var-get quarterly-price)
                     (var-get annual-price))))
      (duration (if (is-eq plan "monthly")
                    u4320
                    (if (is-eq plan "quarterly")
                        u12960
                        u51840)))
      (membership (unwrap! (map-get? memberships tx-sender) err-not-member))
      (loyalty-earned (* price (var-get loyalty-points-rate)))
    )
    (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
    
    (ok (map-set memberships tx-sender
      (merge membership {
        end-block: (+ (get end-block membership) duration),
        total-paid: (+ (get total-paid membership) price),
        loyalty-points: (+ (get loyalty-points membership) (/ loyalty-earned u1000000))
      })
    ))
  )
)

(define-public (toggle-auto-renew)
  (let
    (
      (membership (unwrap! (map-get? memberships tx-sender) err-not-member))
    )
    (ok (map-set memberships tx-sender
      (merge membership {
        auto-renew: (not (get auto-renew membership))
      })
    ))
  )
)

;; Check-in/out functions

(define-public (check-in (desk-number (optional uint)))
  (let
    (
      (membership (unwrap! (map-get? memberships tx-sender) err-not-member))
      (date (/ stacks-block-height u144))
      (existing-checkin (map-get? daily-checkins { member: tx-sender, date: date }))
    )
    (asserts! (>= (get end-block membership) stacks-block-height) err-membership-expired)
    (asserts! (is-none existing-checkin) err-already-checked-in)
    
    ;; Update available desks if desk specified
    (match desk-number
      desk
        (var-set available-desks (- (var-get available-desks) u1))
      true
    )
    
    (ok (map-set daily-checkins 
      { member: tx-sender, date: date }
      { 
        checked-in: true,
        check-in-block: stacks-block-height,
        check-out-block: none,
        desk-used: desk-number
      }
    ))
  )
)

(define-public (check-out)
  (let
    (
      (date (/ stacks-block-height u144))
      (checkin (unwrap! (map-get? daily-checkins { member: tx-sender, date: date }) err-not-checked-in))
    )
    (asserts! (get checked-in checkin) err-not-checked-in)
    
    ;; Return desk to available pool
    (match (get desk-used checkin)
      desk
        (var-set available-desks (+ (var-get available-desks) u1))
      true
    )
    
    (ok (map-set daily-checkins 
      { member: tx-sender, date: date }
      (merge checkin {
        check-out-block: (some stacks-block-height)
      })
    ))
  )
)

;; Meeting room booking

(define-public (book-meeting-room (room-id uint) (date uint) (time-slot uint) (duration uint) (participants uint))
  (let
    (
      (membership (unwrap! (map-get? memberships tx-sender) err-not-member))
      (existing-booking (map-get? meeting-bookings { room-id: room-id, date: date, time-slot: time-slot }))
    )
    (asserts! (>= (get end-block membership) stacks-block-height) err-membership-expired)
    (asserts! (is-none existing-booking) err-booking-conflict)
    (asserts! (<= room-id (var-get total-meeting-rooms)) err-desk-unavailable)
    
    (ok (map-set meeting-bookings
      { room-id: room-id, date: date, time-slot: time-slot }
      {
        booked-by: tx-sender,
        duration: duration,
        participants: participants
      }
    ))
  )
)

(define-public (cancel-meeting-booking (room-id uint) (date uint) (time-slot uint))
  (let
    (
      (booking (unwrap! (map-get? meeting-bookings { room-id: room-id, date: date, time-slot: time-slot }) err-booking-conflict))
    )
    (asserts! (is-eq (get booked-by booking) tx-sender) err-owner-only)
    (ok (map-delete meeting-bookings { room-id: room-id, date: date, time-slot: time-slot }))
  )
)

;; Guest pass system

(define-public (purchase-guest-pass (guest principal) (date uint))
  (let
    (
      (membership (unwrap! (map-get? memberships tx-sender) err-not-member))
      (price (var-get guest-pass-price))
      (tier (get tier membership))
      (max-guests (if (is-eq tier "gold") u5 (if (is-eq tier "silver") u3 u1)))
    )
    (asserts! (>= (get end-block membership) stacks-block-height) err-membership-expired)
    (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
    
    (ok (map-set guest-passes
      { host: tx-sender, guest: guest, date: date }
      {
        used: false,
        check-in-block: none
      }
    ))
  )
)

(define-public (use-guest-pass (host principal) (date uint))
  (let
    (
      (guest-pass (unwrap! (map-get? guest-passes { host: host, guest: tx-sender, date: date }) err-not-member))
    )
    (asserts! (not (get used guest-pass)) err-already-member)
    
    (ok (map-set guest-passes
      { host: host, guest: tx-sender, date: date }
      (merge guest-pass {
        used: true,
        check-in-block: (some stacks-block-height)
      })
    ))
  )
)

;; Loyalty rewards

(define-public (redeem-loyalty-points (points uint))
  (let
    (
      (membership (unwrap! (map-get? memberships tx-sender) err-not-member))
      (current-points (get loyalty-points membership))
    )
    (asserts! (>= current-points points) err-insufficient-payment)
    
    ;; Redeem 100 points = 1 STX discount on next renewal
    (ok (map-set memberships tx-sender
      (merge membership {
        loyalty-points: (- current-points points)
      })
    ))
  )
)

;; Member preferences

(define-public (set-preferences (notifications bool) (desk-zone (string-ascii 20)) (newsletter bool))
  (let
    (
      (membership (unwrap! (map-get? memberships tx-sender) err-not-member))
    )
    (ok (map-set member-preferences tx-sender {
      notifications-enabled: notifications,
      preferred-desk-zone: desk-zone,
      newsletter-subscribed: newsletter
    }))
  )
)

;; Admin functions

(define-public (assign-dedicated-desk (member principal) (desk-number uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let
      (
        (membership (unwrap! (map-get? memberships member) err-not-member))
      )
      (map-set memberships member
        (merge membership {
          desk-number: (some desk-number)
        })
      )
      (ok (map-set desk-assignments desk-number {
        assigned-to: (some member),
        desk-type: "dedicated"
      }))
    )
  )
)

(define-public (update-pricing (monthly uint) (quarterly uint) (annual uint) (daily uint) (guest uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set monthly-price monthly)
    (var-set quarterly-price quarterly)
    (var-set annual-price annual)
    (var-set daily-price daily)
    (var-set guest-pass-price guest)
    (ok true)
  )
)

(define-public (update-space-capacity (desks uint) (meeting-rooms uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set total-desks desks)
    (var-set available-desks desks)
    (var-set total-meeting-rooms meeting-rooms)
    (ok true)
  )
)

(define-public (withdraw-funds (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (as-contract (stx-transfer? amount tx-sender recipient))
  )
)

(define-public (cancel-membership (member principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete memberships member))
  )
)

(define-public (grant-bonus-points (member principal) (points uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let
      (
        (membership (unwrap! (map-get? memberships member) err-not-member))
      )
      (ok (map-set memberships member
        (merge membership {
          loyalty-points: (+ (get loyalty-points membership) points)
        })
      ))
    )
  )
)