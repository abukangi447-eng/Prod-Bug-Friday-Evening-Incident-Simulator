;; title: weekend-ruined-by-rollback-likelihood
;; version: 1.0.0
;; summary: Predicts probability of spending Saturday debugging instead of touching grass
;; description: This contract analyzes deployment timing, code complexity, and historical patterns
;;              to calculate the likelihood of weekend-ruining rollbacks.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_INVALID_TIMESTAMP (err u201))
(define-constant ERR_INVALID_COMPLEXITY (err u202))
(define-constant ERR_DEPLOYMENT_NOT_FOUND (err u203))
(define-constant ERR_ALREADY_RESOLVED (err u204))
(define-constant ERR_INVALID_DAY (err u205))

;; Risk thresholds
(define-constant LOW_RISK_THRESHOLD u30)
(define-constant MEDIUM_RISK_THRESHOLD u60)
(define-constant HIGH_RISK_THRESHOLD u80)

;; Time constants (minutes from start of week, Sunday = 0)
(define-constant FRIDAY_4PM u7200)  ;; Friday 4:00 PM in minutes from Sunday midnight
(define-constant SATURDAY_START u8640)  ;; Saturday midnight
(define-constant SUNDAY_END u10080)  ;; Sunday midnight (end of week)

;; Complexity weight factors
(define-constant WEIGHT_LINES u2)
(define-constant WEIGHT_FILES u5)
(define-constant WEIGHT_DEPENDENCIES u10)

;; Data Variables
(define-data-var risk-assessment-counter uint u0)
(define-data-var total-weekend-incidents uint u0)
(define-data-var total-rollbacks uint u0)
(define-data-var total-hours-lost uint u0)

;; Data Maps

;; Store risk assessments for deployments
(define-map risk-assessments
  { assessment-id: uint }
  {
    deployer: principal,
    deployment-time: uint,
    lines-changed: uint,
    files-modified: uint,
    dependencies-affected: uint,
    risk-score: uint,
    rollback-probability: uint,
    estimated-hours-lost: uint,
    actual-rollback: bool,
    actual-hours-lost: uint,
    resolved: bool
  }
)

;; Track weekend incident history by user
(define-map user-weekend-history
  { user: principal }
  {
    total-friday-deploys: uint,
    weekend-incidents: uint,
    total-rollbacks: uint,
    total-hours-wasted: uint,
    worst-incident-hours: uint,
    risk-reputation: uint  ;; 0-100, higher = more risky deployer
  }
)

;; Track historical rollback patterns by time slot
(define-map time-slot-patterns
  { hour-of-week: uint }  ;; 0-167 (7 days * 24 hours)
  {
    deployment-count: uint,
    rollback-count: uint,
    average-resolution-hours: uint
  }
)

;; Track on-call team availability
(define-map team-availability
  { day-of-week: uint }  ;; 0-6 (Sunday-Saturday)
  {
    team-size: uint,
    response-time-minutes: uint,
    availability-score: uint  ;; 0-100
  }
)

;; Public Functions

;; Assess risk for a planned deployment
(define-public (assess-deployment-risk 
    (deployment-time uint) 
    (lines-changed uint) 
    (files-modified uint)
    (dependencies-affected uint))
  (let
    (
      (assessment-id (+ (var-get risk-assessment-counter) u1))
      (deployer tx-sender)
      (risk-score (calculate-risk-score deployment-time lines-changed files-modified dependencies-affected))
      (rollback-prob (calculate-rollback-probability risk-score deployer))
      (estimated-hours (estimate-recovery-hours risk-score deployment-time))
    )
    ;; Validate inputs
    (asserts! (> deployment-time u0) ERR_INVALID_TIMESTAMP)
    (asserts! (or (> lines-changed u0) (> files-modified u0)) ERR_INVALID_COMPLEXITY)
    
    ;; Store risk assessment
    (map-set risk-assessments
      { assessment-id: assessment-id }
      {
        deployer: deployer,
        deployment-time: deployment-time,
        lines-changed: lines-changed,
        files-modified: files-modified,
        dependencies-affected: dependencies-affected,
        risk-score: risk-score,
        rollback-probability: rollback-prob,
        estimated-hours-lost: estimated-hours,
        actual-rollback: false,
        actual-hours-lost: u0,
        resolved: false
      }
    )
    
    ;; Update counter
    (var-set risk-assessment-counter assessment-id)
    
    ;; Update user history
    (if (is-friday-evening deployment-time)
      (increment-friday-deploys deployer)
      true
    )
    
    (ok {
      assessment-id: assessment-id,
      risk-score: risk-score,
      rollback-probability: rollback-prob,
      estimated-hours-lost: estimated-hours,
      risk-level: (get-risk-level risk-score)
    })
  )
)

