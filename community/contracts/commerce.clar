;; Community Commerce - Local Business Support Contract
;; Loyalty rewards and community funding for local businesses

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-business-inactive (err u104))
(define-constant err-insufficient-points (err u105))
(define-constant err-campaign-ended (err u106))

;; Data Variables
(define-data-var business-counter uint u0)
(define-data-var purchase-counter uint u0)
(define-data-var campaign-counter uint u0)
(define-data-var reward-multiplier uint u10) ;; 1 STX = 10 points

;; Data Maps
(define-map businesses
    uint
    {
        owner: principal,
        name: (string-ascii 128),
        category: (string-ascii 64),
        location: (string-ascii 128),
        registered-at: uint,
        is-active: bool,
        is-verified: bool,
        total-sales: uint,
        total-customers: uint
    }
)

(define-map business-details
    uint
    {
        description: (string-utf8 512),
        logo-uri: (optional (string-ascii 256)),
        website: (optional (string-ascii 256)),
        rewards-enabled: bool
    }
)

(define-map customer-points
    {business-id: uint, customer: principal}
    {
        points: uint,
        total-spent: uint,
        visit-count: uint,
        last-visit: uint
    }
)

(define-map purchases
    uint
    {
        business-id: uint,
        customer: principal,
        amount: uint,
        points-earned: uint,
        purchased-at: uint
    }
)

(define-map funding-campaigns
    uint
    {
        business-id: uint,
        goal-amount: uint,
        raised-amount: uint,
        deadline: uint,
        created-at: uint,
        is-active: bool,
        is-successful: bool
    }
)

(define-map campaign-contributions
    {campaign-id: uint, contributor: principal}
    uint
)

(define-map business-customers
    uint
    (list 500 principal)
)

(define-map customer-businesses
    principal
    (list 50 uint)
)

;; Read-Only Functions
(define-read-only (get-business (business-id uint))
    (map-get? businesses business-id)
)

(define-read-only (get-business-details (business-id uint))
    (map-get? business-details business-id)
)

(define-read-only (get-customer-points (business-id uint) (customer principal))
    (map-get? customer-points {business-id: business-id, customer: customer})
)

(define-read-only (get-purchase (purchase-id uint))
    (map-get? purchases purchase-id)
)

(define-read-only (get-campaign (campaign-id uint))
    (map-get? funding-campaigns campaign-id)
)

(define-read-only (get-contribution (campaign-id uint) (contributor principal))
    (default-to u0 (map-get? campaign-contributions {campaign-id: campaign-id, contributor: contributor}))
)

(define-read-only (get-business-customers (business-id uint))
    (default-to (list) (map-get? business-customers business-id))
)

(define-read-only (get-customer-businesses (customer principal))
    (default-to (list) (map-get? customer-businesses customer))
)

(define-read-only (calculate-points (amount uint))
    (ok (* amount (var-get reward-multiplier)))
)

;; Private Functions
(define-private (add-customer-to-business (business-id uint) (customer principal))
    (let ((current-list (default-to (list) (map-get? business-customers business-id))))
        (if (is-none (index-of current-list customer))
            (map-set business-customers business-id 
                (unwrap-panic (as-max-len? (append current-list customer) u500))
            )
            true
        )
    )
)

(define-private (add-business-to-customer (customer principal) (business-id uint))
    (let ((current-list (default-to (list) (map-get? customer-businesses customer))))
        (if (is-none (index-of current-list business-id))
            (map-set customer-businesses customer 
                (unwrap-panic (as-max-len? (append current-list business-id) u50))
            )
            true
        )
    )
)

;; Public Functions
(define-public (register-business
    (name (string-ascii 128))
    (category (string-ascii 64))
    (location (string-ascii 128))
    (description (string-utf8 512))
    (logo-uri (optional (string-ascii 256)))
    (website (optional (string-ascii 256)))
)
    (let ((business-id (+ (var-get business-counter) u1)))
        (asserts! (> (len name) u0) err-invalid-amount)
        
        (map-set businesses business-id {
            owner: tx-sender,
            name: name,
            category: category,
            location: location,
            registered-at: stacks-block-height,
            is-active: true,
            is-verified: false,
            total-sales: u0,
            total-customers: u0
        })
        
        (map-set business-details business-id {
            description: description,
            logo-uri: logo-uri,
            website: website,
            rewards-enabled: true
        })
        
        (var-set business-counter business-id)
        
        (ok business-id)
    )
)

