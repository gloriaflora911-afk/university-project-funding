;; University Project Funding Smart Contract
;; Enables students to raise funds for academic projects with milestone-based releases

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-project-ended (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-milestone-incomplete (err u107))
(define-constant err-already-claimed (err u108))
(define-constant err-deadline-passed (err u109))
(define-constant err-invalid-percentage (err u110))
(define-constant err-milestone-not-verified (err u111))
(define-constant err-project-not-funded (err u112))
(define-constant err-invalid-status (err u113))
(define-constant err-already-refunded (err u114))
(define-constant err-transfer-failed (err u115))

;; Project status constants
(define-constant status-active u1)
(define-constant status-funded u2)
(define-constant status-completed u3)
(define-constant status-cancelled u4)

;; Data Variables
(define-data-var project-counter uint u0)
(define-data-var milestone-counter uint u0)

;; Data Maps
(define-map projects
  uint
  {
    owner: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    funding-goal: uint,
    total-raised: uint,
    deadline: uint,
    created-at: uint,
    status: uint,
    total-milestones: uint,
    completed-milestones: uint
  }
)

(define-map milestones
  { project-id: uint, milestone-id: uint }
  {
    description: (string-utf8 200),
    funding-percentage: uint,
    completed: bool,
    verified: bool,
    completed-at: uint,
    funds-claimed: bool
  }
)

(define-map contributions
  { project-id: uint, contributor: principal }
  {
    amount: uint,
    contributed-at: uint,
    refunded: bool
  }
)

(define-map project-contributors
  { project-id: uint, index: uint }
  principal
)

(define-map project-contributor-count
  uint
  uint
)

(define-map milestone-verifiers
  { project-id: uint, milestone-id: uint, verifier: principal }
  bool
)

;; Private Functions
(define-private (is-project-owner (project-id uint) (caller principal))
  (match (map-get? projects project-id)
    project (is-eq (get owner project) caller)
    false
  )
)

(define-private (project-exists (project-id uint))
  (is-some (map-get? projects project-id))
)

(define-private (milestone-exists (project-id uint) (milestone-id uint))
  (is-some (map-get? milestones { project-id: project-id, milestone-id: milestone-id }))
)

(define-private (calculate-milestone-amount (project-id uint) (percentage uint))
  (match (map-get? projects project-id)
    project 
      (let ((total (get total-raised project)))
        (/ (* total percentage) u100)
      )
    u0
  )
)

(define-private (is-deadline-passed (project-id uint))
  (match (map-get? projects project-id)
    project (>= stacks-block-height (get deadline project))
    false
  )
)

(define-private (add-contributor-to-list (project-id uint) (contributor principal))
  (let 
    (
      (count (default-to u0 (map-get? project-contributor-count project-id)))
    )
    (map-set project-contributors { project-id: project-id, index: count } contributor)
    (map-set project-contributor-count project-id (+ count u1))
    (ok true)
  )
)

;; Public Functions

;; Create a new project
(define-public (create-project (title (string-ascii 100)) (description (string-utf8 500)) (funding-goal uint) (duration uint))
  (let
    (
      (project-id (+ (var-get project-counter) u1))
      (deadline (+ stacks-block-height duration))
    )
    (asserts! (> funding-goal u0) err-invalid-amount)
    (asserts! (> duration u0) err-invalid-amount)
    
    (map-set projects project-id
      {
        owner: tx-sender,
        title: title,
        description: description,
        funding-goal: funding-goal,
        total-raised: u0,
        deadline: deadline,
        created-at: stacks-block-height,
        status: status-active,
        total-milestones: u0,
        completed-milestones: u0
      }
    )
    
    (var-set project-counter project-id)
    (ok project-id)
  )
)

