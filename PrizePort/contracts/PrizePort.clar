;; PrizePort - Prize Distribution Platform
;; A decentralized platform for creating and managing prize contests

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-contest-not-active (err u104))
(define-constant err-contest-ended (err u105))
(define-constant err-already-entered (err u106))
(define-constant err-winner-already-selected (err u107))
(define-constant err-no-participants (err u108))
(define-constant err-invalid-amount (err u109))
(define-constant err-not-winner (err u110))
(define-constant err-unauthorized (err u111))

;; Data Variables
(define-data-var contest-nonce uint u0)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee

;; Data Maps
(define-map contests
    uint
    {
        creator: principal,
        title: (string-ascii 100),
        prize-amount: uint,
        entry-fee: uint,
        max-participants: uint,
        current-participants: uint,
        start-block: uint,
        end-block: uint,
        is-active: bool,
        winner-index: (optional uint),
        prize-claimed: bool
    }
)

(define-map contest-participants
    {contest-id: uint, participant: principal}
    {
        entry-block: uint,
        entry-number: uint
    }
)

(define-map participant-by-number
    {contest-id: uint, entry-number: uint}
    principal
)

(define-map participant-contests
    principal
    (list 100 uint)
)

(define-map platform-earnings principal uint)

;; Private Functions
(define-private (is-contest-owner (contest-id uint) (caller principal))
    (match (map-get? contests contest-id)
        contest (is-eq (get creator contest) caller)
        false
    )
)

(define-private (is-contest-active (contest-id uint))
    (match (map-get? contests contest-id)
        contest 
        (and 
            (get is-active contest)
            (>= stacks-block-height (get start-block contest))
            (< stacks-block-height (get end-block contest))
        )
        false
    )
)

(define-private (has-contest-ended (contest-id uint))
    (match (map-get? contests contest-id)
        contest (>= stacks-block-height (get end-block contest))
        false
    )
)

(define-private (calculate-platform-fee (amount uint))
    (/ (* amount (var-get platform-fee-percentage)) u100)
)

(define-private (generate-random-index (contest-id uint) (max-value uint))
    (let
        (
            ;; Use stacks-block-height, contest id, and stx-liquid-supply for pseudo-randomness
            (random-source (+ (+ stacks-block-height contest-id) stx-liquid-supply))
        )
        (mod random-source max-value)
    )
)

;; Read-only Functions
(define-read-only (get-contest (contest-id uint))
    (ok (map-get? contests contest-id))
)

(define-read-only (get-participant-entry (contest-id uint) (participant principal))
    (ok (map-get? contest-participants {contest-id: contest-id, participant: participant}))
)

(define-read-only (get-winner-address (contest-id uint))
    (match (map-get? contests contest-id)
        contest
        (match (get winner-index contest)
            winner-idx
            (ok (map-get? participant-by-number {contest-id: contest-id, entry-number: winner-idx}))
            (ok none)
        )
        (ok none)
    )
)

(define-read-only (get-participant-contests (participant principal))
    (ok (default-to (list) (map-get? participant-contests participant)))
)

(define-read-only (get-platform-earnings (user principal))
    (ok (default-to u0 (map-get? platform-earnings user)))
)

(define-read-only (get-current-contest-nonce)
    (ok (var-get contest-nonce))
)

(define-read-only (get-platform-fee-percentage)
    (ok (var-get platform-fee-percentage))
)

(define-read-only (get-participant-by-number (contest-id uint) (entry-number uint))
    (ok (map-get? participant-by-number {contest-id: contest-id, entry-number: entry-number}))
)

;; Public Functions

;; Create a new contest
(define-public (create-contest 
    (title (string-ascii 100))
    (prize-amount uint)
    (entry-fee uint)
    (max-participants uint)
    (duration-blocks uint)
)
    (let
        (
            (contest-id (var-get contest-nonce))
            (start-block (+ stacks-block-height u1))
            (end-block (+ stacks-block-height duration-blocks))
        )
        (asserts! (> prize-amount u0) err-invalid-amount)
        (asserts! (> max-participants u0) err-invalid-amount)
        (asserts! (> duration-blocks u0) err-invalid-amount)
        
        ;; Transfer prize amount from creator to contract
        (try! (stx-transfer? prize-amount tx-sender (as-contract tx-sender)))
        
        ;; Create contest
        (map-set contests contest-id
            {
                creator: tx-sender,
                title: title,
                prize-amount: prize-amount,
                entry-fee: entry-fee,
                max-participants: max-participants,
                current-participants: u0,
                start-block: start-block,
                end-block: end-block,
                is-active: true,
                winner-index: none,
                prize-claimed: false
            }
        )
        
        ;; Increment contest nonce
        (var-set contest-nonce (+ contest-id u1))
        
        (ok contest-id)
    )
)

