;; title: meal-planner
;; version: 1.0.0
;; summary: School nutrition meal planning platform
;; description: Manages menu development, nutritional analysis, compliance verification, and cost management for school nutrition programs

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-not-compliant (err u102))
(define-constant err-over-budget (err u103))

(define-data-var menu-nonce uint u0)

(define-map menus
  { menu-id: uint }
  {
    school: principal,
    menu-name: (string-ascii 100),
    week-start: uint,
    total-cost: uint,
    compliance-verified: bool,
    approved: bool
  }
)

(define-map meal-items
  { menu-id: uint, item-index: uint }
  {
    item-name: (string-ascii 50),
    calories: uint,
    protein: uint,
    cost-per-serving: uint
  }
)

(define-map nutrition-targets
  { school: principal }
  {
    min-calories: uint,
    min-protein: uint,
    max-cost-per-meal: uint
  }
)

(define-map compliance-reports
  { menu-id: uint }
  {
    verified-by: principal,
    verification-date: uint,
    notes: (string-ascii 200)
  }
)

(define-public (set-nutrition-targets (school principal) (min-cal uint) (min-prot uint) (max-cost uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set nutrition-targets
      { school: school }
      {
        min-calories: min-cal,
        min-protein: min-prot,
        max-cost-per-meal: max-cost
      }
    )
    (ok true)
  )
)

(define-public (create-menu (school principal) (menu-name (string-ascii 100)) (week-start uint))
  (let
    (
      (menu-id (+ (var-get menu-nonce) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set menus
      { menu-id: menu-id }
      {
        school: school,
        menu-name: menu-name,
        week-start: week-start,
        total-cost: u0,
        compliance-verified: false,
        approved: false
      }
    )
    (var-set menu-nonce menu-id)
    (ok menu-id)
  )
)

(define-public (add-meal-item (menu-id uint) (item-index uint) (item-name (string-ascii 50)) (calories uint) (protein uint) (cost uint))
  (let
    (
      (menu (unwrap! (map-get? menus { menu-id: menu-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set meal-items
      { menu-id: menu-id, item-index: item-index }
      {
        item-name: item-name,
        calories: calories,
        protein: protein,
        cost-per-serving: cost
      }
    )
    (map-set menus
      { menu-id: menu-id }
      (merge menu { total-cost: (+ (get total-cost menu) cost) })
    )
    (ok true)
  )
)

(define-public (verify-compliance (menu-id uint) (notes (string-ascii 200)))
  (let
    (
      (menu (unwrap! (map-get? menus { menu-id: menu-id }) err-not-found))
      (targets (unwrap! (map-get? nutrition-targets { school: (get school menu) }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set compliance-reports
      { menu-id: menu-id }
      {
        verified-by: tx-sender,
        verification-date: stacks-block-height,
        notes: notes
      }
    )
    (map-set menus
      { menu-id: menu-id }
      (merge menu { compliance-verified: true })
    )
    (ok true)
  )
)

(define-public (approve-menu (menu-id uint))
  (let
    (
      (menu (unwrap! (map-get? menus { menu-id: menu-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get compliance-verified menu) err-not-compliant)
    (map-set menus
      { menu-id: menu-id }
      (merge menu { approved: true })
    )
    (ok true)
  )
)

(define-read-only (get-menu (menu-id uint))
  (ok (map-get? menus { menu-id: menu-id }))
)

(define-read-only (get-meal-item (menu-id uint) (item-index uint))
  (ok (map-get? meal-items { menu-id: menu-id, item-index: item-index }))
)

(define-read-only (get-nutrition-targets (school principal))
  (ok (map-get? nutrition-targets { school: school }))
)

(define-read-only (get-compliance-report (menu-id uint))
  (ok (map-get? compliance-reports { menu-id: menu-id }))
)
