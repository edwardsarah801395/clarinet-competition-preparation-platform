;; title: repertoire-management-and-strategy
;; version: 1.0.0
;; summary: Competition repertoire management with strategic planning and progress tracking
;; description: Comprehensive system for managing competition repertoire, practice strategies, and performance readiness

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-ALREADY-EXISTS (err u201))
(define-constant ERR-NOT-FOUND (err u202))
(define-constant ERR-INVALID-PARAMS (err u203))
(define-constant ERR-INVALID-SCORE (err u204))
(define-constant ERR-INVALID-STATUS (err u205))

;; Data variables
(define-data-var piece-counter uint u0)
(define-data-var strategy-counter uint u0)
(define-data-var session-counter uint u0)

;; Repertoire piece information
(define-map repertoire-pieces
    uint
    {
        owner: principal,
        title: (string-ascii 100),
        composer: (string-ascii 100),
        difficulty-level: uint,
        duration-minutes: uint,
        competition-type: (string-ascii 50),
        technical-challenges: (string-ascii 300),
        musical-goals: (string-ascii 300),
        status: (string-ascii 20),
        target-completion-date: uint,
        added-at: uint
    }
)

;; Practice strategy for each piece
(define-map practice-strategies
    uint
    {
        piece-id: uint,
        owner: principal,
        strategy-type: (string-ascii 50),
        daily-practice-minutes: uint,
        weekly-practice-days: uint,
        focus-areas: (string-ascii 400),
        technique-exercises: (string-ascii 300),
        tempo-progression: (string-ascii 200),
        memorization-plan: (string-ascii 300),
        created-at: uint,
        updated-at: uint
    }
)

;; Practice session tracking
(define-map practice-sessions
    uint
    {
        piece-id: uint,
        user: principal,
        session-date: uint,
        duration-minutes: uint,
        tempo-percentage: uint,
        sections-practiced: (string-ascii 200),
        goals-achieved: (string-ascii 300),
        challenges-noted: (string-ascii 300),
        next-session-focus: (string-ascii 200),
        quality-score: uint,
        created-at: uint
    }
)

;; Performance readiness assessment
(define-map readiness-assessments
    {piece-id: uint, assessment-id: uint}
    {
        user: principal,
        technical-readiness: uint,
        musical-maturity: uint,
        memorization-security: uint,
        tempo-stability: uint,
        stage-confidence: uint,
        overall-readiness: uint,
        recommendation: (string-ascii 200),
        assessed-at: uint
    }
)

;; Competition preparation timeline
(define-map preparation-timelines
    {user: principal, piece-id: uint}
    {
        start-date: uint,
        competition-date: uint,
        weeks-remaining: uint,
        phase: (string-ascii 30),
        completion-percentage: uint,
        on-track-status: bool,
        created-at: uint
    }
)

;; Piece progress metrics
(define-map piece-progress
    {piece-id: uint, user: principal}
    {
        total-practice-time: uint,
        practice-session-count: uint,
        current-tempo-percentage: uint,
        sections-mastered: uint,
        total-sections: uint,
        memorization-percentage: uint,
        last-practice-date: uint,
        streak-days: uint
    }
)

;; Competition strategy
(define-map competition-strategies
    {user: principal, competition-id: uint}
    {
        competition-name: (string-ascii 100),
        competition-date: uint,
        required-pieces: uint,
        selected-pieces: (list 10 uint),
        practice-priority: (string-ascii 200),
        performance-order: (string-ascii 100),
        warm-up-routine: (string-ascii 300),
        mental-preparation: (string-ascii 300),
        created-at: uint
    }
)

;; Add new repertoire piece
(define-public (add-piece
    (title (string-ascii 100))
    (composer (string-ascii 100))
    (difficulty uint)
    (duration uint)
    (comp-type (string-ascii 50))
    (challenges (string-ascii 300))
    (goals (string-ascii 300))
    (target-date uint))
    (let ((piece-id (+ (var-get piece-counter) u1)))
        (asserts! (and (>= difficulty u1) (<= difficulty u10)) ERR-INVALID-PARAMS)
        (asserts! (> duration u0) ERR-INVALID-PARAMS)
        
        (var-set piece-counter piece-id)
        
        (map-set repertoire-pieces piece-id {
            owner: tx-sender,
            title: title,
            composer: composer,
            difficulty-level: difficulty,
            duration-minutes: duration,
            competition-type: comp-type,
            technical-challenges: challenges,
            musical-goals: goals,
            status: "in-progress",
            target-completion-date: target-date,
            added-at: stacks-block-height
        })
        
        (map-set piece-progress {piece-id: piece-id, user: tx-sender} {
            total-practice-time: u0,
            practice-session-count: u0,
            current-tempo-percentage: u50,
            sections-mastered: u0,
            total-sections: u10,
            memorization-percentage: u0,
            last-practice-date: u0,
            streak-days: u0
        })
        
        (ok piece-id)
    )
)

