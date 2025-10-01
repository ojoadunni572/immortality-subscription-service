;; Immortality Subscription Service - Life Extender Smart Contract
;; Manage personalized longevity treatment protocols
;; Coordinate biological age monitoring and cryonic preservation services
;; Handle multi-century payment plans and life extension research outcomes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-payment (err u103))
(define-constant err-invalid-subscription (err u104))
(define-constant err-service-expired (err u105))
(define-constant err-invalid-data (err u106))
(define-constant err-treatment-locked (err u107))

;; Data Variables
(define-data-var next-subscription-id uint u1)
(define-data-var next-treatment-id uint u1)
(define-data-var service-fee-rate uint u1000000) ;; 1 STX per service unit
(define-data-var cryonic-base-cost uint u100000000) ;; 100 STX base cost
(define-data-var biological-age-tracking-enabled bool true)
(define-data-var research-program-active bool true)

;; Subscription Tiers
(define-constant tier-basic u1)
(define-constant tier-premium u2)
(define-constant tier-ultimate u3)

;; Data Maps
(define-map subscriptions
    { subscription-id: uint }
    {
        subscriber: principal,
        tier: uint,
        start-height: uint,
        end-height: uint,
        payment-amount: uint,
        payments-made: uint,
        total-payments-required: uint,
        biological-age-start: uint,
        current-biological-age: uint,
        treatment-progress: uint,
        cryonic-services-included: bool,
        active: bool,
        last-payment-height: uint
    }
)

(define-map treatment-protocols
    { treatment-id: uint }
    {
        subscriber: principal,
        subscription-id: uint,
        protocol-type: (string-ascii 64),
        start-height: uint,
        duration-blocks: uint,
        effectiveness-score: uint,
        side-effects-reported: bool,
        treatment-data-hash: (buff 32),
        completed: bool,
        results-verified: bool
    }
)

(define-map biological-age-records
    { subscriber: principal, record-height: uint }
    {
        biological-age: uint,
        measurement-method: (string-ascii 32),
        improvement-delta: int,
        verification-hash: (buff 32),
        researcher-verified: bool
    }
)

(define-map cryonic-contracts
    { subscriber: principal }
    {
        preservation-type: (string-ascii 32),
        activation-conditions: (string-ascii 256),
        storage-duration-years: uint,
        revival-fund-amount: uint,
        preservation-facility: (string-ascii 128),
        activated: bool,
        preservation-height: (optional uint)
    }
)

(define-map research-participants
    { participant: principal }
    {
        research-programs: (list 5 (string-ascii 64)),
        data-sharing-consent: bool,
        compensation-earned: uint,
        participation-start-height: uint,
        anonymization-level: uint
    }
)

(define-map payment-schedules
    { subscription-id: uint, payment-number: uint }
    {
        due-height: uint,
        amount: uint,
        paid: bool,
        payment-height: (optional uint),
        late-fee: uint
    }
)

(define-map longevity-research-outcomes
    { research-id: (string-ascii 32) }
    {
        title: (string-ascii 128),
        effectiveness-rating: uint,
        participants-count: uint,
        publication-hash: (buff 32),
        implementation-ready: bool,
        cost-per-treatment: uint
    }
)

;; Public Functions

