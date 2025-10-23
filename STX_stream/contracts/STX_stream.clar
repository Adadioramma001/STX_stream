;; StackStream Decentralized Subscription Management Contract

(define-constant contract-creator tx-sender)
(define-constant err-unauthorized (err u1))
(define-constant err-insufficient-funds (err u2))
(define-constant err-stream-not-found (err u3))
(define-constant err-already-active (err u4))
(define-constant err-stream-expired (err u5))
(define-constant err-invalid-input (err u6))
(define-constant err-invalid-tier (err u7))
(define-constant err-payment-failed (err u8))
(define-constant err-cannot-cancel (err u9))

;; Stream Plans (Subscriptions)
(define-map stream-plans 
  { 
    subscriber: principal,
    provider-id: uint 
  }
  {
    activation-block: uint,
    expiration-block: uint,
    plan-tier: (string-ascii 20),
    auto-renew-enabled: bool,
    payment-count: uint,
    is-active: bool
  }
)

;; Service Provider Catalog
(define-map service-providers
  { provider-id: uint }
  {
    provider-name: (string-ascii 50),
    provider-description: (string-ascii 200),
    monthly-rate: uint,
    annual-rate: uint,
    total-subscribers: uint,
    is-active: bool
  }
)

;; Revenue tracking per provider
(define-map provider-revenue
  { provider-id: uint }
  { total-earned: uint }
)

;; User subscription history
(define-map subscriber-stats
  { subscriber: principal }
  {
    total-streams: uint,
    total-spent: uint
  }
)

;; Create a new service provider
(define-public (register-provider 
  (provider-id uint)
  (provider-name (string-ascii 50))
  (provider-description (string-ascii 200))
  (monthly-rate uint)
  (annual-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-creator) err-unauthorized)
    (asserts! (< provider-id u1000) err-invalid-input)
    (asserts! (and (> (len provider-name) u0) (<= (len provider-name) u50)) err-invalid-input)
    (asserts! (and (> (len provider-description) u0) (<= (len provider-description) u200)) err-invalid-input)
    (asserts! (and (> monthly-rate u0) (<= monthly-rate u1000000)) err-invalid-input)
    (asserts! (and (> annual-rate u0) (<= annual-rate u1000000)) err-invalid-input)
    
    (map-set service-providers 
      { provider-id: provider-id }
      {
        provider-name: provider-name,
        provider-description: provider-description,
        monthly-rate: monthly-rate,
        annual-rate: annual-rate,
        total-subscribers: u0,
        is-active: true
      }
    )
    
    (map-set provider-revenue
      { provider-id: provider-id }
      { total-earned: u0 }
    )
    
    (ok true)
  )
)

;; Activate a new stream plan
(define-public (activate-stream 
  (provider-id uint)
  (is-annual-plan bool))
  (let 
    (
      (provider (unwrap! (map-get? service-providers { provider-id: provider-id }) err-stream-not-found))
      (current-block stacks-block-height)
      (duration-blocks (if is-annual-plan 
                           u6570  ;; ~1 year
                           u720)) ;; ~1 month
      (plan-cost (if is-annual-plan 
                     (get annual-rate provider)
                     (get monthly-rate provider)))
    )
    (asserts! (< provider-id u1000) err-invalid-input)
    (asserts! (get is-active provider) err-stream-not-found)
    
    ;; Check if user already has an active stream
    (asserts! 
      (is-none (map-get? stream-plans 
        { 
          subscriber: tx-sender, 
          provider-id: provider-id 
        })) 
      err-already-active)
    
    ;; Record the stream plan
    (map-set stream-plans
      { 
        subscriber: tx-sender, 
        provider-id: provider-id 
      }
      {
        activation-block: current-block,
        expiration-block: (+ current-block duration-blocks),
        plan-tier: (if is-annual-plan "annual" "monthly"),
        auto-renew-enabled: true,
        payment-count: u1,
        is-active: true
      }
    )
    
    ;; Update provider stats
    (map-set service-providers
      { provider-id: provider-id }
      (merge provider { total-subscribers: (+ (get total-subscribers provider) u1) })
    )
    
    ;; Update subscriber stats
    (match (map-get? subscriber-stats { subscriber: tx-sender })
      stats
        (map-set subscriber-stats
          { subscriber: tx-sender }
          {
            total-streams: (+ (get total-streams stats) u1),
            total-spent: (+ (get total-spent stats) plan-cost)
          }
        )
      ;; First subscription for this user
      (map-set subscriber-stats
        { subscriber: tx-sender }
        {
          total-streams: u1,
          total-spent: plan-cost
        }
      )
    )
    
    (ok true)
  )
)