;; Report actual outcome after deployment
(define-public (report-deployment-outcome 
    (assessment-id uint) 
    (had-rollback bool) 
    (hours-lost uint))
  (let
    (
      (assessment (unwrap! (map-get? risk-assessments { assessment-id: assessment-id }) ERR_DEPLOYMENT_NOT_FOUND))
      (deployer (get deployer assessment))
    )
    ;; Validate caller
    (asserts! (is-eq tx-sender deployer) ERR_UNAUTHORIZED)
    
    ;; Check if already resolved
    (asserts! (not (get resolved assessment)) ERR_ALREADY_RESOLVED)
    
    ;; Update assessment with actual outcome
    (map-set risk-assessments
      { assessment-id: assessment-id }
      (merge assessment {
        actual-rollback: had-rollback,
        actual-hours-lost: hours-lost,
        resolved: true
      })
    )
    
    ;; Update global statistics
    (if had-rollback
      (begin
        (var-set total-rollbacks (+ (var-get total-rollbacks) u1))
        (var-set total-hours-lost (+ (var-get total-hours-lost) hours-lost))
        (if (is-weekend (get deployment-time assessment))
          (var-set total-weekend-incidents (+ (var-get total-weekend-incidents) u1))
          true
        )
      )
      true
    )
    
    ;; Update user weekend history
    (update-user-weekend-outcome deployer had-rollback hours-lost)
    
    (ok true)
  )
)

;; Set team availability for a specific day
(define-public (set-team-availability 
    (day-of-week uint) 
    (team-size uint) 
    (response-time-minutes uint))
  (let
    (
      (availability-score (calculate-availability-score team-size response-time-minutes))
    )
    ;; Validate day
    (asserts! (<= day-of-week u6) ERR_INVALID_DAY)
    
    (map-set team-availability
      { day-of-week: day-of-week }
      {
        team-size: team-size,
        response-time-minutes: response-time-minutes,
        availability-score: availability-score
      }
    )
    (ok availability-score)
  )
)

;; Read-Only Functions

;; Get risk assessment details
(define-read-only (get-risk-assessment (assessment-id uint))
  (map-get? risk-assessments { assessment-id: assessment-id })
)

;; Get user's weekend history
(define-read-only (get-user-weekend-history (user principal))
  (map-get? user-weekend-history { user: user })
)

;; Get team availability for a day
(define-read-only (get-team-availability (day-of-week uint))
  (map-get? team-availability { day-of-week: day-of-week })
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-assessments: (var-get risk-assessment-counter),
    total-weekend-incidents: (var-get total-weekend-incidents),
    total-rollbacks: (var-get total-rollbacks),
    total-hours-lost: (var-get total-hours-lost)
  })
)

;; Check if a specific time is high risk
(define-read-only (is-high-risk-time (deployment-time uint))
  (ok (or 
    (is-friday-evening deployment-time)
    (is-weekend deployment-time)
  ))
)

;; Get recommendation for deployment
(define-read-only (get-deployment-recommendation (risk-score uint))
  (ok (if (<= risk-score LOW_RISK_THRESHOLD)
    "GREEN: Safe to deploy - low risk"
    (if (<= risk-score MEDIUM_RISK_THRESHOLD)
      "YELLOW: Proceed with caution - medium risk"
      (if (<= risk-score HIGH_RISK_THRESHOLD)
        "ORANGE: High risk - consider postponing"
        "RED: ABORT - deploy on Monday instead"
      )
    )
  ))
)

;; Private Functions

;; Calculate overall risk score (0-100)
(define-private (calculate-risk-score 
    (deployment-time uint) 
    (lines-changed uint) 
    (files-modified uint)
    (dependencies-affected uint))
  (let
    (
      ;; Time risk: higher if Friday evening or weekend
      (time-risk (if (is-friday-evening deployment-time)
        u40
        (if (is-weekend deployment-time)
          u50
          u10
        )
      ))
      
      ;; Complexity risk based on changes
      (complexity-risk (+ 
        (/ lines-changed u10)  ;; Each 10 lines = 1 risk point
        (* files-modified WEIGHT_FILES)  ;; Each file = 5 risk points
        (* dependencies-affected WEIGHT_DEPENDENCIES)  ;; Each dependency = 10 points
      ))
      
      ;; Combine risks (weighted average)
      (combined-risk (/ (+ (* time-risk u6) (* complexity-risk u4)) u10))
    )
    ;; Cap at 100
    (if (> combined-risk u100)
      u100
      combined-risk
    )
  )
)

