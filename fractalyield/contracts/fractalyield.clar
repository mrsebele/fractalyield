;; Fractal Yield - Recursive Yield Farming Protocol
;; Features: Fractal-based APY calculation, auto-compounding vaults,
;; tiered rewards system, and network effect bonuses

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-POOL-EXISTS (err u101))
(define-constant ERR-POOL-NOT-FOUND (err u102))
(define-constant ERR-INSUFFICIENT-BALANCE (err u103))
(define-constant ERR-POSITION-NOT-FOUND (err u104))
(define-constant ERR-INVALID-AMOUNT (err u105))
(define-constant ERR-POOL-INACTIVE (err u106))
(define-constant ERR-LOCK-ACTIVE (err u107))
(define-constant ERR-INVALID-TIER (err u108))
(define-constant ERR-MAX-POSITIONS (err u109))
(define-constant ERR-COOLDOWN-ACTIVE (err u110))
(define-constant ERR-INVALID-DURATION (err u111))

;; Configuration
(define-constant MIN-STAKE u1000000) ;; 1 STX minimum
(define-constant MAX-STAKE u10000000000000) ;; 10M STX maximum
(define-constant BASE-APY u8) ;; 8% base APY
(define-constant FRACTAL-MULTIPLIER u150) ;; 1.5x fractal bonus
(define-constant NETWORK-BONUS u2) ;; 2% per tier
(define-constant MAX-POSITIONS-PER-USER u20)
(define-constant COMPOUND-FREQUENCY u144) ;; ~24 hours in blocks
(define-constant EMERGENCY-WITHDRAWAL-FEE u15) ;; 15% penalty
(define-constant PROTOCOL-FEE u2) ;; 2% protocol fee
(define-constant TIER-THRESHOLD-BRONZE u10000000) ;; 10 STX
(define-constant TIER-THRESHOLD-SILVER u100000000) ;; 100 STX
(define-constant TIER-THRESHOLD-GOLD u1000000000) ;; 1000 STX
(define-constant TIER-THRESHOLD-PLATINUM u10000000000) ;; 10000 STX

;; Data Variables
(define-data-var pool-nonce uint u0)
(define-data-var position-nonce uint u0)
(define-data-var total-value-locked uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var protocol-treasury uint u0)
(define-data-var global-fractal-index uint u100) ;; Starting at 1.0x
(define-data-var active-users uint u0)

;; Data Maps
(define-map pools
    uint
    {
        name: (string-ascii 32),
        asset-type: (string-ascii 10),
        base-apy: uint,
        fractal-bonus: uint,
        total-staked: uint,
        reward-pool: uint,
        compound-bounty: uint,
        last-update: uint,
        is-active: bool,
        created-at: uint
    }
)

(define-map positions
    uint
    {
        owner: principal,
        pool-id: uint,
        amount: uint,
        rewards-earned: uint,
        fractal-level: uint,
        tier: uint,
        last-compound: uint,
        lock-until: uint,
        auto-compound: bool,
        is-active: bool,
        created-at: uint
    }
)

(define-map user-positions
    principal
    (list 20 uint)
)

(define-map user-stats
    principal
    {
        total-staked: uint,
        total-earned: uint,
        tier-level: uint,
        referral-count: uint,
        fractal-score: uint,
        last-action: uint
    }
)

(define-map pool-tiers
    {pool-id: uint, tier: uint}
    {
        participants: uint,
        total-staked: uint,
        bonus-multiplier: uint
    }
)

(define-map referrals
    principal
    principal
)

;; Helper Functions

(define-private (min-uint (a uint) (b uint))
    (if (<= a b) a b)
)

(define-private (max-uint (a uint) (b uint))
    (if (>= a b) a b)
)

(define-private (calculate-tier (amount uint))
    ;; Calculate tier based on staked amount
    (if (>= amount TIER-THRESHOLD-PLATINUM)
        u4
        (if (>= amount TIER-THRESHOLD-GOLD)
            u3
            (if (>= amount TIER-THRESHOLD-SILVER)
                u2
                (if (>= amount TIER-THRESHOLD-BRONZE)
                    u1
                    u0))))
)

(define-private (calculate-fractal-bonus (level uint) (base-amount uint))
    ;; Calculate fractal bonus using recursive formula
    (let
        (
            (fractal-factor (/ (* level FRACTAL-MULTIPLIER) u100))
            (network-effect (/ (* (var-get active-users) u1) u1000))
            (combined-bonus (+ fractal-factor network-effect))
        )
        (/ (* base-amount combined-bonus) u100)
    )
)

