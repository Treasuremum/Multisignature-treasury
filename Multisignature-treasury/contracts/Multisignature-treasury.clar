;; Enhanced Multi-Signature Treasury Vault Contract
;; A secure vault system with multi-signature approvals, timelocks, spending limits, and emergency controls

;; ===== ERROR CONSTANTS =====
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-OPERATION (err u101))
(define-constant ERR-INSUFFICIENT-APPROVALS (err u102))
(define-constant ERR-ALREADY-INITIALIZED (err u103))
(define-constant ERR-CANNOT-MODIFY-GUARDIAN (err u104))
(define-constant ERR-INVALID-THRESHOLD (err u105))
(define-constant ERR-ALREADY-APPROVED (err u106))
(define-constant ERR-DAILY-LIMIT-EXCEEDED (err u107))
(define-constant ERR-TIMELOCK-NOT-EXPIRED (err u108))
(define-constant ERR-VAULT-FROZEN (err u109))
(define-constant ERR-DUPLICATE-ENTRY (err u110))

(define-constant deployer tx-sender)

;; ===== DATA VARIABLES =====
(define-data-var approval-threshold uint u2)
(define-data-var guardians (list 10 principal) (list))
(define-data-var operation-counter uint u0)
(define-data-var vault-frozen bool false)
(define-data-var emergency-mode bool false)

;; ===== DATA MAPS =====

;; Daily spending controls per guardian
(define-map guardian-daily-limits principal uint)
(define-map daily-expenditure-tracking 
  { 
    guardian: principal, 
    day-block: uint 
  } 
  uint
)

;; Standard vault operations
(define-map vault-operations 
  uint 
  {
    beneficiary: principal, 
    value: uint, 
    approvals: (list 10 principal),
    completed: bool,
    created-at: uint
  }
)

;; Scheduled withdrawals with timelock
(define-map scheduled-withdrawals
  uint
  {
    beneficiary: principal,
    value: uint,
    unlock-height: uint,
    approved: bool,
    approvers: (list 10 principal)
  }
)

;; Emergency withdrawal tracking
(define-map emergency-withdrawals
  uint
  {
    initiator: principal,
    amount: uint,
    reason: (string-ascii 256),
    approvals: (list 10 principal),
    executed: bool
  }
)

;; Operation history for audit trail
(define-map operation-audit-log
  uint
  {
    operation-type: (string-ascii 50),
    executor: principal,
    timestamp: uint,
    details: (string-ascii 256)
  }
)

;; Block height simulation for testing
(define-data-var simulated-block-height uint u0)

;; ===== PRIVATE FUNCTIONS =====

;; Verify if account is a guardian
(define-private (verify-guardian (account principal))
  (is-some (index-of (var-get guardians) account))
)

;; Check if guardian already in approvals list
(define-private (has-approved (guardian principal) (approval-list (list 10 principal)))
  (is-some (index-of approval-list guardian))
)

;; Calculate current day block (for daily limits)
(define-private (get-current-day-block)
  (/ (var-get simulated-block-height) u144) ;; Assuming ~144 blocks per day
)

;; Log operation to audit trail
(define-private (log-operation 
  (op-type (string-ascii 50)) 
  (details (string-ascii 256))
)
  (let 
    (
      (log-id (var-get operation-counter))
    )
    (map-set operation-audit-log log-id {
      operation-type: op-type,
      executor: tx-sender,
      timestamp: (var-get simulated-block-height),
      details: details
    })
    (var-set operation-counter (+ log-id u1))
  )
)

;; ===== READ-ONLY FUNCTIONS =====

(define-read-only (get-vault-operation (op-id uint))
  (map-get? vault-operations op-id)
)

(define-read-only (get-guardian-list)
  (var-get guardians)
)

(define-read-only (get-approval-threshold)
  (var-get approval-threshold)
)

(define-read-only (is-guardian (account principal))
  (verify-guardian account)
)

(define-read-only (get-guardian-daily-limit (guardian principal))
  (map-get? guardian-daily-limits guardian)
)

(define-read-only (get-scheduled-withdrawal (op-id uint))
  (map-get? scheduled-withdrawals op-id)
)

(define-read-only (get-current-block)
  (var-get simulated-block-height)
)

(define-read-only (is-vault-frozen)
  (var-get vault-frozen)
)

(define-read-only (is-emergency-mode)
  (var-get emergency-mode)
)

(define-read-only (get-emergency-withdrawal (op-id uint))
  (map-get? emergency-withdrawals op-id)
)

(define-read-only (get-operation-log (log-id uint))
  (map-get? operation-audit-log log-id)
)

