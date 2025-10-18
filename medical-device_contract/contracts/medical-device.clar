;; title: medical-device
;; version: 1.0.0
;; summary: IP registry smart contract for medical device design and regulatory approval tracking
;; description: This contract manages intellectual property registration for medical devices,
;;              including design documentation, regulatory approvals, and ownership transfers.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-invalid-status (err u105))

;; Regulatory approval status constants
(define-constant status-pending u0)
(define-constant status-approved u1)
(define-constant status-rejected u2)
(define-constant status-expired u3)

;; data vars
(define-data-var device-count uint u0)

;; data maps
;; Main registry for medical devices
(define-map medical-devices
  { device-id: uint }
  {
    owner: principal,
    device-name: (string-ascii 100),
    device-type: (string-ascii 50),
    design-hash: (string-ascii 64),  ;; IPFS or document hash
    registration-date: uint,
    last-updated: uint,
    is-active: bool
  }
)

;; Regulatory approvals tracking
(define-map regulatory-approvals
  { device-id: uint, authority: (string-ascii 20) }
  {
    approval-number: (string-ascii 50),
    status: uint,
    approval-date: uint,
    expiry-date: uint,
    notes: (string-ascii 256)
  }
)

;; Track device ownership history
(define-map ownership-history
  { device-id: uint, transfer-id: uint }
  {
    previous-owner: principal,
    new-owner: principal,
    transfer-date: uint,
    transfer-notes: (string-ascii 256)
  }
)

;; Track transfer count per device
(define-map device-transfer-count
  { device-id: uint }
  { count: uint }
)

;; Authorized updaters (e.g., regulatory consultants)
(define-map authorized-updaters
  { device-id: uint, updater: principal }
  { authorized: bool, granted-date: uint }
)

;; public functions

;; Register a new medical device IP
(define-public (register-device
    (device-name (string-ascii 100))
    (device-type (string-ascii 50))
    (design-hash (string-ascii 64)))
  (let
    (
      (new-device-id (+ (var-get device-count) u1))
    )
    (asserts! (> (len device-name) u0) err-invalid-input)
    (asserts! (> (len device-type) u0) err-invalid-input)
    (asserts! (> (len design-hash) u0) err-invalid-input)

    (map-set medical-devices
      { device-id: new-device-id }
      {
        owner: tx-sender,
        device-name: device-name,
        device-type: device-type,
        design-hash: design-hash,
        registration-date: block-height,
        last-updated: block-height,
        is-active: true
      }
    )

    ;; Initialize transfer count
    (map-set device-transfer-count
      { device-id: new-device-id }
      { count: u0 }
    )

    (var-set device-count new-device-id)
    (ok new-device-id)
  )
)

;; Add or update regulatory approval
(define-public (add-regulatory-approval
    (device-id uint)
    (authority (string-ascii 20))
    (approval-number (string-ascii 50))
    (status-code uint)
    (approval-date uint)
    (expiry-date uint)
    (notes (string-ascii 256)))
  (let
    (
      (device (unwrap! (map-get? medical-devices { device-id: device-id }) err-not-found))
    )
    (asserts! (or
                (is-eq tx-sender (get owner device))
                (default-to false (get authorized (map-get? authorized-updaters { device-id: device-id, updater: tx-sender }))))
              err-unauthorized)
    (asserts! (<= status-code status-expired) err-invalid-status)

    (map-set regulatory-approvals
      { device-id: device-id, authority: authority }
      {
        approval-number: approval-number,
        status: status-code,
        approval-date: approval-date,
        expiry-date: expiry-date,
        notes: notes
      }
    )

    ;; Update last-updated timestamp
    (map-set medical-devices
      { device-id: device-id }
      (merge device { last-updated: block-height })
    )

    (ok true)
  )
)

;; Transfer device ownership
(define-public (transfer-ownership
    (device-id uint)
    (new-owner principal)
    (transfer-notes (string-ascii 256)))
  (let
    (
      (device (unwrap! (map-get? medical-devices { device-id: device-id }) err-not-found))
      (current-count (default-to { count: u0 } (map-get? device-transfer-count { device-id: device-id })))
      (new-transfer-id (+ (get count current-count) u1))
    )
    (asserts! (is-eq tx-sender (get owner device)) err-unauthorized)
    (asserts! (not (is-eq new-owner tx-sender)) err-invalid-input)

    ;; Record ownership history
    (map-set ownership-history
      { device-id: device-id, transfer-id: new-transfer-id }
      {
        previous-owner: tx-sender,
        new-owner: new-owner,
        transfer-date: block-height,
        transfer-notes: transfer-notes
      }
    )

    ;; Update transfer count
    (map-set device-transfer-count
      { device-id: device-id }
      { count: new-transfer-id }
    )

    ;; Transfer ownership
    (map-set medical-devices
      { device-id: device-id }
      (merge device {
        owner: new-owner,
        last-updated: block-height
      })
    )

    (ok true)
  )
)