;; Subscribe to longevity services
(define-public (subscribe-to-longevity-service (tier uint) (duration-years uint) (biological-age-start uint))
    (let (
        (subscription-id (var-get next-subscription-id))
        (caller tx-sender)
        (duration-blocks (* duration-years u52560)) ;; Approximate blocks per year
        (payment-per-year (calculate-annual-payment tier))
        (payments-required (if (> duration-years u10) duration-years u1))
    )
        ;; Validate subscription tier and parameters
        (asserts! (and (>= tier tier-basic) (<= tier tier-ultimate)) err-invalid-subscription)
        (asserts! (> duration-years u0) err-invalid-subscription)
        (asserts! (> biological-age-start u0) err-invalid-data)
        (asserts! (>= (stx-get-balance caller) payment-per-year) err-insufficient-payment)
        
        ;; Process initial payment
        (try! (stx-transfer? payment-per-year caller contract-owner))
        
        ;; Create subscription record
        (map-set subscriptions
            { subscription-id: subscription-id }
            {
                subscriber: caller,
                tier: tier,
                start-height: block-height,
                end-height: (+ block-height duration-blocks),
                payment-amount: payment-per-year,
                payments-made: u1,
                total-payments-required: payments-required,
                biological-age-start: biological-age-start,
                current-biological-age: biological-age-start,
                treatment-progress: u0,
                cryonic-services-included: (>= tier tier-premium),
                active: true,
                last-payment-height: block-height
            }
        )
        
        ;; Setup cryonic services for premium and ultimate tiers
        (if (>= tier tier-premium)
            (begin
                (map-set cryonic-contracts
                    { subscriber: caller }
                    {
                        preservation-type: (if (is-eq tier tier-ultimate) "Full-Body" "Neuro"),
                        activation-conditions: "Medical death or terminal diagnosis",
                        storage-duration-years: (if (is-eq tier tier-ultimate) u500 u200),
                        revival-fund-amount: u0,
                        preservation-facility: "Primary Cryonic Center",
                        activated: false,
                        preservation-height: none
                    }
                )
                true
            )
            true
        )
        
        (var-set next-subscription-id (+ subscription-id u1))
        (ok subscription-id)
    )
)

;; Create personalized treatment protocol
(define-public (create-treatment-protocol (subscription-id uint) (protocol-type (string-ascii 64)) (duration-blocks uint) (treatment-data-hash (buff 32)))
    (let (
        (treatment-id (var-get next-treatment-id))
        (caller tx-sender)
        (subscription-data (unwrap! (map-get? subscriptions { subscription-id: subscription-id }) err-not-found))
    )
        ;; Validate subscription and authorization
        (asserts! (is-eq caller (get subscriber subscription-data)) err-unauthorized)
        (asserts! (get active subscription-data) err-service-expired)
        (asserts! (> duration-blocks u0) err-invalid-data)
        
        ;; Create treatment protocol record
        (map-set treatment-protocols
            { treatment-id: treatment-id }
            {
                subscriber: caller,
                subscription-id: subscription-id,
                protocol-type: protocol-type,
                start-height: block-height,
                duration-blocks: duration-blocks,
                effectiveness-score: u0,
                side-effects-reported: false,
                treatment-data-hash: treatment-data-hash,
                completed: false,
                results-verified: false
            }
        )
        
        (var-set next-treatment-id (+ treatment-id u1))
        (ok treatment-id)
    )
)

;; Record biological age measurement
(define-public (record-biological-age (biological-age uint) (measurement-method (string-ascii 32)) (verification-hash (buff 32)))
    (let (
        (caller tx-sender)
    )
        ;; Validate measurement data
        (asserts! (> biological-age u0) err-invalid-data)
        (asserts! (var-get biological-age-tracking-enabled) err-service-expired)
        
        ;; Record biological age measurement
        (map-set biological-age-records
            { subscriber: caller, record-height: block-height }
            {
                biological-age: biological-age,
                measurement-method: measurement-method,
                improvement-delta: 0, ;; Simplified for this implementation
                verification-hash: verification-hash,
                researcher-verified: false
            }
        )
        
        (ok true)
    )
)

;; Process subscription payment
(define-public (make-subscription-payment (subscription-id uint))
    (let (
        (caller tx-sender)
        (subscription-data (unwrap! (map-get? subscriptions { subscription-id: subscription-id }) err-not-found))
        (payment-amount (get payment-amount subscription-data))
    )
        ;; Validate subscription and payment
        (asserts! (is-eq caller (get subscriber subscription-data)) err-unauthorized)
        (asserts! (get active subscription-data) err-service-expired)
        (asserts! (>= (stx-get-balance caller) payment-amount) err-insufficient-payment)
        
        ;; Process payment
        (try! (stx-transfer? payment-amount caller contract-owner))
        
        ;; Update subscription payment tracking
        (map-set subscriptions
            { subscription-id: subscription-id }
            (merge subscription-data {
                payments-made: (+ (get payments-made subscription-data) u1),
                last-payment-height: block-height
            })
        )
        
        (ok true)
    )
)

