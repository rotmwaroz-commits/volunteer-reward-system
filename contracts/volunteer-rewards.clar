;; Volunteer Reward System
;; A decentralized platform for tracking and rewarding verified volunteer contributions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-already-verified (err u106))
(define-constant err-not-verified (err u107))
(define-constant err-invalid-status (err u108))
(define-constant err-already-joined (err u109))
(define-constant err-not-joined (err u110))
(define-constant err-opportunity-full (err u111))
(define-constant err-opportunity-inactive (err u112))
(define-constant err-invalid-params (err u113))

;; Data Variables
(define-data-var next-opportunity-id uint u1)
(define-data-var next-contribution-id uint u1)
(define-data-var total-rewards-distributed uint u0)
(define-data-var total-volunteer-hours uint u0)

;; Data Maps

;; Organization registry
(define-map organizations
    principal
    {
        name: (string-ascii 100),
        registered-at: uint,
        active: bool,
        total-opportunities: uint,
        total-funded: uint
    }
)

;; Volunteer opportunities
(define-map opportunities
    uint
    {
        organization: principal,
        title: (string-ascii 200),
        description: (string-ascii 500),
        reward-per-hour: uint,
        total-hours-available: uint,
        hours-claimed: uint,
        max-volunteers: uint,
        current-volunteers: uint,
        start-block: uint,
        end-block: uint,
        active: bool,
        verifier: principal,
        total-funded: uint
    }
)

;; Volunteer participation in opportunities
(define-map volunteer-opportunities
    { volunteer: principal, opportunity-id: uint }
    {
        joined-at: uint,
        hours-contributed: uint,
        hours-verified: uint,
        total-earned: uint,
        active: bool
    }
)

;; Individual contributions
(define-map contributions
    uint
    {
        contribution-id: uint,
        volunteer: principal,
        opportunity-id: uint,
        hours: uint,
        timestamp: uint,
        description: (string-ascii 300),
        verified: bool,
        verifier: (optional principal),
        verified-at: (optional uint),
        reward-amount: uint,
        claimed: bool
    }
)

;; Volunteer balances
(define-map volunteer-balances
    principal
    {
        total-earned: uint,
        total-withdrawn: uint,
        available-balance: uint,
        total-hours: uint,
        total-contributions: uint,
        reputation-score: uint
    }
)

;; Opportunity verifiers
(define-map opportunity-verifiers
    { opportunity-id: uint, verifier: principal }
    { authorized: bool, authorized-at: uint }
)

;; Volunteer stats
(define-map volunteer-opportunity-count
    principal
    { count: uint }
)

;; Organization funding
(define-map organization-funds
    principal
    { total-deposited: uint, total-spent: uint, available: uint }
)

;; Private Functions

(define-private (is-organization-registered (org principal))
    (is-some (map-get? organizations org))
)

(define-private (is-opportunity-active (opportunity-id uint))
    (match (map-get? opportunities opportunity-id)
        opportunity (get active opportunity)
        false
    )
)

(define-private (get-opportunity-verifier (opportunity-id uint))
    (match (map-get? opportunities opportunity-id)
        opportunity (some (get verifier opportunity))
        none
    )
)

(define-private (increment-volunteer-count (volunteer principal))
    (let
        (
            (current-count (default-to { count: u0 } 
                (map-get? volunteer-opportunity-count volunteer)))
        )
        (map-set volunteer-opportunity-count
            volunteer
            { count: (+ (get count current-count) u1) }
        )
    )
)

(define-private (calculate-reputation (hours uint) (contribution-count uint))
    (+ (* hours u10) (* contribution-count u5))
)

;; Read-Only Functions

(define-read-only (get-volunteer-balance (volunteer principal))
    (ok (default-to 
        { total-earned: u0, total-withdrawn: u0, available-balance: u0, 
          total-hours: u0, total-contributions: u0, reputation-score: u0 }
        (map-get? volunteer-balances volunteer)
    ))
)

(define-read-only (get-organization-info (org principal))
    (ok (map-get? organizations org))
)

(define-read-only (get-opportunity-details (opportunity-id uint))
    (ok (map-get? opportunities opportunity-id))
)

(define-read-only (get-contribution-status (contribution-id uint))
    (ok (map-get? contributions contribution-id))
)

(define-read-only (get-volunteer-stats (volunteer principal))
    (let
        (
            (balance-data (default-to 
                { total-earned: u0, total-withdrawn: u0, available-balance: u0,
                  total-hours: u0, total-contributions: u0, reputation-score: u0 }
                (map-get? volunteer-balances volunteer)))
            (opp-count (default-to { count: u0 } 
                (map-get? volunteer-opportunity-count volunteer)))
        )
        (ok {
            total-earned: (get total-earned balance-data),
            total-hours: (get total-hours balance-data),
            total-contributions: (get total-contributions balance-data),
            opportunities-joined: (get count opp-count),
            reputation-score: (get reputation-score balance-data),
            available-balance: (get available-balance balance-data)
        })
    )
)

