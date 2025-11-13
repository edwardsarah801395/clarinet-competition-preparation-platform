;; title: mock-audition-and-feedback
;; version: 1.0.0
;; summary: Mock audition system with AI-powered feedback for competition preparation
;; description: Enables clarinetists to conduct mock auditions with detailed performance feedback

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-EXISTS (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-INVALID-PARAMS (err u103))
(define-constant ERR-INVALID-SCORE (err u104))
(define-constant ERR-NOT-COMPLETED (err u105))

;; Data variables
(define-data-var audition-counter uint u0)
(define-data-var feedback-counter uint u0)

;; User profile with competition preparation stats
(define-map user-profiles
    principal
    {
        total-auditions: uint,
        completed-auditions: uint,
        average-score: uint,
        highest-score: uint,
        total-practice-time: uint,
        registered-at: uint
    }
)

;; Mock audition configuration
(define-map auditions
    uint
    {
        owner: principal,
        competition-type: (string-ascii 50),
        difficulty-level: uint,
        time-limit: uint,
        repertoire-count: uint,
        recording-url: (string-ascii 256),
        status: (string-ascii 20),
        scheduled-date: uint,
        created-at: uint
    }
)

;; Performance evaluation metrics
(define-map performance-metrics
    uint
    {
        audition-id: uint,
        tone-quality: uint,
        intonation: uint,
        rhythm-accuracy: uint,
        articulation: uint,
        dynamics: uint,
        phrasing: uint,
        technique: uint,
        musicality: uint,
        overall-score: uint,
        evaluated-at: uint
    }
)

;; Detailed feedback from mock audition
(define-map audition-feedback
    uint
    {
        audition-id: uint,
        evaluator: principal,
        strengths: (string-ascii 500),
        areas-for-improvement: (string-ascii 500),
        specific-recommendations: (string-ascii 500),
        next-steps: (string-ascii 300),
        confidence-level: uint,
        created-at: uint
    }
)

;; Practice recommendations based on feedback
(define-map practice-recommendations
    uint
    {
        user: principal,
        focus-area: (string-ascii 50),
        difficulty: uint,
        estimated-time: uint,
        priority: uint,
        exercises: (string-ascii 300),
        target-improvement: uint,
        created-at: uint
    }
)

;; Competition preparation milestones
(define-map preparation-milestones
    {user: principal, milestone-id: uint}
    {
        title: (string-ascii 100),
        description: (string-ascii 200),
        target-date: uint,
        completion-percentage: uint,
        status: (string-ascii 20),
        created-at: uint
    }
)

;; Initialize user profile
(define-public (register-user)
    (let ((caller tx-sender))
        (asserts! (is-none (map-get? user-profiles caller)) ERR-ALREADY-EXISTS)
        (ok (map-set user-profiles caller {
            total-auditions: u0,
            completed-auditions: u0,
            average-score: u0,
            highest-score: u0,
            total-practice-time: u0,
            registered-at: stacks-block-height
        }))
    )
)

;; Create mock audition
(define-public (create-audition 
    (competition-type (string-ascii 50))
    (difficulty-level uint)
    (time-limit uint)
    (repertoire-count uint)
    (scheduled-date uint))
    (let 
        (
            (audition-id (+ (var-get audition-counter) u1))
            (caller tx-sender)
        )
        (asserts! (and (>= difficulty-level u1) (<= difficulty-level u10)) ERR-INVALID-PARAMS)
        (asserts! (> time-limit u0) ERR-INVALID-PARAMS)
        (asserts! (> repertoire-count u0) ERR-INVALID-PARAMS)
        
        (var-set audition-counter audition-id)
        
        (map-set auditions audition-id {
            owner: caller,
            competition-type: competition-type,
            difficulty-level: difficulty-level,
            time-limit: time-limit,
            repertoire-count: repertoire-count,
            recording-url: "",
            status: "scheduled",
            scheduled-date: scheduled-date,
            created-at: stacks-block-height
        })
        
        (ok audition-id)
    )
)

;; Submit audition recording
(define-public (submit-recording (audition-id uint) (recording-url (string-ascii 256)))
    (let ((audition (unwrap! (map-get? auditions audition-id) ERR-NOT-FOUND)))
        (asserts! (is-eq (get owner audition) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status audition) "scheduled") ERR-INVALID-PARAMS)
        
        (ok (map-set auditions audition-id (merge audition {
            recording-url: recording-url,
            status: "submitted"
        })))
    )
)

;; Record performance metrics
(define-public (record-metrics
    (audition-id uint)
    (tone uint)
    (intonation uint)
    (rhythm uint)
    (articulation uint)
    (dynamics uint)
    (phrasing uint)
    (technique uint)
    (musicality uint))
    (let 
        (
            (audition (unwrap! (map-get? auditions audition-id) ERR-NOT-FOUND))
            (overall (calculate-overall-score tone intonation rhythm articulation dynamics phrasing technique musicality))
        )
        (asserts! (is-eq (get status audition) "submitted") ERR-NOT-COMPLETED)
        (asserts! (and (validate-score tone) (validate-score intonation) (validate-score rhythm)
                      (validate-score articulation) (validate-score dynamics) (validate-score phrasing)
                      (validate-score technique) (validate-score musicality)) ERR-INVALID-SCORE)
        
        (map-set performance-metrics audition-id {
            audition-id: audition-id,
            tone-quality: tone,
            intonation: intonation,
            rhythm-accuracy: rhythm,
            articulation: articulation,
            dynamics: dynamics,
            phrasing: phrasing,
            technique: technique,
            musicality: musicality,
            overall-score: overall,
            evaluated-at: stacks-block-height
        })
        
        (map-set auditions audition-id (merge audition {status: "evaluated"}))
        
        (update-user-stats (get owner audition) overall)
        
        (ok overall)
    )
)