(define-public (record-purchase (business-id uint) (amount uint))
    (let (
        (business (unwrap! (get-business business-id) err-not-found))
        (details (unwrap! (get-business-details business-id) err-not-found))
        (purchase-id (+ (var-get purchase-counter) u1))
        (points (unwrap! (calculate-points amount) err-invalid-amount))
        (customer-data (default-to 
            {points: u0, total-spent: u0, visit-count: u0, last-visit: u0}
            (get-customer-points business-id tx-sender)
        ))
    )
        (asserts! (get is-active business) err-business-inactive)
        (asserts! (> amount u0) err-invalid-amount)
        
        (map-set purchases purchase-id {
            business-id: business-id,
            customer: tx-sender,
            amount: amount,
            points-earned: (if (get rewards-enabled details) points u0),
            purchased-at: stacks-block-height
        })
        
        (if (get rewards-enabled details)
            (map-set customer-points {business-id: business-id, customer: tx-sender}
                (merge customer-data {
                    points: (+ (get points customer-data) points),
                    total-spent: (+ (get total-spent customer-data) amount),
                    visit-count: (+ (get visit-count customer-data) u1),
                    last-visit: stacks-block-height
                })
            )
            true
        )
        
        (map-set businesses business-id
            (merge business {
                total-sales: (+ (get total-sales business) amount)
            })
        )
        
        (add-customer-to-business business-id tx-sender)
        (add-business-to-customer tx-sender business-id)
        (var-set purchase-counter purchase-id)
        
        (ok {
            purchase-id: purchase-id,
            points-earned: (if (get rewards-enabled details) points u0)
        })
    )
)

(define-public (redeem-points (business-id uint) (points-to-redeem uint))
    (let (
        (business (unwrap! (get-business business-id) err-not-found))
        (customer-data (unwrap! (get-customer-points business-id tx-sender) err-not-found))
    )
        (asserts! (get is-active business) err-business-inactive)
        (asserts! (>= (get points customer-data) points-to-redeem) err-insufficient-points)
        
        (map-set customer-points {business-id: business-id, customer: tx-sender}
            (merge customer-data {
                points: (- (get points customer-data) points-to-redeem)
            })
        )
        
        (ok true)
    )
)

(define-public (create-funding-campaign 
    (business-id uint) 
    (goal-amount uint) 
    (duration uint)
)
    (let (
        (business (unwrap! (get-business business-id) err-not-found))
        (campaign-id (+ (var-get campaign-counter) u1))
    )
        (asserts! (is-eq tx-sender (get owner business)) err-unauthorized)
        (asserts! (> goal-amount u0) err-invalid-amount)
        (asserts! (> duration u0) err-invalid-amount)
        
        (map-set funding-campaigns campaign-id {
            business-id: business-id,
            goal-amount: goal-amount,
            raised-amount: u0,
            deadline: (+ stacks-block-height duration),
            created-at: stacks-block-height,
            is-active: true,
            is-successful: false
        })
        
        (var-set campaign-counter campaign-id)
        
        (ok campaign-id)
    )
)

(define-public (contribute-to-campaign (campaign-id uint) (amount uint))
    (let (
        (campaign (unwrap! (get-campaign campaign-id) err-not-found))
        (current-contribution (get-contribution campaign-id tx-sender))
    )
        (asserts! (get is-active campaign) err-campaign-ended)
        (asserts! (<= stacks-block-height (get deadline campaign)) err-campaign-ended)
        (asserts! (> amount u0) err-invalid-amount)
        
        (map-set campaign-contributions 
            {campaign-id: campaign-id, contributor: tx-sender}
            (+ current-contribution amount)
        )
        
        (let ((new-raised (+ (get raised-amount campaign) amount)))
            (map-set funding-campaigns campaign-id
                (merge campaign {
                    raised-amount: new-raised,
                    is-successful: (>= new-raised (get goal-amount campaign))
                })
            )
        )
        
        (ok true)
    )
)

(define-public (verify-business (business-id uint))
    (let ((business (unwrap! (get-business business-id) err-not-found)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set businesses business-id
            (merge business {is-verified: true})
        )
        
        (ok true)
    )
)

(define-public (toggle-business-status (business-id uint))
    (let ((business (unwrap! (get-business business-id) err-not-found)))
        (asserts! (is-eq tx-sender (get owner business)) err-unauthorized)
        
        (map-set businesses business-id
            (merge business {is-active: (not (get is-active business))})
        )
        
        (ok true)
    )
)

(define-public (toggle-rewards (business-id uint))
    (let (
        (business (unwrap! (get-business business-id) err-not-found))
        (details (unwrap! (get-business-details business-id) err-not-found))
    )
        (asserts! (is-eq tx-sender (get owner business)) err-unauthorized)
        
        (map-set business-details business-id
            (merge details {rewards-enabled: (not (get rewards-enabled details))})
        )
        
        (ok true)
    )
)

(define-public (update-reward-multiplier (new-multiplier uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-multiplier u0) err-invalid-amount)
        (var-set reward-multiplier new-multiplier)
        (ok true)
    )
)