(define-read-only (get-volunteer-opportunity-status (volunteer principal) (opportunity-id uint))
    (ok (map-get? volunteer-opportunities { volunteer: volunteer, opportunity-id: opportunity-id }))
)

(define-read-only (get-organization-funds (org principal))
    (ok (default-to { total-deposited: u0, total-spent: u0, available: u0 }
        (map-get? organization-funds org)))
)

(define-read-only (get-contract-stats)
    (ok {
        total-rewards-distributed: (var-get total-rewards-distributed),
        total-volunteer-hours: (var-get total-volunteer-hours),
        next-opportunity-id: (var-get next-opportunity-id),
        next-contribution-id: (var-get next-contribution-id)
    })
)

;; Public Functions

;; Register an organization
(define-public (register-organization (name (string-ascii 100)))
    (let
        (
            (org tx-sender)
        )
        (asserts! (not (is-organization-registered org)) err-already-exists)
        (asserts! (> (len name) u0) err-invalid-params)
        
        (map-set organizations
            org
            {
                name: name,
                registered-at: stacks-block-height,
                active: true,
                total-opportunities: u0,
                total-funded: u0
            }
        )
        
        (map-set organization-funds
            org
            { total-deposited: u0, total-spent: u0, available: u0 }
        )
        
        (ok true)
    )
)

;; Create a volunteer opportunity
(define-public (create-opportunity 
    (title (string-ascii 200))
    (description (string-ascii 500))
    (reward-per-hour uint)
    (total-hours uint)
    (max-volunteers uint)
    (duration-blocks uint)
    (verifier principal)
    (funding-amount uint))
    (let
        (
            (org tx-sender)
            (opportunity-id (var-get next-opportunity-id))
            (org-funds (default-to { total-deposited: u0, total-spent: u0, available: u0 }
                (map-get? organization-funds org)))
        )
        (asserts! (is-organization-registered org) err-unauthorized)
        (asserts! (> (len title) u0) err-invalid-params)
        (asserts! (> reward-per-hour u0) err-invalid-amount)
        (asserts! (> total-hours u0) err-invalid-amount)
        (asserts! (> max-volunteers u0) err-invalid-params)
        (asserts! (>= funding-amount (* reward-per-hour total-hours)) err-insufficient-funds)
        
        (map-set opportunities
            opportunity-id
            {
                organization: org,
                title: title,
                description: description,
                reward-per-hour: reward-per-hour,
                total-hours-available: total-hours,
                hours-claimed: u0,
                max-volunteers: max-volunteers,
                current-volunteers: u0,
                start-block: stacks-block-height,
                end-block: (+ stacks-block-height duration-blocks),
                active: true,
                verifier: verifier,
                total-funded: funding-amount
            }
        )
        
        (map-set opportunity-verifiers
            { opportunity-id: opportunity-id, verifier: verifier }
            { authorized: true, authorized-at: stacks-block-height }
        )
        
        (map-set organization-funds
            org
            {
                total-deposited: (+ (get total-deposited org-funds) funding-amount),
                total-spent: (get total-spent org-funds),
                available: (+ (get available org-funds) funding-amount)
            }
        )
        
        (let
            (
                (org-data (unwrap! (map-get? organizations org) err-not-found))
            )
            (map-set organizations
                org
                (merge org-data {
                    total-opportunities: (+ (get total-opportunities org-data) u1),
                    total-funded: (+ (get total-funded org-data) funding-amount)
                })
            )
        )
        
        (var-set next-opportunity-id (+ opportunity-id u1))
        (ok opportunity-id)
    )
)

;; Join a volunteer opportunity
(define-public (join-opportunity (opportunity-id uint))
    (let
        (
            (volunteer tx-sender)
            (opportunity (unwrap! (map-get? opportunities opportunity-id) err-not-found))
        )
        (asserts! (get active opportunity) err-opportunity-inactive)
        (asserts! (< stacks-block-height (get end-block opportunity)) err-opportunity-inactive)
        (asserts! (< (get current-volunteers opportunity) (get max-volunteers opportunity))
            err-opportunity-full)
        (asserts! (is-none (map-get? volunteer-opportunities 
            { volunteer: volunteer, opportunity-id: opportunity-id })) err-already-joined)
        
        (map-set volunteer-opportunities
            { volunteer: volunteer, opportunity-id: opportunity-id }
            {
                joined-at: stacks-block-height,
                hours-contributed: u0,
                hours-verified: u0,
                total-earned: u0,
                active: true
            }
        )
        
        (map-set opportunities
            opportunity-id
            (merge opportunity {
                current-volunteers: (+ (get current-volunteers opportunity) u1)
            })
        )
        
        (increment-volunteer-count volunteer)
        (ok true)
    )
)

