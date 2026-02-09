;; title: worked-on-my-machine-confidence-betrayal
;; version: 1.0.0
;; summary: Measures gap between local dev success and production catastrophe
;; description: This contract tracks developer confidence levels before deployment
;;              and compares them with actual production outcomes to calculate betrayal scores.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_CONFIDENCE (err u101))
(define-constant ERR_INVALID_SEVERITY (err u102))
(define-constant ERR_DEPLOYMENT_NOT_FOUND (err u103))
(define-constant ERR_ALREADY_REPORTED (err u104))
(define-constant ERR_INVALID_TIMESTAMP (err u105))

(define-constant MIN_CONFIDENCE u1)
(define-constant MAX_CONFIDENCE u10)
(define-constant MIN_SEVERITY u0)
(define-constant MAX_SEVERITY u10)

;; Data Variables
(define-data-var deployment-counter uint u0)
(define-data-var total-betrayals uint u0)
(define-data-var total-deployments uint u0)

;; Data Maps
;; Store deployment records with confidence and outcome data
(define-map deployments
  { deployment-id: uint }
  {
    deployer: principal,
    confidence: uint,
    description: (string-ascii 256),
    timestamp: uint,
    outcome-reported: bool,
    incident-severity: uint,
    betrayal-score: uint
  }
)

;; Track user statistics
(define-map user-stats
  { user: principal }
  {
    total-deployments: uint,
    total-incidents: uint,
    average-confidence: uint,
    average-betrayal: uint,
    highest-betrayal: uint
  }
)

;; Track historical patterns by day of week (0=Sunday, 6=Saturday)
(define-map deployment-patterns
  { day-of-week: uint }
  {
    deployment-count: uint,
    incident-count: uint,
    total-betrayal: uint
  }
)

;; Public Functions

;; Record a new deployment with confidence level
(define-public (record-deployment (confidence uint) (description (string-ascii 256)) (timestamp uint))
  (let
    (
      (deployment-id (+ (var-get deployment-counter) u1))
      (deployer tx-sender)
    )
    ;; Validate inputs
    (asserts! (and (>= confidence MIN_CONFIDENCE) (<= confidence MAX_CONFIDENCE)) ERR_INVALID_CONFIDENCE)
    (asserts! (> timestamp u0) ERR_INVALID_TIMESTAMP)
    
    ;; Store deployment record
    (map-set deployments
      { deployment-id: deployment-id }
      {
        deployer: deployer,
        confidence: confidence,
        description: description,
        timestamp: timestamp,
        outcome-reported: false,
        incident-severity: u0,
        betrayal-score: u0
      }
    )
    
    ;; Update counters
    (var-set deployment-counter deployment-id)
    (var-set total-deployments (+ (var-get total-deployments) u1))
    
    ;; Update user stats
    (update-user-deployment-count deployer)
    
    (ok deployment-id)
  )
)

;; Report production outcome for a deployment
(define-public (report-outcome (deployment-id uint) (incident-severity uint))
  (let
    (
      (deployment (unwrap! (map-get? deployments { deployment-id: deployment-id }) ERR_DEPLOYMENT_NOT_FOUND))
      (deployer (get deployer deployment))
      (confidence (get confidence deployment))
      (betrayal (calculate-betrayal-score confidence incident-severity))
    )
    ;; Validate caller is the original deployer
    (asserts! (is-eq tx-sender deployer) ERR_UNAUTHORIZED)
    
    ;; Validate severity
    (asserts! (<= incident-severity MAX_SEVERITY) ERR_INVALID_SEVERITY)
    
    ;; Check if outcome was already reported
    (asserts! (not (get outcome-reported deployment)) ERR_ALREADY_REPORTED)
    
    ;; Update deployment record with outcome
    (map-set deployments
      { deployment-id: deployment-id }
      (merge deployment {
        outcome-reported: true,
        incident-severity: incident-severity,
        betrayal-score: betrayal
      })
    )
    
    ;; Update global statistics
    (if (> incident-severity u0)
      (var-set total-betrayals (+ (var-get total-betrayals) betrayal))
      true
    )
    
    ;; Update user statistics
    (update-user-outcome deployer incident-severity betrayal)
    
    (ok betrayal)
  )
)

