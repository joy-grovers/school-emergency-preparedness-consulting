(define-map threat-assessments
  { assessment-id: uint }
  {
    threat-type: (string-ascii 100),
    severity-level: uint,
    location: (string-ascii 200),
    status: (string-ascii 50),
    notes: (string-ascii 500)
  }
)

(define-map crisis-plans
  { plan-id: uint }
  {
    plan-name: (string-ascii 256),
    description: (string-ascii 500),
    completion-percentage: uint,
    last-reviewed: uint,
    status: (string-ascii 50)
  }
)

(define-map drill-records
  { drill-id: uint }
  {
    drill-name: (string-ascii 256),
    participants-count: uint,
    duration-minutes: uint,
    effectiveness-score: uint,
    completion-status: (string-ascii 50)
  }
)

(define-map response-training
  { training-id: uint }
  {
    training-type: (string-ascii 100),
    staff-count: uint,
    completion-date: uint,
    certification-status: (string-ascii 50)
  }
)

(define-data-var total-assessments uint u0)
(define-data-var total-plans uint u0)
(define-data-var total-drills uint u0)
(define-data-var total-trainings uint u0)
(define-data-var coordinator-principal principal tx-sender)

(define-public (create-threat-assessment (threat-type (string-ascii 100)) (severity uint) (location (string-ascii 200)) (notes (string-ascii 500)))
  (begin
    (asserts! (is-eq tx-sender (var-get coordinator-principal)) (err u100))
    (asserts! (<= severity u10) (err u101))
    (let ((assessment-id (var-get total-assessments)))
      (map-set threat-assessments
        { assessment-id: assessment-id }
        {
          threat-type: threat-type,
          severity-level: severity,
          location: location,
          status: "pending-review",
          notes: notes
        }
      )
      (var-set total-assessments (+ (var-get total-assessments) u1))
      (ok assessment-id)
    )
  )
)

(define-public (update-assessment-status (assessment-id uint) (new-status (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender (var-get coordinator-principal)) (err u100))
    (match (map-get? threat-assessments { assessment-id: assessment-id })
      assessment
        (begin
          (map-set threat-assessments
            { assessment-id: assessment-id }
            (merge assessment { status: new-status })
          )
          (ok true)
        )
      (err u102)
    )
  )
)

(define-public (create-crisis-plan (plan-name (string-ascii 256)) (description (string-ascii 500)))
  (begin
    (asserts! (is-eq tx-sender (var-get coordinator-principal)) (err u100))
    (let ((plan-id (var-get total-plans)))
      (map-set crisis-plans
        { plan-id: plan-id }
        {
          plan-name: plan-name,
          description: description,
          completion-percentage: u0,
          last-reviewed: u0,
          status: "draft"
        }
      )
      (var-set total-plans (+ (var-get total-plans) u1))
      (ok plan-id)
    )
  )
)

(define-public (update-plan-completion (plan-id uint) (completion-percentage uint))
  (begin
    (asserts! (is-eq tx-sender (var-get coordinator-principal)) (err u100))
    (asserts! (<= completion-percentage u100) (err u101))
    (match (map-get? crisis-plans { plan-id: plan-id })
      plan
        (begin
          (map-set crisis-plans
            { plan-id: plan-id }
            (merge plan { completion-percentage: completion-percentage })
          )
          (ok true)
        )
      (err u102)
    )
  )
)

(define-public (finalize-plan (plan-id uint))
  (begin
    (asserts! (is-eq tx-sender (var-get coordinator-principal)) (err u100))
    (match (map-get? crisis-plans { plan-id: plan-id })
      plan
        (begin
          (map-set crisis-plans
            { plan-id: plan-id }
            (merge plan { status: "finalized" })
          )
          (ok true)
        )
      (err u102)
    )
  )
)

(define-public (record-drill (drill-name (string-ascii 256)) (participants uint) (duration uint))
  (begin
    (asserts! (is-eq tx-sender (var-get coordinator-principal)) (err u100))
    (let ((drill-id (var-get total-drills)))
      (map-set drill-records
        { drill-id: drill-id }
        {
          drill-name: drill-name,
          participants-count: participants,
          duration-minutes: duration,
          effectiveness-score: u0,
          completion-status: "in-progress"
        }
      )
      (var-set total-drills (+ (var-get total-drills) u1))
      (ok drill-id)
    )
  )
)

(define-public (complete-drill (drill-id uint) (effectiveness-score uint))
  (begin
    (asserts! (is-eq tx-sender (var-get coordinator-principal)) (err u100))
    (asserts! (<= effectiveness-score u100) (err u101))
    (match (map-get? drill-records { drill-id: drill-id })
      drill
        (begin
          (map-set drill-records
            { drill-id: drill-id }
            (merge drill
              {
                effectiveness-score: effectiveness-score,
                completion-status: "completed"
              }
            )
          )
          (ok true)
        )
      (err u102)
    )
  )
)

(define-public (record-training (training-type (string-ascii 100)) (staff-count uint))
  (begin
    (asserts! (is-eq tx-sender (var-get coordinator-principal)) (err u100))
    (let ((training-id (var-get total-trainings)))
      (map-set response-training
        { training-id: training-id }
        {
          training-type: training-type,
          staff-count: staff-count,
          completion-date: u0,
          certification-status: "in-progress"
        }
      )
      (var-set total-trainings (+ (var-get total-trainings) u1))
      (ok training-id)
    )
  )
)

(define-public (certify-training (training-id uint))
  (begin
    (asserts! (is-eq tx-sender (var-get coordinator-principal)) (err u100))
    (match (map-get? response-training { training-id: training-id })
      training
        (begin
          (map-set response-training
            { training-id: training-id }
            (merge training { certification-status: "certified" })
          )
          (ok true)
        )
      (err u102)
    )
  )
)

(define-read-only (get-threat-assessment (assessment-id uint))
  (map-get? threat-assessments { assessment-id: assessment-id })
)

(define-read-only (get-crisis-plan (plan-id uint))
  (map-get? crisis-plans { plan-id: plan-id })
)

(define-read-only (get-drill-record (drill-id uint))
  (map-get? drill-records { drill-id: drill-id })
)

(define-read-only (get-training-record (training-id uint))
  (map-get? response-training { training-id: training-id })
)

(define-read-only (get-total-assessments)
  (var-get total-assessments)
)

(define-read-only (get-total-plans)
  (var-get total-plans)
)

(define-read-only (get-total-drills)
  (var-get total-drills)
)

(define-read-only (get-total-trainings)
  (var-get total-trainings)
)