;; Activate cryonic preservation services
(define-public (activate-cryonic-preservation (preservation-type (string-ascii 32)) (activation-conditions (string-ascii 256)) (storage-duration-years uint))
    (let (
        (caller tx-sender)
        (activation-cost (calculate-cryonic-cost preservation-type storage-duration-years))
        (existing-contract (map-get? cryonic-contracts { subscriber: caller }))
    )
        ;; Validate cryonic service request
        (asserts! (is-some existing-contract) err-unauthorized)
        (asserts! (> storage-duration-years u0) err-invalid-data)
        (asserts! (>= (stx-get-balance caller) activation-cost) err-insufficient-payment)
        
        ;; Process cryonic service payment
        (try! (stx-transfer? activation-cost caller contract-owner))
        
        ;; Update cryonic contract
        (map-set cryonic-contracts
            { subscriber: caller }
            (merge (unwrap-panic existing-contract) {
                preservation-type: preservation-type,
                activation-conditions: activation-conditions,
                storage-duration-years: storage-duration-years,
                activated: true,
                preservation-height: (some block-height)
            })
        )
        
        (ok true)
    )
)

;; Complete treatment protocol
(define-public (complete-treatment (treatment-id uint) (effectiveness-score uint) (side-effects bool))
    (let (
        (caller tx-sender)
        (treatment-data (unwrap! (map-get? treatment-protocols { treatment-id: treatment-id }) err-not-found))
    )
        ;; Validate treatment completion
        (asserts! (is-eq caller (get subscriber treatment-data)) err-unauthorized)
        (asserts! (not (get completed treatment-data)) err-treatment-locked)
        (asserts! (<= effectiveness-score u100) err-invalid-data)
        
        ;; Update treatment protocol with results
        (map-set treatment-protocols
            { treatment-id: treatment-id }
            (merge treatment-data {
                effectiveness-score: effectiveness-score,
                side-effects-reported: side-effects,
                completed: true
            })
        )
        
        (ok true)
    )
)

;; Join research program
(define-public (join-research-program (program-name (string-ascii 64)) (data-sharing-consent bool))
    (let (
        (caller tx-sender)
        (existing-participation (map-get? research-participants { participant: caller }))
    )
        ;; Validate research program participation
        (asserts! (var-get research-program-active) err-service-expired)
        
        ;; Create or update research participation record
        (map-set research-participants
            { participant: caller }
            {
                research-programs: (if (is-some existing-participation)
                                      (unwrap-panic (as-max-len? (append (get research-programs (unwrap-panic existing-participation)) program-name) u5))
                                      (list program-name)),
                data-sharing-consent: data-sharing-consent,
                compensation-earned: (if (is-some existing-participation)
                                        (get compensation-earned (unwrap-panic existing-participation))
                                        u0),
                participation-start-height: (if (is-some existing-participation)
                                               (get participation-start-height (unwrap-panic existing-participation))
                                               block-height),
                anonymization-level: u3
            }
        )
        
        (ok true)
    )
)

;; Update longevity research outcome (admin only)
(define-public (update-research-outcome (research-id (string-ascii 32)) (title (string-ascii 128)) (effectiveness-rating uint) (participants-count uint) (publication-hash (buff 32)) (implementation-ready bool) (cost-per-treatment uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= effectiveness-rating u100) err-invalid-data)
        
        (map-set longevity-research-outcomes
            { research-id: research-id }
            {
                title: title,
                effectiveness-rating: effectiveness-rating,
                participants-count: participants-count,
                publication-hash: publication-hash,
                implementation-ready: implementation-ready,
                cost-per-treatment: cost-per-treatment
            }
        )
        
        (ok true)
    )
)

;; Private Functions

