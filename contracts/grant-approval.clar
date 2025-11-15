;; Grant Approval Contract
;; Approves and releases funds based on milestone completion

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u400))
(define-constant err-not-authorized (err u401))
(define-constant err-application-not-found (err u402))
(define-constant err-invalid-status (err u403))
(define-constant err-milestone-not-found (err u404))
(define-constant err-already-voted (err u405))
(define-constant err-insufficient-approvals (err u406))
(define-constant err-milestone-incomplete (err u407))
(define-constant err-invalid-milestone (err u408))

;; Application status constants
(define-constant status-pending u1)
(define-constant status-under-review u2)
(define-constant status-approved u3)
(define-constant status-rejected u4)
(define-constant status-active u5)
(define-constant status-completed u6)
(define-constant status-cancelled u7)

;; Milestone status constants
(define-constant milestone-pending u1)
(define-constant milestone-submitted u2)
(define-constant milestone-approved u3)
(define-constant milestone-rejected u4)

;; Data Variables
(define-data-var total-applications uint u0)
(define-data-var total-milestones uint u0)
(define-data-var approval-threshold uint u2)
(define-data-var total-reviewers uint u0)

;; Data Maps

;; Grant applications
(define-map grant-applications
    uint ;; application-id
    {
        applicant: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        requested-amount: uint,
        status: uint,
        submitted-at: uint,
        reviewed-at: (optional uint),
        total-votes: uint,
        approval-votes: uint,
        rejection-votes: uint
    }
)

;; Reviewers registry
(define-map reviewers
    principal
    {
        name: (string-ascii 100),
        expertise: (string-ascii 200),
        is-active: bool,
        joined-at: uint,
        total-reviews: uint,
        approval-rate: uint
    }
)

;; Application votes
(define-map application-votes
    {application-id: uint, reviewer: principal}
    {
        vote: bool,
        voted-at: uint,
        comments: (optional (string-ascii 300))
    }
)

;; Milestones
(define-map milestones
    {application-id: uint, milestone-id: uint}
    {
        description: (string-ascii 300),
        amount: uint,
        deadline: uint,
        status: uint,
        submitted-at: (optional uint),
        approved-at: (optional uint),
        deliverables: (optional (string-ascii 500))
    }
)

;; Milestone reviews
(define-map milestone-reviews
    {application-id: uint, milestone-id: uint, reviewer: principal}
    {
        approved: bool,
        reviewed-at: uint,
        feedback: (optional (string-ascii 300))
    }
)

;; Application milestones count
(define-map application-milestone-count
    uint ;; application-id
    {
        total-milestones: uint,
        completed-milestones: uint,
        pending-milestones: uint
    }
)

;; Reviewer assignments
(define-map reviewer-assignments
    {application-id: uint, reviewer: principal}
    {
        assigned-at: uint,
        is-lead: bool,
        has-reviewed: bool
    }
)

;; Read-only Functions

;; Check if caller is contract owner
(define-read-only (is-contract-owner)
    (is-eq tx-sender contract-owner)
)

;; Get application details
(define-read-only (get-application (application-id uint))
    (map-get? grant-applications application-id)
)

;; Get reviewer information
(define-read-only (get-reviewer (reviewer principal))
    (map-get? reviewers reviewer)
)

;; Get application vote
(define-read-only (get-vote (application-id uint) (reviewer principal))
    (map-get? application-votes {application-id: application-id, reviewer: reviewer})
)

;; Get milestone details
(define-read-only (get-milestone (application-id uint) (milestone-id uint))
    (map-get? milestones {application-id: application-id, milestone-id: milestone-id})
)

;; Get milestone review
(define-read-only (get-milestone-review (application-id uint) (milestone-id uint) (reviewer principal))
    (map-get? milestone-reviews {application-id: application-id, milestone-id: milestone-id, reviewer: reviewer})
)

;; Get milestone count for application
(define-read-only (get-milestone-count (application-id uint))
    (map-get? application-milestone-count application-id)
)

;; Get reviewer assignment
(define-read-only (get-reviewer-assignment (application-id uint) (reviewer principal))
    (map-get? reviewer-assignments {application-id: application-id, reviewer: reviewer})
)