;; Calculate rollback probability based on risk score and user history
(define-private (calculate-rollback-probability (risk-score uint) (user principal))
  (let
    (
      (user-history (map-get? user-weekend-history { user: user }))
      (base-probability risk-score)
      (history-modifier (match user-history
        history (/ (get risk-reputation history) u5)  ;; Add 20% of reputation score
        u0
      ))
    )
    (let
      ((total-prob (+ base-probability history-modifier)))
      (if (> total-prob u100)
        u100
        total-prob
      )
    )
  )
)

;; Estimate recovery hours based on risk and timing
(define-private (estimate-recovery-hours (risk-score uint) (deployment-time uint))
  (let
    (
      ;; Base hours from risk score
      (base-hours (/ risk-score u20))  ;; Risk 100 = 5 hours
      
      ;; Weekend multiplier (harder to get help)
      (time-multiplier (if (is-weekend deployment-time)
        u3
        (if (is-friday-evening deployment-time)
          u2
          u1
        )
      ))
    )
    (* base-hours time-multiplier)
  )
)

;; Check if time is Friday evening (after 4 PM)
(define-private (is-friday-evening (time-in-minutes uint))
  (and 
    (>= time-in-minutes FRIDAY_4PM)
    (< time-in-minutes SATURDAY_START)
  )
)

;; Check if time is during weekend
(define-private (is-weekend (time-in-minutes uint))
  (>= time-in-minutes SATURDAY_START)
)

;; Get risk level description
(define-private (get-risk-level (risk-score uint))
  (if (<= risk-score LOW_RISK_THRESHOLD)
    "LOW"
    (if (<= risk-score MEDIUM_RISK_THRESHOLD)
      "MEDIUM"
      (if (<= risk-score HIGH_RISK_THRESHOLD)
        "HIGH"
        "CRITICAL"
      )
    )
  )
)

;; Increment user's Friday deployment count
(define-private (increment-friday-deploys (user principal))
  (let
    (
      (current-history (default-to
        { total-friday-deploys: u0, weekend-incidents: u0, total-rollbacks: u0,
          total-hours-wasted: u0, worst-incident-hours: u0, risk-reputation: u50 }
        (map-get? user-weekend-history { user: user })
      ))
    )
    (map-set user-weekend-history
      { user: user }
      (merge current-history {
        total-friday-deploys: (+ (get total-friday-deploys current-history) u1)
      })
    )
  )
)

;; Update user weekend outcome statistics
(define-private (update-user-weekend-outcome (user principal) (had-rollback bool) (hours-lost uint))
  (let
    (
      (current-history (unwrap-panic (map-get? user-weekend-history { user: user })))
      (new-weekend-incidents (if had-rollback
        (+ (get weekend-incidents current-history) u1)
        (get weekend-incidents current-history)
      ))
      (new-total-rollbacks (if had-rollback
        (+ (get total-rollbacks current-history) u1)
        (get total-rollbacks current-history)
      ))
      (new-hours-wasted (+ (get total-hours-wasted current-history) hours-lost))
      (new-worst-hours (if (> hours-lost (get worst-incident-hours current-history))
        hours-lost
        (get worst-incident-hours current-history)
      ))
      ;; Calculate new risk reputation
      (total-deploys (get total-friday-deploys current-history))
      (new-reputation (if (> total-deploys u0)
        (/ (* new-total-rollbacks u100) total-deploys)
        u50
      ))
    )
    (map-set user-weekend-history
      { user: user }
      (merge current-history {
        weekend-incidents: new-weekend-incidents,
        total-rollbacks: new-total-rollbacks,
        total-hours-wasted: new-hours-wasted,
        worst-incident-hours: new-worst-hours,
        risk-reputation: new-reputation
      })
    )
  )
)

;; Calculate team availability score
(define-private (calculate-availability-score (team-size uint) (response-time-minutes uint))
  (let
    (
      ;; More team members = higher score (max 50 points for team size)
      (team-score (if (> team-size u10)
        u50
        (* team-size u5)
      ))
      
      ;; Faster response = higher score (max 50 points)
      ;; Response time: <30 min = 50, 30-60 = 30, 60+ = 10
      (response-score (if (< response-time-minutes u30)
        u50
        (if (< response-time-minutes u60)
          u30
          u10
        )
      ))
    )
    (+ team-score response-score)
  )
)

