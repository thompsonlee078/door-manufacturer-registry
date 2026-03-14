;; title: door_manufacturer_registry
;; version: 1.0.0
;; summary: Smart contract for Door Manufacturer Registry

;; Error codes
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

;; Data structures
(define-map manufacturers
  { id: uint }
  {
    name: (string-ascii 100),
    address: (string-ascii 200),
    license-number: (string-ascii 50),
    certification-level: uint,
    registered-at: uint,
    is-active: bool,
    contact: (string-ascii 100)
  }
)

(define-map manufacturer-doors
  { manufacturer-id: uint, door-model: (string-ascii 50) }
  {
    material: (string-ascii 30),
    price: uint,
    stock: uint,
    rating: uint,
    last-updated: uint
  }
)

(define-data-var manufacturer-counter uint u0)
(define-data-var contract-owner principal tx-sender)

;; Register new door manufacturer
(define-public (register-manufacturer
  (name (string-ascii 100))
  (address (string-ascii 200))
  (license-number (string-ascii 50))
  (contact (string-ascii 100))
)
  (let
    ((new-id (+ (var-get manufacturer-counter) u1)))
    (map-set manufacturers
      { id: new-id }
      {
        name: name,
        address: address,
        license-number: license-number,
        certification-level: u1,
        registered-at: burn-block-height,
        is-active: true,
        contact: contact
      }
    )
    (var-set manufacturer-counter new-id)
    (ok new-id)
  )
)

;; Add door model to manufacturer inventory
(define-public (add-door-model
  (manufacturer-id uint)
  (door-model (string-ascii 50))
  (material (string-ascii 30))
  (price uint)
  (stock uint)
)
  (let
    ((manufacturer (map-get? manufacturers { id: manufacturer-id })))
    (if (is-some manufacturer)
      (begin
        (map-set manufacturer-doors
          { manufacturer-id: manufacturer-id, door-model: door-model }
          {
            material: material,
            price: price,
            stock: stock,
            rating: u0,
            last-updated: burn-block-height
          }
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

;; Update door model price and stock
(define-public (update-door-inventory
  (manufacturer-id uint)
  (door-model (string-ascii 50))
  (new-price uint)
  (new-stock uint)
)
  (let
    ((door (map-get? manufacturer-doors { manufacturer-id: manufacturer-id, door-model: door-model })))
    (if (is-some door)
      (begin
        (map-set manufacturer-doors
          { manufacturer-id: manufacturer-id, door-model: door-model }
          {
            material: (get material (unwrap! door (err ERR-NOT-FOUND))),
            price: new-price,
            stock: new-stock,
            rating: (get rating (unwrap! door (err ERR-NOT-FOUND))),
            last-updated: burn-block-height
          }
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

;; Update manufacturer certification level
(define-public (update-certification
  (manufacturer-id uint)
  (new-level uint)
)
  (if (not (is-eq tx-sender (var-get contract-owner)))
    (err ERR-UNAUTHORIZED)
    (let
      ((manufacturer (map-get? manufacturers { id: manufacturer-id })))
      (if (is-some manufacturer)
        (begin
          (map-set manufacturers
            { id: manufacturer-id }
            (merge (unwrap! manufacturer (err ERR-NOT-FOUND)) { certification-level: new-level })
          )
          (ok true)
        )
        (err ERR-NOT-FOUND)
      )
    )
  )
)

;; Deactivate manufacturer
(define-public (deactivate-manufacturer (manufacturer-id uint))
  (if (not (is-eq tx-sender (var-get contract-owner)))
    (err ERR-UNAUTHORIZED)
    (let
      ((manufacturer (map-get? manufacturers { id: manufacturer-id })))
      (if (is-some manufacturer)
        (begin
          (map-set manufacturers
            { id: manufacturer-id }
            (merge (unwrap! manufacturer (err ERR-NOT-FOUND)) { is-active: false })
          )
          (ok true)
        )
        (err ERR-NOT-FOUND)
      )
    )
  )
)

;; Get manufacturer details (read-only)
(define-read-only (get-manufacturer (manufacturer-id uint))
  (map-get? manufacturers { id: manufacturer-id })
)

;; Get door model details (read-only)
(define-read-only (get-door-model
  (manufacturer-id uint)
  (door-model (string-ascii 50))
)
  (map-get? manufacturer-doors { manufacturer-id: manufacturer-id, door-model: door-model })
)

;; Get total registered manufacturers count (read-only)
(define-read-only (get-total-manufacturers)
  (ok (var-get manufacturer-counter))
)