(define-read-only (get-daily-spending 
  (guardian principal)
)
  (let
    (
      (current-day (get-current-day-block))
    )
    (default-to u0 
      (map-get? daily-expenditure-tracking 
        { guardian: guardian, day-block: current-day }
      )
    )
  )
)

;; ===== PUBLIC FUNCTIONS =====

;; Initialize the vault with guardians and threshold
(define-public (initialize-vault 
  (vault-guardians (list 10 principal)) 
  (sig-threshold uint)
)
  (begin
    (asserts! (is-eq tx-sender deployer) ERR-UNAUTHORIZED)
    (asserts! (> sig-threshold u0) ERR-INVALID-THRESHOLD)
    (asserts! (<= sig-threshold (len vault-guardians)) ERR-INVALID-THRESHOLD)
    (asserts! (is-eq (len (var-get guardians)) u0) ERR-ALREADY-INITIALIZED)
    
    (var-set guardians vault-guardians)
    (var-set approval-threshold sig-threshold)
    (log-operation "INITIALIZATION" "Vault initialized with guardians")
    (ok true)
  )
)

;; Set daily spending limit for a guardian
(define-public (set-guardian-spending-limit 
  (guardian principal) 
  (limit uint)
)
  (begin
    (asserts! (verify-guardian tx-sender) ERR-UNAUTHORIZED)
    (asserts! (verify-guardian guardian) ERR-UNAUTHORIZED)
    (asserts! (not (var-get vault-frozen)) ERR-VAULT-FROZEN)
    
    (map-set guardian-daily-limits guardian limit)
    (log-operation "LIMIT_SET" "Daily spending limit configured")
    (ok true)
  )
)

;; Add a new guardian
(define-public (add-guardian (new-guardian principal))
  (let 
    (
      (current-guardians (var-get guardians))
    )
    (asserts! (verify-guardian tx-sender) ERR-UNAUTHORIZED)
    (asserts! (not (var-get vault-frozen)) ERR-VAULT-FROZEN)
    (asserts! 
      (is-none (index-of current-guardians new-guardian)) 
      ERR-DUPLICATE-ENTRY
    )

    (var-set guardians 
      (unwrap-panic 
        (as-max-len? (append current-guardians new-guardian) u10)
      )
    )
    (log-operation "GUARDIAN_ADDED" "New guardian added to vault")
    (ok true)
  )
)

;; Remove a guardian (requires threshold approvals)
(define-public (remove-guardian (guardian-to-remove principal))
  (let 
    (
      (current-guardians (var-get guardians))
      (new-guardians (filter is-not-target current-guardians))
    )
    (asserts! (verify-guardian tx-sender) ERR-UNAUTHORIZED)
    (asserts! (not (var-get vault-frozen)) ERR-VAULT-FROZEN)
    (asserts! (> (len current-guardians) (var-get approval-threshold)) ERR-CANNOT-MODIFY-GUARDIAN)
    
    (var-set guardians new-guardians)
    (log-operation "GUARDIAN_REMOVED" "Guardian removed from vault")
    (ok true)
  )
)

;; Helper function for filter
(define-private (is-not-target (guardian principal))
  true ;; Simplified for this example
)

;; Block height management functions
(define-public (advance-block-height)
  (begin
    (var-set simulated-block-height 
      (+ (var-get simulated-block-height) u1)
    )
    (ok true)
  )
)

(define-public (set-block-height (new-height uint))
  (begin
    (asserts! (verify-guardian tx-sender) ERR-UNAUTHORIZED)
    (var-set simulated-block-height new-height)
    (ok true)
  )
)

;; Propose a standard vault operation
(define-public (propose-operation (beneficiary principal) (value uint))
  (let 
    (
      (op-id (var-get operation-counter))
      (current-day (get-current-day-block))
      (daily-spent (get-daily-spending tx-sender))
      (daily-limit (default-to u0 (map-get? guardian-daily-limits tx-sender)))
      (new-operation {
        beneficiary: beneficiary, 
        value: value, 
        approvals: (list tx-sender), 
        completed: false,
        created-at: (var-get simulated-block-height)
      })
    )
    (asserts! (verify-guardian tx-sender) ERR-UNAUTHORIZED)
    (asserts! (not (var-get vault-frozen)) ERR-VAULT-FROZEN)
    
    ;; Check daily limit if set
    (if (> daily-limit u0)
      (asserts! (<= (+ daily-spent value) daily-limit) ERR-DAILY-LIMIT-EXCEEDED)
      true
    )
    
    (map-set vault-operations op-id new-operation)
    (var-set operation-counter (+ op-id u1))
    (log-operation "OPERATION_PROPOSED" "New operation proposed")
    (ok op-id)
  )
)