;; Add milestone to project
(define-public (add-milestone (project-id uint) (milestone-id uint) (description (string-utf8 200)) (funding-percentage uint))
  (let
    (
      (project (unwrap! (map-get? projects project-id) err-not-found))
    )
    (asserts! (is-project-owner project-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status project) status-active) err-invalid-status)
    (asserts! (<= funding-percentage u100) err-invalid-percentage)
    (asserts! (> funding-percentage u0) err-invalid-percentage)
    (asserts! (not (milestone-exists project-id milestone-id)) err-already-exists)
    
    (map-set milestones { project-id: project-id, milestone-id: milestone-id }
      {
        description: description,
        funding-percentage: funding-percentage,
        completed: false,
        verified: false,
        completed-at: u0,
        funds-claimed: false
      }
    )
    
    (map-set projects project-id
      (merge project { total-milestones: (+ (get total-milestones project) u1) })
    )
    
    (ok true)
  )
)

;; Contribute to a project
(define-public (contribute (project-id uint) (amount uint))
  (let
    (
      (project (unwrap! (map-get? projects project-id) err-not-found))
      (existing-contribution (map-get? contributions { project-id: project-id, contributor: tx-sender }))
      (previous-amount (match existing-contribution
        contrib (get amount contrib)
        u0
      ))
      (new-total (+ previous-amount amount))
      (project-new-total (+ (get total-raised project) amount))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-eq (get status project) status-active) err-invalid-status)
    (asserts! (not (is-deadline-passed project-id)) err-deadline-passed)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (if (is-none existing-contribution)
      (unwrap! (add-contributor-to-list project-id tx-sender) err-transfer-failed)
      true
    )
    
    (map-set contributions { project-id: project-id, contributor: tx-sender }
      {
        amount: new-total,
        contributed-at: stacks-block-height,
        refunded: false
      }
    )
    
    (map-set projects project-id
      (merge project { total-raised: project-new-total })
    )
    
    (if (>= project-new-total (get funding-goal project))
      (begin
        (map-set projects project-id
          (merge project { status: status-funded, total-raised: project-new-total })
        )
        (ok true)
      )
      (ok true)
    )
  )
)

;; Complete a milestone
(define-public (complete-milestone (project-id uint) (milestone-id uint))
  (let
    (
      (project (unwrap! (map-get? projects project-id) err-not-found))
      (milestone (unwrap! (map-get? milestones { project-id: project-id, milestone-id: milestone-id }) err-not-found))
    )
    (asserts! (is-project-owner project-id tx-sender) err-unauthorized)
    (asserts! (or (is-eq (get status project) status-funded) (is-eq (get status project) status-active)) err-invalid-status)
    (asserts! (not (get completed milestone)) err-already-claimed)
    
    (map-set milestones { project-id: project-id, milestone-id: milestone-id }
      (merge milestone { completed: true, completed-at: stacks-block-height })
    )
    
    (ok true)
  )
)

;; Verify milestone completion
(define-public (verify-milestone (project-id uint) (milestone-id uint))
  (let
    (
      (project (unwrap! (map-get? projects project-id) err-not-found))
      (milestone (unwrap! (map-get? milestones { project-id: project-id, milestone-id: milestone-id }) err-not-found))
    )
    (asserts! (not (is-project-owner project-id tx-sender)) err-unauthorized)
    (asserts! (get completed milestone) err-milestone-incomplete)
    (asserts! (not (get verified milestone)) err-already-claimed)
    
    (map-set milestone-verifiers { project-id: project-id, milestone-id: milestone-id, verifier: tx-sender } true)
    
    (map-set milestones { project-id: project-id, milestone-id: milestone-id }
      (merge milestone { verified: true })
    )
    
    (ok true)
  )
)