;; Check if reviewer has voted
(define-read-only (has-voted (application-id uint) (reviewer principal))
    (is-some (map-get? application-votes {application-id: application-id, reviewer: reviewer}))
)

;; Get total applications
(define-read-only (get-total-applications)
    (ok (var-get total-applications))
)

;; Get approval threshold
(define-read-only (get-approval-threshold)
    (ok (var-get approval-threshold))
)

;; Public Functions

;; Submit grant application
(define-public (submit-application (title (string-ascii 100)) (description (string-ascii 500)) (requested-amount uint))
    (let
        (
            (application-id (+ (var-get total-applications) u1))
        )
        (asserts! (> requested-amount u0) err-invalid-status)
        
        (map-set grant-applications application-id {
            applicant: tx-sender,
            title: title,
            description: description,
            requested-amount: requested-amount,
            status: status-pending,
            submitted-at: stacks-block-height,
            reviewed-at: none,
            total-votes: u0,
            approval-votes: u0,
            rejection-votes: u0
        })
        
        (map-set application-milestone-count application-id {
            total-milestones: u0,
            completed-milestones: u0,
            pending-milestones: u0
        })
        
        (var-set total-applications application-id)
        (ok application-id)
    )
)

;; Register a reviewer
(define-public (register-reviewer (reviewer principal) (name (string-ascii 100)) (expertise (string-ascii 200)))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (map-set reviewers reviewer {
            name: name,
            expertise: expertise,
            is-active: true,
            joined-at: stacks-block-height,
            total-reviews: u0,
            approval-rate: u0
        })
        (var-set total-reviewers (+ (var-get total-reviewers) u1))
        (ok true)
    )
)

;; Assign reviewer to application
(define-public (assign-reviewer (application-id uint) (reviewer principal) (is-lead bool))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (is-some (map-get? grant-applications application-id)) err-application-not-found)
        (asserts! (is-some (map-get? reviewers reviewer)) err-not-authorized)
        
        (map-set reviewer-assignments {application-id: application-id, reviewer: reviewer} {
            assigned-at: stacks-block-height,
            is-lead: is-lead,
            has-reviewed: false
        })
        (ok true)
    )
)

;; Vote on application
(define-public (vote-on-application (application-id uint) (approve bool) (comments (optional (string-ascii 300))))
    (let
        (
            (application (unwrap! (map-get? grant-applications application-id) err-application-not-found))
            (reviewer-info (unwrap! (map-get? reviewers tx-sender) err-not-authorized))
        )
        (asserts! (get is-active reviewer-info) err-not-authorized)
        (asserts! (not (has-voted application-id tx-sender)) err-already-voted)
        
        ;; Record vote
        (map-set application-votes {application-id: application-id, reviewer: tx-sender} {
            vote: approve,
            voted-at: stacks-block-height,
            comments: comments
        })
        
        ;; Update application
        (map-set grant-applications application-id (merge application {
            total-votes: (+ (get total-votes application) u1),
            approval-votes: (if approve (+ (get approval-votes application) u1) (get approval-votes application)),
            rejection-votes: (if approve (get rejection-votes application) (+ (get rejection-votes application) u1))
        }))
        
        ;; Update reviewer stats
        (map-set reviewers tx-sender (merge reviewer-info {
            total-reviews: (+ (get total-reviews reviewer-info) u1)
        }))
        
        ;; Update assignment
        (match (map-get? reviewer-assignments {application-id: application-id, reviewer: tx-sender})
            assignment (map-set reviewer-assignments {application-id: application-id, reviewer: tx-sender}
                (merge assignment {has-reviewed: true}))
            true
        )
        
        (ok true)
    )
)

;; Approve grant application
(define-public (approve-grant (application-id uint))
    (let
        (
            (application (unwrap! (map-get? grant-applications application-id) err-application-not-found))
        )
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (>= (get approval-votes application) (var-get approval-threshold)) err-insufficient-approvals)
        
        (map-set grant-applications application-id (merge application {
            status: status-approved,
            reviewed-at: (some stacks-block-height)
        }))
        (ok true)
    )
)