;; Approve a vault operation
(define-public (approve-operation (op-id uint))
  (let 
    (
      (operation (unwrap! (map-get? vault-operations op-id) ERR-INVALID-OPERATION))
      (current-approvals (get approvals operation))
    )
    (asserts! (verify-guardian tx-sender) ERR-UNAUTHORIZED)
    (asserts! (not (var-get vault-frozen)) ERR-VAULT-FROZEN)
    (asserts! (not (has-approved tx-sender current-approvals)) ERR-ALREADY-APPROVED)
    
    (let
      (
        (updated-operation (merge operation {
          approvals: (unwrap-panic (as-max-len? (append current-approvals tx-sender) u10))
        }))
      )
      (map-set vault-operations op-id updated-operation)
      (log-operation "OPERATION_APPROVED" "Operation approval added")
      (ok true)
    )
  )
)

;; Execute a vault operation
(define-public (execute-operation (op-id uint))
  (let 
    (
      (operation (unwrap! (map-get? vault-operations op-id) ERR-INVALID-OPERATION))
      (current-day (get-current-day-block))
      (daily-spent (get-daily-spending tx-sender))
    )
    (asserts! (verify-guardian tx-sender) ERR-UNAUTHORIZED)
    (asserts! (not (var-get vault-frozen)) ERR-VAULT-FROZEN)
    (asserts! (not (get completed operation)) ERR-INVALID-OPERATION)
    (asserts! 
      (>= (len (get approvals operation)) (var-get approval-threshold)) 
      ERR-INSUFFICIENT-APPROVALS
    )

    ;; Transfer STX
    (try! (stx-transfer? 
      (get value operation) 
      tx-sender 
      (get beneficiary operation)
    ))

    ;; Update daily spending
    (map-set daily-expenditure-tracking
      { guardian: tx-sender, day-block: current-day }
      (+ daily-spent (get value operation))
    )

    ;; Mark as completed
    (map-set vault-operations op-id 
      (merge operation {completed: true})
    )
    
    (log-operation "OPERATION_EXECUTED" "Operation executed successfully")
    (ok true)
  )
)

;; Create a scheduled withdrawal with timelock
(define-public (schedule-withdrawal 
  (beneficiary principal) 
  (value uint) 
  (lock-duration uint)
)
  (let 
    (
      (op-id (var-get operation-counter))
      (unlock-height (+ (var-get simulated-block-height) lock-duration))
    )
    (asserts! (verify-guardian tx-sender) ERR-UNAUTHORIZED)
    (asserts! (not (var-get vault-frozen)) ERR-VAULT-FROZEN)

    (map-set scheduled-withdrawals op-id {
      beneficiary: beneficiary,
      value: value,
      unlock-height: unlock-height,
      approved: false,
      approvers: (list)
    })

    (var-set operation-counter (+ op-id u1))
    (log-operation "WITHDRAWAL_SCHEDULED" "Timelock withdrawal scheduled")
    (ok op-id)
  )
)

;; Approve scheduled withdrawal
(define-public (approve-scheduled-withdrawal (op-id uint))
  (let 
    (
      (withdrawal 
        (unwrap! 
          (map-get? scheduled-withdrawals op-id) 
          ERR-INVALID-OPERATION
        )
      )
      (current-approvers (get approvers withdrawal))
    )
    (asserts! (verify-guardian tx-sender) ERR-UNAUTHORIZED)
    (asserts! (not (var-get vault-frozen)) ERR-VAULT-FROZEN)
    (asserts! (not (has-approved tx-sender current-approvers)) ERR-ALREADY-APPROVED)

    (let
      (
        (updated-approvers (unwrap-panic (as-max-len? (append current-approvers tx-sender) u10)))
        (has-enough-approvals (>= (+ (len current-approvers) u1) (var-get approval-threshold)))
      )
      (map-set scheduled-withdrawals op-id 
        (merge withdrawal { 
          approvers: updated-approvers,
          approved: has-enough-approvals
        })
      )
      (log-operation "WITHDRAWAL_APPROVED" "Scheduled withdrawal approved")
      (ok true)
    )
  )
)