;; Grant authorization to update device information
(define-public (authorize-updater
    (device-id uint)
    (updater principal))
  (let
    (
      (device (unwrap! (map-get? medical-devices { device-id: device-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner device)) err-unauthorized)

    (map-set authorized-updaters
      { device-id: device-id, updater: updater }
      { authorized: true, granted-date: block-height }
    )

    (ok true)
  )
)

;; Revoke updater authorization
(define-public (revoke-updater
    (device-id uint)
    (updater principal))
  (let
    (
      (device (unwrap! (map-get? medical-devices { device-id: device-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner device)) err-unauthorized)

    (map-set authorized-updaters
      { device-id: device-id, updater: updater }
      { authorized: false, granted-date: block-height }
    )

    (ok true)
  )
)

;; Update device information
(define-public (update-device-info
    (device-id uint)
    (device-name (string-ascii 100))
    (device-type (string-ascii 50))
    (design-hash (string-ascii 64)))
  (let
    (
      (device (unwrap! (map-get? medical-devices { device-id: device-id }) err-not-found))
    )
    (asserts! (or
                (is-eq tx-sender (get owner device))
                (default-to false (get authorized (map-get? authorized-updaters { device-id: device-id, updater: tx-sender }))))
              err-unauthorized)
    (asserts! (> (len device-name) u0) err-invalid-input)
    (asserts! (> (len device-type) u0) err-invalid-input)
    (asserts! (> (len design-hash) u0) err-invalid-input)

    (map-set medical-devices
      { device-id: device-id }
      (merge device {
        device-name: device-name,
        device-type: device-type,
        design-hash: design-hash,
        last-updated: block-height
      })
    )

    (ok true)
  )
)

;; Deactivate a device registration
(define-public (deactivate-device (device-id uint))
  (let
    (
      (device (unwrap! (map-get? medical-devices { device-id: device-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner device)) err-unauthorized)

    (map-set medical-devices
      { device-id: device-id }
      (merge device {
        is-active: false,
        last-updated: block-height
      })
    )

    (ok true)
  )
)

;; Reactivate a device registration
(define-public (reactivate-device (device-id uint))
  (let
    (
      (device (unwrap! (map-get? medical-devices { device-id: device-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner device)) err-unauthorized)

    (map-set medical-devices
      { device-id: device-id }
      (merge device {
        is-active: true,
        last-updated: block-height
      })
    )

    (ok true)
  )
)

;; read only functions

;; Get device information
(define-read-only (get-device (device-id uint))
  (ok (map-get? medical-devices { device-id: device-id }))
)

;; Get regulatory approval for a specific authority
(define-read-only (get-regulatory-approval
    (device-id uint)
    (authority (string-ascii 20)))
  (ok (map-get? regulatory-approvals { device-id: device-id, authority: authority }))
)

;; Get ownership transfer history
(define-read-only (get-transfer-history
    (device-id uint)
    (transfer-id uint))
  (ok (map-get? ownership-history { device-id: device-id, transfer-id: transfer-id }))
)

;; Get total number of transfers for a device
(define-read-only (get-transfer-count (device-id uint))
  (ok (default-to { count: u0 } (map-get? device-transfer-count { device-id: device-id })))
)

;; Check if an updater is authorized
(define-read-only (is-authorized-updater
    (device-id uint)
    (updater principal))
  (ok (default-to false
    (get authorized (map-get? authorized-updaters { device-id: device-id, updater: updater }))))
)

;; Get total device count
(define-read-only (get-device-count)
  (ok (var-get device-count))
)

;; Check if a device is owned by a principal
(define-read-only (is-device-owner (device-id uint) (user principal))
  (match (map-get? medical-devices { device-id: device-id })
    device (ok (is-eq user (get owner device)))
    (ok false)
  )
)

;; Get device owner
(define-read-only (get-device-owner (device-id uint))
  (match (map-get? medical-devices { device-id: device-id })
    device (ok (some (get owner device)))
    (ok none)
  )
)