;; Claim milestone funds
(define-public (claim-milestone-funds (project-id uint) (milestone-id uint))
  (let
    (
      (project (unwrap! (map-get? projects project-id) err-not-found))
      (milestone (unwrap! (map-get? milestones { project-id: project-id, milestone-id: milestone-id }) err-not-found))
      (amount (calculate-milestone-amount project-id (get funding-percentage milestone)))
    )
    (asserts! (is-project-owner project-id tx-sender) err-unauthorized)
    (asserts! (get completed milestone) err-milestone-incomplete)
    (asserts! (get verified milestone) err-milestone-not-verified)
    (asserts! (not (get funds-claimed milestone)) err-already-claimed)
    (asserts! (> amount u0) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? amount tx-sender (get owner project))))
    
    (map-set milestones { project-id: project-id, milestone-id: milestone-id }
      (merge milestone { funds-claimed: true })
    )
    
    (let
      (
        (new-completed (+ (get completed-milestones project) u1))
      )
      (map-set projects project-id
        (merge project { completed-milestones: new-completed })
      )
      
      (if (is-eq new-completed (get total-milestones project))
        (map-set projects project-id
          (merge project { status: status-completed, completed-milestones: new-completed })
        )
        true
      )
    )
    
    (ok amount)
  )
)

;; Request refund for failed project
(define-public (request-refund (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects project-id) err-not-found))
      (contribution (unwrap! (map-get? contributions { project-id: project-id, contributor: tx-sender }) err-not-found))
      (amount (get amount contribution))
    )
    (asserts! (or (is-deadline-passed project-id) (is-eq (get status project) status-cancelled)) err-invalid-status)
    (asserts! (< (get total-raised project) (get funding-goal project)) err-project-not-funded)
    (asserts! (not (get refunded contribution)) err-already-refunded)
    (asserts! (> amount u0) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    
    (map-set contributions { project-id: project-id, contributor: tx-sender }
      (merge contribution { refunded: true })
    )
    
    (ok amount)
  )
)

;; Cancel project by owner
(define-public (cancel-project (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects project-id) err-not-found))
    )
    (asserts! (is-project-owner project-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status project) status-active) err-invalid-status)
    
    (map-set projects project-id
      (merge project { status: status-cancelled })
    )
    
    (ok true)
  )
)

;; Read-only functions

;; Get project details
(define-read-only (get-project (project-id uint))
  (ok (unwrap! (map-get? projects project-id) err-not-found))
)

;; Get milestone details
(define-read-only (get-milestone (project-id uint) (milestone-id uint))
  (ok (unwrap! (map-get? milestones { project-id: project-id, milestone-id: milestone-id }) err-not-found))
)

;; Get contribution details
(define-read-only (get-contribution (project-id uint) (contributor principal))
  (ok (unwrap! (map-get? contributions { project-id: project-id, contributor: contributor }) err-not-found))
)

;; Get total raised for project
(define-read-only (get-project-total-raised (project-id uint))
  (match (map-get? projects project-id)
    project (ok (get total-raised project))
    err-not-found
  )
)

;; Get milestone fund allocation
(define-read-only (get-milestone-allocation (project-id uint) (milestone-id uint))
  (match (map-get? milestones { project-id: project-id, milestone-id: milestone-id })
    milestone 
      (ok (calculate-milestone-amount project-id (get funding-percentage milestone)))
    err-not-found
  )
)

;; Get project status
(define-read-only (get-project-status (project-id uint))
  (match (map-get? projects project-id)
    project (ok (get status project))
    err-not-found
  )
)

;; Check if milestone is claimable
(define-read-only (is-milestone-claimable (project-id uint) (milestone-id uint))
  (match (map-get? milestones { project-id: project-id, milestone-id: milestone-id })
    milestone 
      (ok (and 
        (get completed milestone)
        (get verified milestone)
        (not (get funds-claimed milestone))
      ))
    err-not-found
  )
)

;; Get contributor by index
(define-read-only (get-contributor (project-id uint) (index uint))
  (ok (unwrap! (map-get? project-contributors { project-id: project-id, index: index }) err-not-found))
)

;; Get total contributor count
(define-read-only (get-contributor-count (project-id uint))
  (ok (default-to u0 (map-get? project-contributor-count project-id)))
)

;; Get current project counter
(define-read-only (get-project-counter)
  (ok (var-get project-counter))
)

;; Check if address has verified milestone
(define-read-only (has-verified-milestone (project-id uint) (milestone-id uint) (verifier principal))
  (ok (default-to false (map-get? milestone-verifiers { project-id: project-id, milestone-id: milestone-id, verifier: verifier })))
)

;; title: project-funding
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