;; Create practice strategy
(define-public (create-strategy
    (piece-id uint)
    (strategy-type (string-ascii 50))
    (daily-minutes uint)
    (weekly-days uint)
    (focus (string-ascii 400))
    (exercises (string-ascii 300))
    (tempo-plan (string-ascii 200))
    (memorization (string-ascii 300)))
    (let ((strategy-id (+ (var-get strategy-counter) u1)))
        (asserts! (is-some (map-get? repertoire-pieces piece-id)) ERR-NOT-FOUND)
        (asserts! (and (> daily-minutes u0) (<= daily-minutes u300)) ERR-INVALID-PARAMS)
        (asserts! (and (> weekly-days u0) (<= weekly-days u7)) ERR-INVALID-PARAMS)
        
        (var-set strategy-counter strategy-id)
        
        (ok (map-set practice-strategies strategy-id {
            piece-id: piece-id,
            owner: tx-sender,
            strategy-type: strategy-type,
            daily-practice-minutes: daily-minutes,
            weekly-practice-days: weekly-days,
            focus-areas: focus,
            technique-exercises: exercises,
            tempo-progression: tempo-plan,
            memorization-plan: memorization,
            created-at: stacks-block-height,
            updated-at: stacks-block-height
        }))
    )
)

;; Log practice session
(define-public (log-session
    (piece-id uint)
    (duration uint)
    (tempo-pct uint)
    (sections (string-ascii 200))
    (goals (string-ascii 300))
    (challenges (string-ascii 300))
    (next-focus (string-ascii 200))
    (quality uint))
    (let 
        (
            (session-id (+ (var-get session-counter) u1))
            (piece (unwrap! (map-get? repertoire-pieces piece-id) ERR-NOT-FOUND))
            (progress-key {piece-id: piece-id, user: tx-sender})
            (current-progress (unwrap! (map-get? piece-progress progress-key) ERR-NOT-FOUND))
        )
        (asserts! (is-eq (get owner piece) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (and (>= tempo-pct u0) (<= tempo-pct u120)) ERR-INVALID-PARAMS)
        (asserts! (and (>= quality u0) (<= quality u100)) ERR-INVALID-SCORE)
        
        (var-set session-counter session-id)
        
        (map-set practice-sessions session-id {
            piece-id: piece-id,
            user: tx-sender,
            session-date: stacks-block-height,
            duration-minutes: duration,
            tempo-percentage: tempo-pct,
            sections-practiced: sections,
            goals-achieved: goals,
            challenges-noted: challenges,
            next-session-focus: next-focus,
            quality-score: quality,
            created-at: stacks-block-height
        })
        
        (map-set piece-progress progress-key {
            total-practice-time: (+ (get total-practice-time current-progress) duration),
            practice-session-count: (+ (get practice-session-count current-progress) u1),
            current-tempo-percentage: tempo-pct,
            sections-mastered: (get sections-mastered current-progress),
            total-sections: (get total-sections current-progress),
            memorization-percentage: (get memorization-percentage current-progress),
            last-practice-date: stacks-block-height,
            streak-days: (calculate-streak (get last-practice-date current-progress) stacks-block-height (get streak-days current-progress))
        })
        
        (ok session-id)
    )
)

;; Assess performance readiness
(define-public (assess-readiness
    (piece-id uint)
    (assessment-id uint)
    (technical uint)
    (musical uint)
    (memorization uint)
    (tempo uint)
    (confidence uint)
    (recommendation (string-ascii 200)))
    (let 
        (
            (piece (unwrap! (map-get? repertoire-pieces piece-id) ERR-NOT-FOUND))
            (overall (calculate-readiness-score technical musical memorization tempo confidence))
        )
        (asserts! (is-eq (get owner piece) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (and (validate-score technical) (validate-score musical) (validate-score memorization)
                      (validate-score tempo) (validate-score confidence)) ERR-INVALID-SCORE)
        
        (ok (map-set readiness-assessments {piece-id: piece-id, assessment-id: assessment-id} {
            user: tx-sender,
            technical-readiness: technical,
            musical-maturity: musical,
            memorization-security: memorization,
            tempo-stability: tempo,
            stage-confidence: confidence,
            overall-readiness: overall,
            recommendation: recommendation,
            assessed-at: stacks-block-height
        }))
    )
)

;; Create preparation timeline
(define-public (create-timeline
    (piece-id uint)
    (start-date uint)
    (competition-date uint)
    (phase (string-ascii 30)))
    (let 
        (
            (timeline-key {user: tx-sender, piece-id: piece-id})
            (piece (unwrap! (map-get? repertoire-pieces piece-id) ERR-NOT-FOUND))
        )
        (asserts! (is-eq (get owner piece) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (> competition-date start-date) ERR-INVALID-PARAMS)
        
        (ok (map-set preparation-timelines timeline-key {
            start-date: start-date,
            competition-date: competition-date,
            weeks-remaining: (/ (- competition-date start-date) u10080),
            phase: phase,
            completion-percentage: u0,
            on-track-status: true,
            created-at: stacks-block-height
        }))
    )
)

;; Update piece status
(define-public (update-piece-status (piece-id uint) (new-status (string-ascii 20)))
    (let ((piece (unwrap! (map-get? repertoire-pieces piece-id) ERR-NOT-FOUND)))
        (asserts! (is-eq (get owner piece) tx-sender) ERR-NOT-AUTHORIZED)
        
        (ok (map-set repertoire-pieces piece-id (merge piece {status: new-status})))
    )
)

;; Update progress metrics
(define-public (update-progress
    (piece-id uint)
    (sections-mastered uint)
    (memorization-pct uint))
    (let 
        (
            (progress-key {piece-id: piece-id, user: tx-sender})
            (progress (unwrap! (map-get? piece-progress progress-key) ERR-NOT-FOUND))
        )
        (asserts! (<= sections-mastered (get total-sections progress)) ERR-INVALID-PARAMS)
        (asserts! (<= memorization-pct u100) ERR-INVALID-SCORE)
        
        (ok (map-set piece-progress progress-key (merge progress {
            sections-mastered: sections-mastered,
            memorization-percentage: memorization-pct
        })))
    )
)

;; Create competition strategy
(define-public (create-competition-strategy
    (competition-id uint)
    (comp-name (string-ascii 100))
    (comp-date uint)
    (required-pieces uint)
    (pieces (list 10 uint))
    (priority (string-ascii 200))
    (order (string-ascii 100))
    (warmup (string-ascii 300))
    (mental-prep (string-ascii 300)))
    (let ((strategy-key {user: tx-sender, competition-id: competition-id}))
        (asserts! (is-none (map-get? competition-strategies strategy-key)) ERR-ALREADY-EXISTS)
        (asserts! (> required-pieces u0) ERR-INVALID-PARAMS)
        
        (ok (map-set competition-strategies strategy-key {
            competition-name: comp-name,
            competition-date: comp-date,
            required-pieces: required-pieces,
            selected-pieces: pieces,
            practice-priority: priority,
            performance-order: order,
            warm-up-routine: warmup,
            mental-preparation: mental-prep,
            created-at: stacks-block-height
        }))
    )
)

;; Read-only functions

(define-read-only (get-piece (piece-id uint))
    (map-get? repertoire-pieces piece-id)
)

(define-read-only (get-strategy (strategy-id uint))
    (map-get? practice-strategies strategy-id)
)

(define-read-only (get-session (session-id uint))
    (map-get? practice-sessions session-id)
)

(define-read-only (get-progress (piece-id uint) (user principal))
    (map-get? piece-progress {piece-id: piece-id, user: user})
)

(define-read-only (get-readiness (piece-id uint) (assessment-id uint))
    (map-get? readiness-assessments {piece-id: piece-id, assessment-id: assessment-id})
)

(define-read-only (get-timeline (user principal) (piece-id uint))
    (map-get? preparation-timelines {user: user, piece-id: piece-id})
)

(define-read-only (get-competition-strategy (user principal) (competition-id uint))
    (map-get? competition-strategies {user: user, competition-id: competition-id})
)

;; Private functions

(define-private (validate-score (score uint))
    (and (>= score u0) (<= score u100))
)

(define-private (calculate-readiness-score
    (technical uint) (musical uint) (memorization uint) (tempo uint) (confidence uint))
    (/ (+ technical musical memorization tempo confidence) u5)
)

(define-private (calculate-streak (last-date uint) (current-date uint) (current-streak uint))
    (if (is-eq last-date u0)
        u1
        (if (<= (- current-date last-date) u144)
            (+ current-streak u1)
            u1
        )
    )
)