;; Create detailed feedback
(define-public (create-feedback
    (audition-id uint)
    (strengths (string-ascii 500))
    (improvements (string-ascii 500))
    (recommendations (string-ascii 500))
    (next-steps (string-ascii 300))
    (confidence uint))
    (let 
        (
            (feedback-id (+ (var-get feedback-counter) u1))
            (audition (unwrap! (map-get? auditions audition-id) ERR-NOT-FOUND))
        )
        (asserts! (is-eq (get status audition) "evaluated") ERR-NOT-COMPLETED)
        (asserts! (and (>= confidence u1) (<= confidence u100)) ERR-INVALID-SCORE)
        
        (var-set feedback-counter feedback-id)
        
        (map-set audition-feedback feedback-id {
            audition-id: audition-id,
            evaluator: tx-sender,
            strengths: strengths,
            areas-for-improvement: improvements,
            specific-recommendations: recommendations,
            next-steps: next-steps,
            confidence-level: confidence,
            created-at: stacks-block-height
        })
        
        (map-set auditions audition-id (merge audition {status: "completed"}))
        
        (ok feedback-id)
    )
)

;; Generate practice recommendations
(define-public (create-recommendation
    (focus-area (string-ascii 50))
    (difficulty uint)
    (estimated-time uint)
    (priority uint)
    (exercises (string-ascii 300))
    (target-improvement uint))
    (let ((recommendation-id (+ (var-get feedback-counter) u1)))
        (asserts! (and (>= difficulty u1) (<= difficulty u10)) ERR-INVALID-PARAMS)
        (asserts! (and (>= priority u1) (<= priority u5)) ERR-INVALID-PARAMS)
        (asserts! (and (>= target-improvement u1) (<= target-improvement u100)) ERR-INVALID-SCORE)
        
        (ok (map-set practice-recommendations recommendation-id {
            user: tx-sender,
            focus-area: focus-area,
            difficulty: difficulty,
            estimated-time: estimated-time,
            priority: priority,
            exercises: exercises,
            target-improvement: target-improvement,
            created-at: stacks-block-height
        }))
    )
)

;; Create preparation milestone
(define-public (create-milestone
    (milestone-id uint)
    (title (string-ascii 100))
    (description (string-ascii 200))
    (target-date uint))
    (let ((caller tx-sender))
        (asserts! (is-none (map-get? preparation-milestones {user: caller, milestone-id: milestone-id})) ERR-ALREADY-EXISTS)
        
        (ok (map-set preparation-milestones {user: caller, milestone-id: milestone-id} {
            title: title,
            description: description,
            target-date: target-date,
            completion-percentage: u0,
            status: "in-progress",
            created-at: stacks-block-height
        }))
    )
)

;; Update milestone progress
(define-public (update-milestone-progress (milestone-id uint) (completion-percentage uint))
    (let 
        (
            (milestone-key {user: tx-sender, milestone-id: milestone-id})
            (milestone (unwrap! (map-get? preparation-milestones milestone-key) ERR-NOT-FOUND))
        )
        (asserts! (<= completion-percentage u100) ERR-INVALID-SCORE)
        
        (ok (map-set preparation-milestones milestone-key (merge milestone {
            completion-percentage: completion-percentage,
            status: (if (is-eq completion-percentage u100) "completed" "in-progress")
        })))
    )
)

;; Read-only functions

(define-read-only (get-user-profile (user principal))
    (map-get? user-profiles user)
)

(define-read-only (get-audition (audition-id uint))
    (map-get? auditions audition-id)
)

(define-read-only (get-metrics (audition-id uint))
    (map-get? performance-metrics audition-id)
)

(define-read-only (get-feedback (feedback-id uint))
    (map-get? audition-feedback feedback-id)
)

(define-read-only (get-recommendation (recommendation-id uint))
    (map-get? practice-recommendations recommendation-id)
)

(define-read-only (get-milestone (user principal) (milestone-id uint))
    (map-get? preparation-milestones {user: user, milestone-id: milestone-id})
)

;; Private functions

(define-private (validate-score (score uint))
    (and (>= score u0) (<= score u100))
)

(define-private (calculate-overall-score 
    (tone uint) (intonation uint) (rhythm uint) (articulation uint)
    (dynamics uint) (phrasing uint) (technique uint) (musicality uint))
    (/ (+ tone intonation rhythm articulation dynamics phrasing technique musicality) u8)
)

(define-private (update-user-stats (user principal) (score uint))
    (match (map-get? user-profiles user)
        profile (let 
            (
                (new-total (+ (get completed-auditions profile) u1))
                (new-avg (/ (+ (* (get average-score profile) (get completed-auditions profile)) score) new-total))
                (new-high (if (> score (get highest-score profile)) score (get highest-score profile)))
            )
            (map-set user-profiles user (merge profile {
                completed-auditions: new-total,
                average-score: new-avg,
                highest-score: new-high
            }))
        )
        false
    )
)