;; Define milestone for approved grant
(define-public (define-milestone 
    (application-id uint) 
    (description (string-ascii 300)) 
    (amount uint) 
    (deadline uint))
    (let
        (
            (application (unwrap! (map-get? grant-applications application-id) err-application-not-found))
            (milestone-count (default-to {total-milestones: u0, completed-milestones: u0, pending-milestones: u0}
                (map-get? application-milestone-count application-id)))
            (milestone-id (+ (get total-milestones milestone-count) u1))
        )
        (asserts! (is-eq (get applicant application) tx-sender) err-not-authorized)
        (asserts! (is-eq (get status application) status-approved) err-invalid-status)
        
        (map-set milestones {application-id: application-id, milestone-id: milestone-id} {
            description: description,
            amount: amount,
            deadline: deadline,
            status: milestone-pending,
            submitted-at: none,
            approved-at: none,
            deliverables: none
        })
        
        (map-set application-milestone-count application-id {
            total-milestones: (+ (get total-milestones milestone-count) u1),
            completed-milestones: (get completed-milestones milestone-count),
            pending-milestones: (+ (get pending-milestones milestone-count) u1)
        })
        
        (var-set total-milestones (+ (var-get total-milestones) u1))
        (ok milestone-id)
    )
)

;; Submit milestone completion
(define-public (submit-milestone (application-id uint) (milestone-id uint) (deliverables (string-ascii 500)))
    (let
        (
            (application (unwrap! (map-get? grant-applications application-id) err-application-not-found))
            (milestone (unwrap! (map-get? milestones {application-id: application-id, milestone-id: milestone-id}) err-milestone-not-found))
        )
        (asserts! (is-eq (get applicant application) tx-sender) err-not-authorized)
        (asserts! (is-eq (get status milestone) milestone-pending) err-invalid-status)
        
        (map-set milestones {application-id: application-id, milestone-id: milestone-id} (merge milestone {
            status: milestone-submitted,
            submitted-at: (some stacks-block-height),
            deliverables: (some deliverables)
        }))
        (ok true)
    )
)

;; Review milestone submission
(define-public (review-milestone (application-id uint) (milestone-id uint) (approve bool) (feedback (optional (string-ascii 300))))
    (let
        (
            (milestone (unwrap! (map-get? milestones {application-id: application-id, milestone-id: milestone-id}) err-milestone-not-found))
            (reviewer-info (unwrap! (map-get? reviewers tx-sender) err-not-authorized))
        )
        (asserts! (get is-active reviewer-info) err-not-authorized)
        (asserts! (is-eq (get status milestone) milestone-submitted) err-invalid-status)
        
        (map-set milestone-reviews {application-id: application-id, milestone-id: milestone-id, reviewer: tx-sender} {
            approved: approve,
            reviewed-at: stacks-block-height,
            feedback: feedback
        })
        (ok true)
    )
)

;; Approve milestone release
(define-public (approve-milestone-release (application-id uint) (milestone-id uint))
    (let
        (
            (milestone (unwrap! (map-get? milestones {application-id: application-id, milestone-id: milestone-id}) err-milestone-not-found))
            (milestone-count (unwrap! (map-get? application-milestone-count application-id) err-application-not-found))
        )
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (is-eq (get status milestone) milestone-submitted) err-invalid-status)
        
        (map-set milestones {application-id: application-id, milestone-id: milestone-id} (merge milestone {
            status: milestone-approved,
            approved-at: (some stacks-block-height)
        }))
        
        (map-set application-milestone-count application-id {
            total-milestones: (get total-milestones milestone-count),
            completed-milestones: (+ (get completed-milestones milestone-count) u1),
            pending-milestones: (if (> (get pending-milestones milestone-count) u0)
                (- (get pending-milestones milestone-count) u1)
                u0)
        })
        (ok true)
    )
)

;; Update application status
(define-public (update-application-status (application-id uint) (new-status uint))
    (let
        (
            (application (unwrap! (map-get? grant-applications application-id) err-application-not-found))
        )
        (asserts! (is-contract-owner) err-owner-only)
        (map-set grant-applications application-id (merge application {status: new-status}))
        (ok true)
    )
)

;; Update approval threshold
(define-public (update-approval-threshold (new-threshold uint))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (var-set approval-threshold new-threshold)
        (ok true)
    )
)