;; Calculate annual payment based on subscription tier
(define-private (calculate-annual-payment (tier uint))
    (if (is-eq tier tier-basic)
        u50000000  ;; 50 STX for basic tier
        (if (is-eq tier tier-premium)
            u150000000  ;; 150 STX for premium tier
            u500000000  ;; 500 STX for ultimate tier
        )
    )
)

;; Calculate cryonic preservation cost
(define-private (calculate-cryonic-cost (preservation-type (string-ascii 32)) (duration-years uint))
    (let (
        (base-cost (var-get cryonic-base-cost))
        (type-multiplier (if (is-eq preservation-type "Full-Body") u3 u1))
        (duration-multiplier (if (> duration-years u100) u2 u1))
    )
        (* base-cost (* type-multiplier duration-multiplier))
    )
)

;; Admin Functions

;; Update service fees (admin only)
(define-public (update-service-fees (new-fee-rate uint) (new-cryonic-cost uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set service-fee-rate new-fee-rate)
        (var-set cryonic-base-cost new-cryonic-cost)
        (ok true)
    )
)

;; Toggle biological age tracking (admin only)
(define-public (toggle-biological-tracking (enabled bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set biological-age-tracking-enabled enabled)
        (ok true)
    )
)

;; Toggle research program status (admin only)
(define-public (toggle-research-program (active bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set research-program-active active)
        (ok true)
    )
)

;; Read-only Functions

;; Get subscription details
(define-read-only (get-subscription (subscription-id uint))
    (map-get? subscriptions { subscription-id: subscription-id })
)

;; Get treatment protocol details
(define-read-only (get-treatment-protocol (treatment-id uint))
    (map-get? treatment-protocols { treatment-id: treatment-id })
)

;; Get biological age record
(define-read-only (get-biological-age-record (subscriber principal) (record-height uint))
    (map-get? biological-age-records { subscriber: subscriber, record-height: record-height })
)

;; Get cryonic contract details
(define-read-only (get-cryonic-contract (subscriber principal))
    (map-get? cryonic-contracts { subscriber: subscriber })
)

;; Get research participation details
(define-read-only (get-research-participation (participant principal))
    (map-get? research-participants { participant: participant })
)

;; Get research outcome details
(define-read-only (get-research-outcome (research-id (string-ascii 32)))
    (map-get? longevity-research-outcomes { research-id: research-id })
)

;; Get next subscription ID
(define-read-only (get-next-subscription-id))
    (var-get next-subscription-id)
)

;; Get service fee rates
(define-read-only (get-service-rates))
    {
        service-fee-rate: (var-get service-fee-rate),
        cryonic-base-cost: (var-get cryonic-base-cost),
        basic-annual-cost: (calculate-annual-payment tier-basic),
        premium-annual-cost: (calculate-annual-payment tier-premium),
        ultimate-annual-cost: (calculate-annual-payment tier-ultimate)
    }
)

;; Calculate total longevity investment for a subscription plan
(define-read-only (calculate-longevity-investment (tier uint) (duration-years uint))
    (let (
        (annual-payment (calculate-annual-payment tier))
        (cryonic-cost (if (>= tier tier-premium) 
                         (calculate-cryonic-cost "Neuro" duration-years) 
                         u0))
    )
        {
            annual-payment: annual-payment,
            total-payment: (* annual-payment duration-years),
            cryonic-cost: cryonic-cost,
            total-investment: (+ (* annual-payment duration-years) cryonic-cost)
        }
    )
)

;; Get subscription analytics for subscriber
(define-read-only (get-subscriber-analytics (subscriber principal))
    (let (
        (research-participation (map-get? research-participants { participant: subscriber }))
        (cryonic-contract (map-get? cryonic-contracts { subscriber: subscriber }))
    )
        {
            has-research-participation: (is-some research-participation),
            has-cryonic-services: (is-some cryonic-contract),
            cryonic-activated: (if (is-some cryonic-contract) 
                                  (get activated (unwrap-panic cryonic-contract)) 
                                  false),
            research-compensation: (if (is-some research-participation) 
                                     (get compensation-earned (unwrap-panic research-participation)) 
                                     u0)
        }
    )
)