(define-private (calculate-compound-reward (amount uint) (apy uint) (blocks uint))
    ;; Calculate compound interest
    (let
        (
            (rate-per-block (/ apy u525600)) ;; APY to per-block rate
            (compound-periods (/ blocks COMPOUND-FREQUENCY))
            (simple-interest (/ (* amount rate-per-block blocks) u100))
        )
        simple-interest
    )
)

(define-private (update-user-tier (user principal))
    ;; Update user tier based on total staked
    (let
        (
            (user-data (default-to
                {total-staked: u0, total-earned: u0, tier-level: u0, 
                 referral-count: u0, fractal-score: u100, last-action: burn-block-height}
                (map-get? user-stats user)))
            (new-tier (calculate-tier (get total-staked user-data)))
        )
        (map-set user-stats user (merge user-data {
            tier-level: new-tier,
            last-action: burn-block-height
        }))
        (ok new-tier)
    )
)

(define-private (distribute-rewards (pool-id uint) (amount uint))
    ;; Distribute rewards to pool
    (let
        (
            (pool (unwrap! (map-get? pools pool-id) ERR-POOL-NOT-FOUND))
            (protocol-cut (/ (* amount PROTOCOL-FEE) u100))
            (pool-rewards (- amount protocol-cut))
        )
        (var-set protocol-treasury (+ (var-get protocol-treasury) protocol-cut))
        (map-set pools pool-id (merge pool {
            reward-pool: (+ (get reward-pool pool) pool-rewards),
            last-update: burn-block-height
        }))
        (ok true)
    )
)

(define-private (add-position-to-user (user principal) (position-id uint))
    (let
        (
            (current-positions (default-to (list) (map-get? user-positions user)))
        )
        (map-set user-positions user 
            (unwrap-panic (as-max-len? (append current-positions position-id) u20)))
        (ok true)
    )
)

;; Public Functions

(define-public (create-pool (name (string-ascii 32)) (asset-type (string-ascii 10)) (base-apy uint))
    ;; Create a new yield farming pool
    (let
        (
            (pool-id (+ (var-get pool-nonce) u1))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> base-apy u0) ERR-INVALID-AMOUNT)
        (asserts! (<= base-apy u100) ERR-INVALID-AMOUNT)
        
        (map-set pools pool-id {
            name: name,
            asset-type: asset-type,
            base-apy: base-apy,
            fractal-bonus: u0,
            total-staked: u0,
            reward-pool: u0,
            compound-bounty: u0,
            last-update: burn-block-height,
            is-active: true,
            created-at: burn-block-height
        })
        
        (var-set pool-nonce pool-id)
        (ok pool-id)
    )
)

(define-public (stake (pool-id uint) (amount uint) (lock-blocks uint) (auto-compound bool))
    ;; Stake tokens in a pool
    (let
        (
            (pool (unwrap! (map-get? pools pool-id) ERR-POOL-NOT-FOUND))
            (position-id (+ (var-get position-nonce) u1))
            (user-positions-count (len (default-to (list) (map-get? user-positions tx-sender))))
            (tier (calculate-tier amount))
            (fractal-level (+ u100 (/ (* user-positions-count u10) u1)))
        )
        ;; Validations
        (asserts! (get is-active pool) ERR-POOL-INACTIVE)
        (asserts! (>= amount MIN-STAKE) ERR-INVALID-AMOUNT)
        (asserts! (<= amount MAX-STAKE) ERR-INVALID-AMOUNT)
        (asserts! (< user-positions-count MAX-POSITIONS-PER-USER) ERR-MAX-POSITIONS)
        (asserts! (>= lock-blocks u0) ERR-INVALID-DURATION)
        (asserts! (<= lock-blocks u52560) ERR-INVALID-DURATION) ;; Max 365 days
        
        ;; Transfer tokens to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        ;; Create position
        (map-set positions position-id {
            owner: tx-sender,
            pool-id: pool-id,
            amount: amount,
            rewards-earned: u0,
            fractal-level: fractal-level,
            tier: tier,
            last-compound: burn-block-height,
            lock-until: (+ burn-block-height lock-blocks),
            auto-compound: auto-compound,
            is-active: true,
            created-at: burn-block-height
        })
        
        ;; Update pool
        (map-set pools pool-id (merge pool {
            total-staked: (+ (get total-staked pool) amount)
        }))
        
        ;; Update user stats
        (let
            (
                (user-data (default-to
                    {total-staked: u0, total-earned: u0, tier-level: u0,
                     referral-count: u0, fractal-score: u100, last-action: burn-block-height}
                    (map-get? user-stats tx-sender)))
            )
            (map-set user-stats tx-sender (merge user-data {
                total-staked: (+ (get total-staked user-data) amount),
                tier-level: tier,
                fractal-score: fractal-level,
                last-action: burn-block-height
            }))
        )
        
        ;; Update global stats
        (var-set position-nonce position-id)
        (var-set total-value-locked (+ (var-get total-value-locked) amount))
        (var-set active-users (+ (var-get active-users) u1))
        (unwrap! (add-position-to-user tx-sender position-id) (err u999))
        
        (ok position-id)
    )
)

