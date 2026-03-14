;; title: cobbler_shoe_repair_registry
;; version: 1.0.0
;; summary: Smart contract for Cobbler Shoe Repair Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-STATUS u400)
(define-constant ERR-ALREADY-EXISTS u409)

(define-map repair-jobs
  { job-id: uint }
  {
    customer: principal,
    shoe-type: (string-ascii 50),
    description: (string-ascii 256),
    status: (string-ascii 20),
    repair-cost: uint,
    created-at: uint,
    completed-at: uint
  }
)

(define-map cobbler-profiles
  { cobbler: principal }
  {
    shop-name: (string-ascii 100),
    rating: uint,
    total-repairs: uint,
    active: bool
  }
)

(define-data-var next-job-id uint u1)
(define-data-var contract-owner principal tx-sender)

(define-public (register-cobbler (shop-name (string-ascii 100)))
  (let ((cobbler tx-sender))
    (if (is-some (map-get? cobbler-profiles { cobbler: cobbler }))
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set cobbler-profiles
          { cobbler: cobbler }
          {
            shop-name: shop-name,
            rating: u5,
            total-repairs: u0,
            active: true
          }
        )
        (ok true)
      )
    )
  )
)

(define-public (submit-repair-job
  (shoe-type (string-ascii 50))
  (description (string-ascii 256))
  (repair-cost uint)
)
  (let ((job-id (var-get next-job-id)))
    (begin
      (map-set repair-jobs
        { job-id: job-id }
        {
          customer: tx-sender,
          shoe-type: shoe-type,
          description: description,
          status: "pending",
          repair-cost: repair-cost,
          created-at: burn-block-height,
          completed-at: u0
        }
      )
      (var-set next-job-id (+ job-id u1))
      (ok job-id)
    )
  )
)

(define-public (update-job-status (job-id uint) (new-status (string-ascii 20)))
  (let ((job (map-get? repair-jobs { job-id: job-id })))
    (match job
      job-data
        (if (is-eq (get customer job-data) tx-sender)
          (err ERR-UNAUTHORIZED)
          (begin
            (map-set repair-jobs
              { job-id: job-id }
              (merge job-data { status: new-status, completed-at: (if (is-eq new-status "completed") burn-block-height u0) })
            )
            (ok true)
          )
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (rate-repair (job-id uint) (rating uint))
  (let ((job (map-get? repair-jobs { job-id: job-id })))
    (match job
      job-data
        (if (and (is-eq (get customer job-data) tx-sender) (is-eq (get status job-data) "completed"))
          (ok true)
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-repair-job (job-id uint))
  (map-get? repair-jobs { job-id: job-id })
)

(define-read-only (get-cobbler-profile (cobbler principal))
  (map-get? cobbler-profiles { cobbler: cobbler })
)

(define-read-only (get-next-job-id)
  (var-get next-job-id)
)