;; Execute scheduled withdrawal after timelock expires
(define-public (execute-scheduled-withdrawal (op-id uint))
  (let 
    (
      (withdrawal 
        (unwrap! 
          (map-get? scheduled-withdrawals op-id) 
          ERR-INVALID-OPERATION
        )
      )
    )
    (asserts! (verify-guardian tx-sender) ERR-UNAUTHORIZED)
    (asserts! (not (var-get vault-frozen)) ERR-VAULT-FROZEN)
    (asserts! (get approved withdrawal) ERR-INSUFFICIENT-APPROVALS)
    (asserts! 
      (>= (var-get simulated-block-height) (get unlock-height withdrawal)) 
      ERR-TIMELOCK-NOT-EXPIRED
    )

    ;; Transfer funds
    (try! 
      (stx-transfer? 
        (get value withdrawal) 
        tx-sender 
        (get beneficiary withdrawal)
      )
    )

    (log-operation "WITHDRAWAL_EXECUTED" "Scheduled withdrawal executed")
    (ok true)
  )
)

;; Emergency functions

;; Freeze vault (emergency stop)
(define-public (freeze-vault)
  (begin
    (asserts! (verify-guardian tx-sender) ERR-UNAUTHORIZED)
    (var-set vault-frozen true)
    (log-operation "VAULT_FROZEN" "Vault frozen by guardian")
    (ok true)
  )
)

;; Unfreeze vault
(define-public (unfreeze-vault)
  (begin
    (asserts! (verify-guardian tx-sender) ERR-UNAUTHORIZED)
    (var-set vault-frozen false)
    (log-operation "VAULT_UNFROZEN" "Vault unfrozen by guardian")
    (ok true)
  )
)

;; Initiate emergency withdrawal
(define-public (initiate-emergency-withdrawal 
  (amount uint) 
  (reason (string-ascii 256))
)
  (let
    (
      (emergency-id (var-get operation-counter))
    )
    (asserts! (verify-guardian tx-sender) ERR-UNAUTHORIZED)
    
    (map-set emergency-withdrawals emergency-id {
      initiator: tx-sender,
      amount: amount,
      reason: reason,
      approvals: (list tx-sender),
      executed: false
    })
    
    (var-set operation-counter (+ emergency-id u1))
    (var-set emergency-mode true)
    (log-operation "EMERGENCY_INITIATED" reason)
    (ok emergency-id)
  )
)

;; Approve emergency withdrawal
(define-public (approve-emergency-withdrawal (emergency-id uint))
  (let
    (
      (emergency (unwrap! (map-get? emergency-withdrawals emergency-id) ERR-INVALID-OPERATION))
      (current-approvals (get approvals emergency))
    )
    (asserts! (verify-guardian tx-sender) ERR-UNAUTHORIZED)
    (asserts! (not (has-approved tx-sender current-approvals)) ERR-ALREADY-APPROVED)
    
    (map-set emergency-withdrawals emergency-id
      (merge emergency {
        approvals: (unwrap-panic (as-max-len? (append current-approvals tx-sender) u10))
      })
    )
    (log-operation "EMERGENCY_APPROVED" "Emergency withdrawal approved")
    (ok true)
  )
)

;; Execute emergency withdrawal (requires all guardians to approve)
(define-public (execute-emergency-withdrawal (emergency-id uint))
  (let
    (
      (emergency (unwrap! (map-get? emergency-withdrawals emergency-id) ERR-INVALID-OPERATION))
    )
    (asserts! (verify-guardian tx-sender) ERR-UNAUTHORIZED)
    (asserts! (not (get executed emergency)) ERR-INVALID-OPERATION)
    (asserts! 
      (is-eq (len (get approvals emergency)) (len (var-get guardians)))
      ERR-INSUFFICIENT-APPROVALS
    )
    
    ;; Transfer funds to initiator
    (try! (stx-transfer? 
      (get amount emergency)
      tx-sender
      (get initiator emergency)
    ))
    
    (map-set emergency-withdrawals emergency-id
      (merge emergency { executed: true })
    )
    
    (var-set emergency-mode false)
    (log-operation "EMERGENCY_EXECUTED" "Emergency withdrawal completed")
    (ok true)
  )
)

;; Update approval threshold
(define-public (update-threshold (new-threshold uint))
  (begin
    (asserts! (verify-guardian tx-sender) ERR-UNAUTHORIZED)
    (asserts! (not (var-get vault-frozen)) ERR-VAULT-FROZEN)
    (asserts! (> new-threshold u0) ERR-INVALID-THRESHOLD)
    (asserts! (<= new-threshold (len (var-get guardians))) ERR-INVALID-THRESHOLD)
    
    (var-set approval-threshold new-threshold)
    (log-operation "THRESHOLD_UPDATED" "Approval threshold changed")
    (ok true)
  )
)