(define-public (compound-position (position-id uint))
    ;; Compound rewards back into position
    (let
        (
            (position (unwrap! (map-get? positions position-id) ERR-POSITION-NOT-FOUND))
            (pool (unwrap! (map-get? pools (get pool-id position)) ERR-POOL-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get owner position)) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active position) ERR-POSITION-NOT-FOUND)
        
        ;; Calculate rewards
        (let
            (
                (blocks-elapsed (- burn-block-height (get last-compound position)))
                (base-reward (calculate-compound-reward 
                    (get amount position)
                    (get base-apy pool)
                    blocks-elapsed))
                (fractal-bonus (calculate-fractal-bonus 
                    (get fractal-level position)
                    base-reward))
                (total-reward (+ base-reward fractal-bonus))
            )
            
            ;; Update position with compounded amount
            (map-set positions position-id (merge position {
                amount: (+ (get amount position) total-reward),
                rewards-earned: (+ (get rewards-earned position) total-reward),
                last-compound: burn-block-height,
                fractal-level: (+ (get fractal-level position) u5) ;; Increase fractal level
            }))
            
            ;; Update user stats
            (let
                (
                    (user-data (unwrap! (map-get? user-stats tx-sender) ERR-NOT-AUTHORIZED))
                )
                (map-set user-stats tx-sender (merge user-data {
                    total-earned: (+ (get total-earned user-data) total-reward),
                    fractal-score: (+ (get fractal-score user-data) u5),
                    last-action: burn-block-height
                }))
            )
            
            (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) total-reward))
            (ok total-reward)
        )
    )
)

(define-public (withdraw (position-id uint))
    ;; Withdraw stake and rewards
    (let
        (
            (position (unwrap! (map-get? positions position-id) ERR-POSITION-NOT-FOUND))
            (pool (unwrap! (map-get? pools (get pool-id position)) ERR-POOL-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get owner position)) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active position) ERR-POSITION-NOT-FOUND)
        (asserts! (>= burn-block-height (get lock-until position)) ERR-LOCK-ACTIVE)
        
        ;; Calculate final rewards
        (let
            (
                (blocks-elapsed (- burn-block-height (get last-compound position)))
                (final-reward (calculate-compound-reward 
                    (get amount position)
                    (get base-apy pool)
                    blocks-elapsed))
                (total-payout (+ (get amount position) final-reward (get rewards-earned position)))
            )
            
            ;; Transfer funds
            (try! (as-contract (stx-transfer? total-payout tx-sender (get owner position))))
            
            ;; Update position
            (map-set positions position-id (merge position {
                is-active: false
            }))
            
            ;; Update pool
            (map-set pools (get pool-id position) (merge pool {
                total-staked: (- (get total-staked pool) (get amount position))
            }))
            
            ;; Update global stats
            (var-set total-value-locked (- (var-get total-value-locked) (get amount position)))
            (var-set active-users (- (var-get active-users) u1))
            
            (ok total-payout)
        )
    )
)

(define-public (emergency-withdraw (position-id uint))
    ;; Emergency withdrawal with penalty
    (let
        (
            (position (unwrap! (map-get? positions position-id) ERR-POSITION-NOT-FOUND))
            (pool (unwrap! (map-get? pools (get pool-id position)) ERR-POOL-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get owner position)) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active position) ERR-POSITION-NOT-FOUND)
        
        ;; Calculate withdrawal with penalty
        (let
            (
                (penalty (/ (* (get amount position) EMERGENCY-WITHDRAWAL-FEE) u100))
                (withdrawal-amount (- (get amount position) penalty))
            )
            
            ;; Transfer funds
            (try! (as-contract (stx-transfer? withdrawal-amount tx-sender (get owner position))))
            
            ;; Add penalty to protocol treasury
            (var-set protocol-treasury (+ (var-get protocol-treasury) penalty))
            
            ;; Update position
            (map-set positions position-id (merge position {
                is-active: false
            }))
            
            ;; Update pool
            (map-set pools (get pool-id position) (merge pool {
                total-staked: (- (get total-staked pool) (get amount position)),
                reward-pool: (+ (get reward-pool pool) (/ penalty u2)) ;; Half to reward pool
            }))
            
            ;; Update global stats
            (var-set total-value-locked (- (var-get total-value-locked) (get amount position)))
            
            (ok withdrawal-amount)
        )
    )
)