;; Admin function to update deployment pattern data
(define-public (record-pattern (day-of-week uint) (had-incident bool))
  (let
    (
      (current-pattern (default-to 
        { deployment-count: u0, incident-count: u0, total-betrayal: u0 }
        (map-get? deployment-patterns { day-of-week: day-of-week })
      ))
      (new-deployment-count (+ (get deployment-count current-pattern) u1))
      (new-incident-count (if had-incident 
        (+ (get incident-count current-pattern) u1)
        (get incident-count current-pattern)
      ))
    )
    ;; Validate day of week
    (asserts! (<= day-of-week u6) (err u106))
    
    (map-set deployment-patterns
      { day-of-week: day-of-week }
      {
        deployment-count: new-deployment-count,
        incident-count: new-incident-count,
        total-betrayal: (get total-betrayal current-pattern)
      }
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get deployment details
(define-read-only (get-deployment (deployment-id uint))
  (map-get? deployments { deployment-id: deployment-id })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

;; Get deployment patterns by day
(define-read-only (get-pattern-by-day (day-of-week uint))
  (map-get? deployment-patterns { day-of-week: day-of-week })
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-deployments: (var-get total-deployments),
    total-betrayals: (var-get total-betrayals),
    deployment-counter: (var-get deployment-counter)
  })
)

;; Calculate recommended confidence adjustment
(define-read-only (get-confidence-adjustment (user principal))
  (let
    (
      (stats (unwrap! (map-get? user-stats { user: user }) (ok u0)))
      (avg-betrayal (get average-betrayal stats))
    )
    (ok (if (> avg-betrayal u5)
      ;; High betrayal: suggest reducing confidence
      (- u10 (/ avg-betrayal u2))
      ;; Low betrayal: confidence is calibrated
      u10
    ))
  )
)

;; Private Functions

;; Calculate betrayal score based on confidence and severity
(define-private (calculate-betrayal-score (confidence uint) (severity uint))
  (if (is-eq severity u0)
    u0  ;; No incident = no betrayal
    ;; Betrayal = confidence * severity (higher confidence + worse outcome = worse betrayal)
    (/ (* confidence severity) u2)
  )
)

;; Update user deployment count
(define-private (update-user-deployment-count (user principal))
  (let
    (
      (current-stats (default-to
        { total-deployments: u0, total-incidents: u0, average-confidence: u0, 
          average-betrayal: u0, highest-betrayal: u0 }
        (map-get? user-stats { user: user })
      ))
    )
    (map-set user-stats
      { user: user }
      (merge current-stats {
        total-deployments: (+ (get total-deployments current-stats) u1)
      })
    )
  )
)

;; Update user statistics after outcome is reported
(define-private (update-user-outcome (user principal) (severity uint) (betrayal uint))
  (let
    (
      (current-stats (unwrap-panic (map-get? user-stats { user: user })))
      (new-incident-count (if (> severity u0)
        (+ (get total-incidents current-stats) u1)
        (get total-incidents current-stats)
      ))
      (new-highest-betrayal (if (> betrayal (get highest-betrayal current-stats))
        betrayal
        (get highest-betrayal current-stats)
      ))
      (total-deps (get total-deployments current-stats))
      (new-avg-betrayal (if (> total-deps u0)
        (/ (+ (* (get average-betrayal current-stats) (- total-deps u1)) betrayal) total-deps)
        betrayal
      ))
    )
    (map-set user-stats
      { user: user }
      (merge current-stats {
        total-incidents: new-incident-count,
        average-betrayal: new-avg-betrayal,
        highest-betrayal: new-highest-betrayal
      })
    )
  )
)