;; Renew stream plan
(define-public (renew-stream 
  (provider-id uint))
  (let 
    (
      (current-block stacks-block-height)
      (stream (unwrap! 
        (map-get? stream-plans 
          { 
            subscriber: tx-sender, 
            provider-id: provider-id 
          }) 
        err-stream-not-found))
      (provider (unwrap! 
        (map-get? service-providers 
          { provider-id: provider-id }) 
        err-stream-not-found))
      (duration-blocks (if (is-eq (get plan-tier stream) "annual")
                           u6570
                           u720))
      (plan-cost (if (is-eq (get plan-tier stream) "annual")
                     (get annual-rate provider)
                     (get monthly-rate provider)))
    )
    (asserts! (< provider-id u1000) err-invalid-input)
    (asserts! (get is-active stream) err-stream-expired)
    (asserts! (>= (get expiration-block stream) current-block) err-stream-expired)
    
    ;; Update stream plan
    (map-set stream-plans
      { 
        subscriber: tx-sender, 
        provider-id: provider-id 
      }
      {
        activation-block: current-block,
        expiration-block: (+ current-block duration-blocks),
        plan-tier: (get plan-tier stream),
        auto-renew-enabled: (get auto-renew-enabled stream),
        payment-count: (+ (get payment-count stream) u1),
        is-active: true
      }
    )
    
    ;; Update subscriber spending
    (match (map-get? subscriber-stats { subscriber: tx-sender })
      stats
        (map-set subscriber-stats
          { subscriber: tx-sender }
          (merge stats { total-spent: (+ (get total-spent stats) plan-cost) })
        )
      false
    )
    
    (ok true)
  )
)

;; Cancel stream plan
(define-public (cancel-stream 
  (provider-id uint))
  (let 
    (
      (stream (unwrap! 
        (map-get? stream-plans 
          { 
            subscriber: tx-sender, 
            provider-id: provider-id 
          }) 
        err-stream-not-found))
    )
    (asserts! (get is-active stream) err-cannot-cancel)
    
    ;; Deactivate stream
    (map-set stream-plans
      { 
        subscriber: tx-sender, 
        provider-id: provider-id 
      }
      (merge stream { 
        auto-renew-enabled: false,
        is-active: false 
      })
    )
    
    (ok true)
  )
)

;; Toggle auto-renewal
(define-public (toggle-auto-renew 
  (provider-id uint))
  (let 
    (
      (stream (unwrap! 
        (map-get? stream-plans 
          { 
            subscriber: tx-sender, 
            provider-id: provider-id 
          }) 
        err-stream-not-found))
    )
    (asserts! (get is-active stream) err-stream-expired)
    
    (map-set stream-plans
      { 
        subscriber: tx-sender, 
        provider-id: provider-id 
      }
      (merge stream { 
        auto-renew-enabled: (not (get auto-renew-enabled stream))
      })
    )
    
    (ok true)
  )
)

;; Check if stream is active
(define-read-only (is-stream-active 
  (subscriber principal)
  (provider-id uint))
  (match (map-get? stream-plans 
          { 
            subscriber: subscriber, 
            provider-id: provider-id 
          })
    stream 
      (and 
        (get is-active stream)
        (>= (get expiration-block stream) stacks-block-height))
    false)
)

;; Get stream plan details
(define-read-only (get-stream-details 
  (subscriber principal)
  (provider-id uint))
  (map-get? stream-plans 
    { 
      subscriber: subscriber, 
      provider-id: provider-id 
    })
)

;; Get provider information
(define-read-only (get-provider-info
  (provider-id uint))
  (map-get? service-providers { provider-id: provider-id })
)

;; Get subscriber statistics
(define-read-only (get-subscriber-stats
  (subscriber principal))
  (map-get? subscriber-stats { subscriber: subscriber })
)

;; Get provider revenue
(define-read-only (get-provider-revenue
  (provider-id uint))
  (map-get? provider-revenue { provider-id: provider-id })
)

;; Check blocks until expiration
(define-read-only (blocks-until-expiration
  (subscriber principal)
  (provider-id uint))
  (match (map-get? stream-plans 
          { 
            subscriber: subscriber, 
            provider-id: provider-id 
          })
    stream
      (if (>= (get expiration-block stream) stacks-block-height)
          (ok (- (get expiration-block stream) stacks-block-height))
          (ok u0))
    err-stream-not-found)
)