(define-public (boost-fractal (position-id uint))
    ;; Boost fractal level by burning rewards
    (let
        (
            (position (unwrap! (map-get? positions position-id) ERR-POSITION-NOT-FOUND))
            (boost-cost (/ (get amount position) u100)) ;; 1% of position
        )
        (asserts! (is-eq tx-sender (get owner position)) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active position) ERR-POSITION-NOT-FOUND)
        (asserts! (>= (get rewards-earned position) boost-cost) ERR-INSUFFICIENT-BALANCE)
        
        ;; Deduct cost and boost fractal level
        (map-set positions position-id (merge position {
            rewards-earned: (- (get rewards-earned position) boost-cost),
            fractal-level: (+ (get fractal-level position) u20) ;; +20% boost
        }))
        
        ;; Update global fractal index
        (var-set global-fractal-index (+ (var-get global-fractal-index) u1))
        
        (ok (get fractal-level position))
    )
)

(define-public (set-referral (referrer principal))
    ;; Set referral relationship
    (let
        (
            (existing-referral (map-get? referrals tx-sender))
        )
        (asserts! (is-none existing-referral) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-eq tx-sender referrer)) ERR-NOT-AUTHORIZED)
        
        ;; Set referral
        (map-set referrals tx-sender referrer)
        
        ;; Update referrer stats
        (let
            (
                (referrer-data (default-to
                    {total-staked: u0, total-earned: u0, tier-level: u0,
                     referral-count: u0, fractal-score: u100, last-action: burn-block-height}
                    (map-get? user-stats referrer)))
            )
            (map-set user-stats referrer (merge referrer-data {
                referral-count: (+ (get referral-count referrer-data) u1),
                fractal-score: (+ (get fractal-score referrer-data) u10)
            }))
        )
        
        (ok true)
    )
)

;; Read-only Functions

(define-read-only (get-pool-info (pool-id uint))
    (map-get? pools pool-id)
)

(define-read-only (get-position-info (position-id uint))
    (map-get? positions position-id)
)

(define-read-only (get-user-positions (user principal))
    (default-to (list) (map-get? user-positions user))
)

(define-read-only (get-user-stats (user principal))
    (default-to
        {total-staked: u0, total-earned: u0, tier-level: u0,
         referral-count: u0, fractal-score: u100, last-action: u0}
        (map-get? user-stats user))
)

(define-read-only (calculate-pending-rewards (position-id uint))
    ;; Calculate pending rewards for a position
    (match (map-get? positions position-id)
        position
        (match (map-get? pools (get pool-id position))
            pool
            (let
                (
                    (blocks-elapsed (- burn-block-height (get last-compound position)))
                    (base-reward (calculate-compound-reward
                        (get amount position)
                        (get base-apy pool)
                        blocks-elapsed))
                    (fractal-bonus (calculate-fractal-bonus
                        (get fractal-level position)
                        base-reward))
                )
                (ok (+ base-reward fractal-bonus))
            )
            ERR-POOL-NOT-FOUND
        )
        ERR-POSITION-NOT-FOUND
    )
)

(define-read-only (get-protocol-stats)
    {
        total-value-locked: (var-get total-value-locked),
        total-rewards: (var-get total-rewards-distributed),
        protocol-treasury: (var-get protocol-treasury),
        global-fractal: (var-get global-fractal-index),
        active-users: (var-get active-users),
        total-pools: (var-get pool-nonce),
        total-positions: (var-get position-nonce)
    }
)

(define-read-only (get-user-tier (user principal))
    (let
        (
            (stats (get-user-stats user))
        )
        (ok (get tier-level stats))
    )
)

(define-read-only (estimate-apy (pool-id uint) (amount uint) (fractal-level uint))
    ;; Estimate APY with fractal bonus
    (match (map-get? pools pool-id)
        pool
        (let
            (
                (base-apy (get base-apy pool))
                (tier-bonus (* (calculate-tier amount) NETWORK-BONUS))
                (fractal-multiplier (/ (* fractal-level FRACTAL-MULTIPLIER) u100))
                (total-apy (+ base-apy tier-bonus fractal-multiplier))
            )
            (ok total-apy)
        )
        ERR-POOL-NOT-FOUND
    )
)