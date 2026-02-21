;; title: archery_club_membership_system
;; version: 1.0.0
;; summary: Smart contract for Archery Club Membership System

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-MEMBER u409)
(define-constant ERR-INVALID-TIER u400)
(define-constant CONTRACT-OWNER tx-sender)

(define-data-var total-members uint u0)
(define-data-var club-active bool true)

(define-map members
  { member-id: principal }
  { name: (string-ascii 50), tier: (string-ascii 20), joined-at: uint, active: bool }
)

(define-map membership-fees
  { tier: (string-ascii 20) }
  { fee-in-stx: uint, max-members: uint }
)

(define-map member-scores
  { member-id: principal }
  { score: uint, last-competition: uint }
)

(define-map competitions
  { comp-id: uint }
  { name: (string-ascii 50), date: uint, winner: (optional principal) }
)

(define-data-var next-competition-id uint u1)

(define-public (register-membership (member-name (string-ascii 50)) (tier (string-ascii 20)))
  (let ((member-exists (map-get? members { member-id: tx-sender })))
    (if (is-some member-exists)
      (err ERR-ALREADY-MEMBER)
      (begin
        (map-set members
          { member-id: tx-sender }
          { name: member-name, tier: tier, joined-at: burn-block-height, active: true }
        )
        (map-set member-scores
          { member-id: tx-sender }
          { score: u0, last-competition: u0 }
        )
        (var-set total-members (+ (var-get total-members) u1))
        (ok true)
      )
    )
  )
)

(define-public (update-member-score (member principal) (new-score uint))
  (let ((member-data (map-get? member-scores { member-id: member })))
    (if (is-none member-data)
      (err ERR-NOT-FOUND)
      (begin
        (map-set member-scores
          { member-id: member }
          { score: new-score, last-competition: burn-block-height }
        )
        (ok true)
      )
    )
  )
)

(define-public (deactivate-membership (member principal))
  (let ((member-data (map-get? members { member-id: member })))
    (if (or (is-none member-data) (not (is-eq tx-sender CONTRACT-OWNER)))
      (err ERR-UNAUTHORIZED)
      (begin
        (map-set members
          { member-id: member }
          { name: (get name (unwrap! member-data (err ERR-NOT-FOUND))), tier: (get tier (unwrap! member-data (err ERR-NOT-FOUND))), joined-at: (get joined-at (unwrap! member-data (err ERR-NOT-FOUND))), active: false }
        )
        (ok true)
      )
    )
  )
)

(define-public (create-competition (comp-name (string-ascii 50)))
  (if (not (is-eq tx-sender CONTRACT-OWNER))
    (err ERR-UNAUTHORIZED)
    (begin
      (map-set competitions
        { comp-id: (var-get next-competition-id) }
        { name: comp-name, date: burn-block-height, winner: none }
      )
      (var-set next-competition-id (+ (var-get next-competition-id) u1))
      (ok (var-get next-competition-id))
    )
  )
)

(define-public (set-winner (comp-id uint) (winner principal))
  (if (not (is-eq tx-sender CONTRACT-OWNER))
    (err ERR-UNAUTHORIZED)
    (let ((comp-data (map-get? competitions { comp-id: comp-id })))
      (if (is-none comp-data)
        (err ERR-NOT-FOUND)
        (begin
          (map-set competitions
            { comp-id: comp-id }
            { name: (get name (unwrap! comp-data (err ERR-NOT-FOUND))), date: (get date (unwrap! comp-data (err ERR-NOT-FOUND))), winner: (some winner) }
          )
          (ok true)
        )
      )
    )
  )
)

(define-read-only (get-member-info (member principal))
  (map-get? members { member-id: member })
)

(define-read-only (get-member-score (member principal))
  (map-get? member-scores { member-id: member })
)

(define-read-only (get-total-members)
  (ok (var-get total-members))
)