;; Log a contribution
(define-public (log-contribution 
    (opportunity-id uint)
    (hours uint)
    (description (string-ascii 300)))
    (let
        (
            (volunteer tx-sender)
            (contribution-id (var-get next-contribution-id))
            (opportunity (unwrap! (map-get? opportunities opportunity-id) err-not-found))
            (participation (unwrap! (map-get? volunteer-opportunities
                { volunteer: volunteer, opportunity-id: opportunity-id }) err-not-joined))
            (reward-amount (* hours (get reward-per-hour opportunity)))
        )
        (asserts! (get active opportunity) err-opportunity-inactive)
        (asserts! (get active participation) err-invalid-status)
        (asserts! (> hours u0) err-invalid-amount)
        (asserts! (<= (+ (get hours-claimed opportunity) hours) 
            (get total-hours-available opportunity)) err-invalid-amount)
        
        (map-set contributions
            contribution-id
            {
                contribution-id: contribution-id,
                volunteer: volunteer,
                opportunity-id: opportunity-id,
                hours: hours,
                timestamp: stacks-block-height,
                description: description,
                verified: false,
                verifier: none,
                verified-at: none,
                reward-amount: reward-amount,
                claimed: false
            }
        )
        
        (map-set opportunities
            opportunity-id
            (merge opportunity {
                hours-claimed: (+ (get hours-claimed opportunity) hours)
            })
        )
        
        (var-set next-contribution-id (+ contribution-id u1))
        (ok contribution-id)
    )
)

;; Verify a contribution
(define-public (verify-contribution (contribution-id uint) (approved bool))
    (let
        (
            (verifier tx-sender)
            (contribution (unwrap! (map-get? contributions contribution-id) err-not-found))
            (opportunity-id (get opportunity-id contribution))
            (opportunity (unwrap! (map-get? opportunities opportunity-id) err-not-found))
            (volunteer (get volunteer contribution))
            (participation (unwrap! (map-get? volunteer-opportunities
                { volunteer: volunteer, opportunity-id: opportunity-id }) err-not-found))
        )
        (asserts! (is-eq verifier (get verifier opportunity)) err-unauthorized)
        (asserts! (not (get verified contribution)) err-already-verified)
        
        (if approved
            (begin
                (map-set contributions
                    contribution-id
                    (merge contribution {
                        verified: true,
                        verifier: (some verifier),
                        verified-at: (some stacks-block-height)
                    })
                )
                
                (let
                    (
                        (volunteer-balance (default-to 
                            { total-earned: u0, total-withdrawn: u0, available-balance: u0,
                              total-hours: u0, total-contributions: u0, reputation-score: u0 }
                            (map-get? volunteer-balances volunteer)))
                        (new-total-earned (+ (get total-earned volunteer-balance) 
                            (get reward-amount contribution)))
                        (new-available (+ (get available-balance volunteer-balance) 
                            (get reward-amount contribution)))
                        (new-total-hours (+ (get total-hours volunteer-balance) (get hours contribution)))
                        (new-total-contributions (+ (get total-contributions volunteer-balance) u1))
                    )
                    (map-set volunteer-balances
                        volunteer
                        {
                            total-earned: new-total-earned,
                            total-withdrawn: (get total-withdrawn volunteer-balance),
                            available-balance: new-available,
                            total-hours: new-total-hours,
                            total-contributions: new-total-contributions,
                            reputation-score: (calculate-reputation new-total-hours new-total-contributions)
                        }
                    )
                    
                    (map-set volunteer-opportunities
                        { volunteer: volunteer, opportunity-id: opportunity-id }
                        (merge participation {
                            hours-verified: (+ (get hours-verified participation) (get hours contribution)),
                            total-earned: (+ (get total-earned participation) (get reward-amount contribution))
                        })
                    )
                    
                    (var-set total-rewards-distributed 
                        (+ (var-get total-rewards-distributed) (get reward-amount contribution)))
                    (var-set total-volunteer-hours 
                        (+ (var-get total-volunteer-hours) (get hours contribution)))
                    
                    (ok true)
                )
            )
            (begin
                (map-set contributions
                    contribution-id
                    (merge contribution {
                        verified: true,
                        verifier: (some verifier),
                        verified-at: (some stacks-block-height)
                    })
                )
                (ok false)
            )
        )
    )
)

;; Withdraw rewards
(define-public (withdraw-rewards (amount uint))
    (let
        (
            (volunteer tx-sender)
            (balance-data (unwrap! (map-get? volunteer-balances volunteer) err-not-found))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount (get available-balance balance-data)) err-insufficient-funds)
        
        (map-set volunteer-balances
            volunteer
            (merge balance-data {
                total-withdrawn: (+ (get total-withdrawn balance-data) amount),
                available-balance: (- (get available-balance balance-data) amount)
            })
        )
        
        (ok amount)
    )
)

;; Deactivate opportunity
(define-public (deactivate-opportunity (opportunity-id uint))
    (let
        (
            (org tx-sender)
            (opportunity (unwrap! (map-get? opportunities opportunity-id) err-not-found))
        )
        (asserts! (is-eq org (get organization opportunity)) err-unauthorized)
        (asserts! (get active opportunity) err-invalid-status)
        
        (map-set opportunities
            opportunity-id
            (merge opportunity { active: false })
        )
        
        (ok true)
    )
)