;; Enter a contest
(define-public (enter-contest (contest-id uint))
    (let
        (
            (contest (unwrap! (map-get? contests contest-id) err-not-found))
            (participant-entry (map-get? contest-participants {contest-id: contest-id, participant: tx-sender}))
            (current-count (get current-participants contest))
            (entry-fee (get entry-fee contest))
        )
        ;; Validations
        (asserts! (is-contest-active contest-id) err-contest-not-active)
        (asserts! (is-none participant-entry) err-already-entered)
        (asserts! (< current-count (get max-participants contest)) err-insufficient-funds)
        
        ;; Transfer entry fee if required
        (if (> entry-fee u0)
            (try! (stx-transfer? entry-fee tx-sender (as-contract tx-sender)))
            true
        )
        
        ;; Add participant
        (map-set contest-participants
            {contest-id: contest-id, participant: tx-sender}
            {
                entry-block: stacks-block-height,
                entry-number: current-count
            }
        )
        
        ;; Map entry number to participant address
        (map-set participant-by-number
            {contest-id: contest-id, entry-number: current-count}
            tx-sender
        )
        
        ;; Update contest participant count
        (map-set contests contest-id
            (merge contest {current-participants: (+ current-count u1)})
        )
        
        ;; Update participant's contest list
        (let
            (
                (current-contests (default-to (list) (map-get? participant-contests tx-sender)))
            )
            (map-set participant-contests tx-sender
                (unwrap-panic (as-max-len? (append current-contests contest-id) u100))
            )
        )
        
        (ok true)
    )
)

;; Select winner (can be called by contest creator after contest ends)
(define-public (select-winner (contest-id uint))
    (let
        (
            (contest (unwrap! (map-get? contests contest-id) err-not-found))
            (total-participants (get current-participants contest))
        )
        ;; Validations
        (asserts! (is-contest-owner contest-id tx-sender) err-owner-only)
        (asserts! (has-contest-ended contest-id) err-contest-not-active)
        (asserts! (is-none (get winner-index contest)) err-winner-already-selected)
        (asserts! (> total-participants u0) err-no-participants)
        
        ;; Generate random winner index
        (let
            (
                (winner-idx (generate-random-index contest-id total-participants))
            )
            ;; Update contest with winner index
            (map-set contests contest-id
                (merge contest {
                    winner-index: (some winner-idx),
                    is-active: false
                })
            )
            
            (ok winner-idx)
        )
    )
)

;; Claim prize (winner claims their prize)
(define-public (claim-prize (contest-id uint))
    (let
        (
            (contest (unwrap! (map-get? contests contest-id) err-not-found))
            (winner-idx (unwrap! (get winner-index contest) err-not-winner))
            (winner-address (unwrap! (map-get? participant-by-number {contest-id: contest-id, entry-number: winner-idx}) err-not-winner))
            (prize-amount (get prize-amount contest))
            (entry-fees (* (get current-participants contest) (get entry-fee contest)))
            (total-prize (+ prize-amount entry-fees))
            (platform-fee (calculate-platform-fee total-prize))
            (winner-amount (- total-prize platform-fee))
        )
        ;; Validations
        (asserts! (is-eq winner-address tx-sender) err-not-winner)
        (asserts! (not (get prize-claimed contest)) err-already-exists)
        
        ;; Transfer prize to winner
        (try! (as-contract (stx-transfer? winner-amount tx-sender winner-address)))
        
        ;; Transfer platform fee to contract owner
        (try! (as-contract (stx-transfer? platform-fee tx-sender contract-owner)))
        
        ;; Update platform earnings
        (map-set platform-earnings contract-owner
            (+ (default-to u0 (map-get? platform-earnings contract-owner)) platform-fee)
        )
        
        ;; Mark prize as claimed
        (map-set contests contest-id
            (merge contest {prize-claimed: true})
        )
        
        (ok winner-amount)
    )
)

;; Cancel contest (only creator, only if no participants)
(define-public (cancel-contest (contest-id uint))
    (let
        (
            (contest (unwrap! (map-get? contests contest-id) err-not-found))
        )
        ;; Validations
        (asserts! (is-contest-owner contest-id tx-sender) err-owner-only)
        (asserts! (is-eq (get current-participants contest) u0) err-already-exists)
        (asserts! (get is-active contest) err-contest-not-active)
        
        ;; Refund prize to creator
        (try! (as-contract (stx-transfer? (get prize-amount contest) tx-sender (get creator contest))))
        
        ;; Deactivate contest
        (map-set contests contest-id
            (merge contest {is-active: false})
        )
        
        (ok true)
    )
)

;; Update platform fee (only contract owner)
(define-public (update-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u20) err-invalid-amount) ;; Max 20% fee
        (var-set platform-fee-percentage new-fee)
        (ok true)
    )
)