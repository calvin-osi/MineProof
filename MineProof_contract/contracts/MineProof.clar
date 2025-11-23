;; title: MineProof
;; version: 1.0.0
;; summary: Tokenizes mineral batches with on-chain origin verification
;; description: A smart contract for tracking mineral batches from origin to destination,
;;              ensuring ethical sourcing and transparency in the mineral supply chain.

;; traits
;;

;; token definitions
;; Each mineral batch is represented as a unique NFT
(define-non-fungible-token mineral-batch uint)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-verified (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-not-verifier (err u106))

;; Batch status constants
(define-constant status-registered u1)
(define-constant status-verified u2)
(define-constant status-in-transit u3)
(define-constant status-delivered u4)
(define-constant status-rejected u5)

;; data vars
(define-data-var batch-counter uint u0)

;; data maps
;; Main batch information storage
(define-map batches
    uint
    {
        mineral-type: (string-ascii 64),
        weight-kg: uint,
        origin-mine: (string-ascii 128),
        origin-country: (string-ascii 64),
        extraction-date: uint,
        owner: principal,
        status: uint,
        verified: bool,
        verifier: (optional principal),
        verification-date: (optional uint),
        metadata-uri: (string-ascii 256)
    }
)

;; Authorized verifiers who can verify batch origins
(define-map verifiers principal bool)

;; Chain of custody tracking
(define-map custody-history
    { batch-id: uint, index: uint }
    {
        from: principal,
        to: principal,
        timestamp: uint,
        notes: (string-ascii 256)
    }
)

;; Track custody history length for each batch
(define-map custody-count uint uint)

;; public functions

;; Register a new mineral batch
(define-public (register-batch
    (mineral-type (string-ascii 64))
    (weight-kg uint)
    (origin-mine (string-ascii 128))
    (origin-country (string-ascii 64))
    (extraction-date uint)
    (metadata-uri (string-ascii 256))
)
    (let
        (
            (batch-id (+ (var-get batch-counter) u1))
        )
        ;; Mint NFT for the batch
        (try! (nft-mint? mineral-batch batch-id tx-sender))

        ;; Store batch information
        (map-set batches batch-id {
            mineral-type: mineral-type,
            weight-kg: weight-kg,
            origin-mine: origin-mine,
            origin-country: origin-country,
            extraction-date: extraction-date,
            owner: tx-sender,
            status: status-registered,
            verified: false,
            verifier: none,
            verification-date: none,
            metadata-uri: metadata-uri
        })

        ;; Initialize custody count
        (map-set custody-count batch-id u0)

        ;; Update counter
        (var-set batch-counter batch-id)

        (ok batch-id)
    )
)

;; Add an authorized verifier (owner only)
(define-public (add-verifier (verifier-address principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set verifiers verifier-address true)
        (ok true)
    )
)

;; Remove an authorized verifier (owner only)
(define-public (remove-verifier (verifier-address principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set verifiers verifier-address false)
        (ok true)
    )
)

;; Verify a batch's origin (verifier only)
(define-public (verify-batch (batch-id uint))
    (let
        (
            (batch (unwrap! (map-get? batches batch-id) err-not-found))
        )
        ;; Check if sender is authorized verifier
        (asserts! (default-to false (map-get? verifiers tx-sender)) err-not-verifier)
        ;; Check if not already verified
        (asserts! (not (get verified batch)) err-already-verified)

        ;; Update batch with verification
        (map-set batches batch-id (merge batch {
            verified: true,
            verifier: (some tx-sender),
            verification-date: (some stacks-block-height),
            status: status-verified
        }))

        (ok true)
    )
)

;; Reject a batch verification (verifier only)
(define-public (reject-batch (batch-id uint))
    (let
        (
            (batch (unwrap! (map-get? batches batch-id) err-not-found))
        )
        ;; Check if sender is authorized verifier
        (asserts! (default-to false (map-get? verifiers tx-sender)) err-not-verifier)
        ;; Check if not already verified
        (asserts! (not (get verified batch)) err-already-verified)

        ;; Update batch status to rejected
        (map-set batches batch-id (merge batch {
            status: status-rejected,
            verifier: (some tx-sender),
            verification-date: (some stacks-block-height)
        }))

        (ok true)
    )
)

;; Transfer batch ownership (current owner only)
(define-public (transfer-batch (batch-id uint) (new-owner principal) (notes (string-ascii 256)))
    (let
        (
            (batch (unwrap! (map-get? batches batch-id) err-not-found))
            (current-custody-count (default-to u0 (map-get? custody-count batch-id)))
        )
        ;; Check if sender is current owner
        (asserts! (is-eq tx-sender (get owner batch)) err-unauthorized)

        ;; Transfer NFT
        (try! (nft-transfer? mineral-batch batch-id tx-sender new-owner))

        ;; Record custody transfer
        (map-set custody-history
            { batch-id: batch-id, index: current-custody-count }
            {
                from: tx-sender,
                to: new-owner,
                timestamp: stacks-block-height,
                notes: notes
            }
        )

        ;; Update custody count
        (map-set custody-count batch-id (+ current-custody-count u1))

        ;; Update batch owner
        (map-set batches batch-id (merge batch {
            owner: new-owner,
            status: status-in-transit
        }))

        (ok true)
    )
)

;; Update batch status (owner only)
(define-public (update-status (batch-id uint) (new-status uint))
    (let
        (
            (batch (unwrap! (map-get? batches batch-id) err-not-found))
        )
        ;; Check if sender is current owner
        (asserts! (is-eq tx-sender (get owner batch)) err-unauthorized)
        ;; Validate status
        (asserts! (and (>= new-status u1) (<= new-status u5)) err-invalid-status)

        ;; Update status
        (map-set batches batch-id (merge batch {
            status: new-status
        }))

        (ok true)
    )
)

;; Update metadata URI (owner only)
(define-public (update-metadata (batch-id uint) (new-uri (string-ascii 256)))
    (let
        (
            (batch (unwrap! (map-get? batches batch-id) err-not-found))
        )
        ;; Check if sender is current owner
        (asserts! (is-eq tx-sender (get owner batch)) err-unauthorized)

        ;; Update metadata URI
        (map-set batches batch-id (merge batch {
            metadata-uri: new-uri
        }))

        (ok true)
    )
)

;; read only functions

;; Get batch details
(define-read-only (get-batch (batch-id uint))
    (map-get? batches batch-id)
)

;; Get batch owner
(define-read-only (get-batch-owner (batch-id uint))
    (nft-get-owner? mineral-batch batch-id)
)

;; Check if address is a verifier
(define-read-only (is-verifier (address principal))
    (default-to false (map-get? verifiers address))
)

;; Get total number of batches registered
(define-read-only (get-batch-count)
    (var-get batch-counter)
)

;; Get custody history entry
(define-read-only (get-custody-entry (batch-id uint) (index uint))
    (map-get? custody-history { batch-id: batch-id, index: index })
)

;; Get total custody transfers for a batch
(define-read-only (get-custody-count (batch-id uint))
    (default-to u0 (map-get? custody-count batch-id))
)

;; Check if batch is verified
(define-read-only (is-batch-verified (batch-id uint))
    (match (map-get? batches batch-id)
        batch (get verified batch)
        false
    )
)

;; Get batch status
(define-read-only (get-batch-status (batch-id uint))
    (match (map-get? batches batch-id)
        batch (some (get status batch))
        none
    )
)

;; Get batch verification info
(define-read-only (get-verification-info (batch-id uint))
    (match (map-get? batches batch-id)
        batch (some {
            verified: (get verified batch),
            verifier: (get verifier batch),
            verification-date: (get verification-date batch)
        })
        none
    )
)

;; Get contract owner
(define-read-only (get-contract-owner)
    contract-owner
)

;; private functions
;;
