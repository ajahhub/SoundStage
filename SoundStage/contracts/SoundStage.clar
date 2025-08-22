;; SoundStage
;; A decentralized music label platform with track-based releases and fan community approval

;; Constants (music industry themed)
(define-constant LABEL_EXECUTIVE tx-sender)
(define-constant MIN_FAN_SUPPORT u400)
(define-constant AUDITION_PERIOD u1200) ;; ~12.5 days in blocks
(define-constant FAN_APPROVAL u680) ;; 68.0% represented as 680/1000
(define-constant MAX_ALBUM_BUDGET u900000000)
(define-constant MIN_TITLE_LENGTH u8)
(define-constant MIN_DESCRIPTION_LENGTH u20)

;; Error codes (music industry semantics)
(define-constant ERR_ARTIST_ONLY (err u800))
(define-constant ERR_INVALID_ALBUM (err u801))
(define-constant ERR_DUPLICATE_SUPPORT (err u802))
(define-constant ERR_INSUFFICIENT_SUPPORT (err u803))
(define-constant ERR_AUDITION_CLOSED (err u804))
(define-constant ERR_TRACK_INVALID (err u805))
(define-constant ERR_ALBUM_NOT_SIGNED (err u806))
(define-constant ERR_INVALID_BUDGET (err u807))
(define-constant ERR_INVALID_TRACK_COUNT (err u808))
(define-constant ERR_INVALID_TITLE (err u809))
(define-constant ERR_INVALID_DESCRIPTION (err u810))

;; Data Maps and Variables
(define-map AlbumContracts
    { album-id: uint }
    {
        artist: principal,
        album-title: (string-ascii 100),
        genre-description: (string-ascii 500),
        total-advance: uint,
        track-count: uint,
        current-track: uint,
        audition-burn-block: uint,
        audition-deadline: uint,
        status: (string-ascii 20),
        total-liked: uint,
        total-disliked: uint,
        total-fan-weight: uint
    }
)

(define-map TrackReleases
    { album-id: uint, track-id: uint }
    {
        track-budget: uint,
        track-concept: (string-ascii 200),
        status: (string-ascii 20),
        audio-link: (optional (string-ascii 200))
    }
)

(define-map FanSupport
    { album-id: uint, fan: principal }
    {
        support-amount: uint,
        likes-album: bool,
        committed-amount: uint
    }
)

(define-map FanAccounts
    { fan: principal }
    { total-committed: uint }
)

(define-data-var album-counter uint u0)

;; Helper function to get current burn block height
(define-private (current-height)
    burn-block-height
)

;; Private functions
(define-private (is-label-executive)
    (is-eq tx-sender LABEL_EXECUTIVE)
)

(define-private (voting-weight-from-support (support-amount uint))
    ;; Direct-proportional voting weight (can evolve later)
    support-amount
)

(define-private (is-valid-album-id (album-id uint))
    (and (> album-id u0) (<= album-id (var-get album-counter)))
)

(define-private (is-valid-track-id (track-id uint) (track-count uint))
    (< track-id track-count)
)

(define-private (is-valid-budget (amount uint))
    (and (> amount u0) (<= amount MAX_ALBUM_BUDGET))
)

(define-private (valid-title (title (string-ascii 100)))
    (>= (len title) MIN_TITLE_LENGTH)
)

(define-private (valid-description (description (string-ascii 500)))
    (>= (len description) MIN_DESCRIPTION_LENGTH)
)

(define-private (validate-preference (likes bool))
    (if likes true false)
)

(define-private (accumulate-fans (likes bool) (weight uint) (album-snapshot (tuple (total-liked uint) (total-disliked uint) (total-fan-weight uint))))
    (let (
        (safe-preference (validate-preference likes))
        (liked (get total-liked album-snapshot))
        (disliked (get total-disliked album-snapshot))
        (total-weight (get total-fan-weight album-snapshot))
    )
        {
            total-liked: (if safe-preference (+ liked weight) liked),
            total-disliked: (if safe-preference disliked (+ disliked weight)),
            total-fan-weight: (+ total-weight weight)
        }
    )
)

(define-private (merge-album-tallies (album {
        artist: principal,
        album-title: (string-ascii 100),
        genre-description: (string-ascii 500),
        total-advance: uint,
        track-count: uint,
        current-track: uint,
        audition-burn-block: uint,
        audition-deadline: uint,
        status: (string-ascii 20),
        total-liked: uint,
        total-disliked: uint,
        total-fan-weight: uint
    })
    (updates {
        total-liked: uint,
        total-disliked: uint,
        total-fan-weight: uint
    }))
    (merge album
        {
            total-liked: (get total-liked updates),
            total-disliked: (get total-disliked updates),
            total-fan-weight: (get total-fan-weight updates)
        }
    )
)

;; Public entrypoints

(define-public (submit-album-demo (album-title (string-ascii 100))
                                  (genre-description (string-ascii 500))
                                  (total-advance uint)
                                  (track-count uint))
    (begin
        (asserts! (valid-title album-title) ERR_INVALID_TITLE)
        (asserts! (valid-description genre-description) ERR_INVALID_DESCRIPTION)
        (asserts! (is-valid-budget total-advance) ERR_INVALID_BUDGET)
        (asserts! (and (> track-count u0) (<= track-count u12)) ERR_INVALID_TRACK_COUNT)

        (let (
              (new-id (+ (var-get album-counter) u1))
              (height (current-height))
        )
            (map-set AlbumContracts
                { album-id: new-id }
                {
                    artist: tx-sender,
                    album-title: album-title,
                    genre-description: genre-description,
                    total-advance: total-advance,
                    track-count: track-count,
                    current-track: u0,
                    audition-burn-block: height,
                    audition-deadline: (+ height AUDITION_PERIOD),
                    status: "AUDITIONING",
                    total-liked: u0,
                    total-disliked: u0,
                    total-fan-weight: u0
                }
            )
            (var-set album-counter new-id)
            (ok new-id)
        )
    )
)

(define-public (compose-track (album-id uint)
                              (track-id uint)
                              (track-budget uint)
                              (track-concept (string-ascii 200)))
    (begin
        (asserts! (>= (len track-concept) MIN_DESCRIPTION_LENGTH) ERR_INVALID_DESCRIPTION)
        (let ((album (unwrap! (map-get? AlbumContracts {album-id: album-id}) ERR_INVALID_ALBUM)))
            (asserts! (is-valid-album-id album-id) ERR_INVALID_ALBUM)
            (asserts! (is-valid-budget track-budget) ERR_INVALID_BUDGET)
            (asserts! (is-valid-track-id track-id (get track-count album)) ERR_TRACK_INVALID)
            (asserts! (is-eq (get artist album) tx-sender) ERR_ARTIST_ONLY)

            (map-set TrackReleases
                { album-id: album-id, track-id: track-id }
                {
                    track-budget: track-budget,
                    track-concept: track-concept,
                    status: "WRITING",
                    audio-link: none
                }
            )
            (ok true)
        )
    )
)

(define-public (cast-fan-vote (album-id uint) (like bool) (support-amount uint))
    (let (
        (album (unwrap! (map-get? AlbumContracts {album-id: album-id}) ERR_INVALID_ALBUM))
        (height (current-height))
        (weight (voting-weight-from-support support-amount))
        (preference (validate-preference like))
    )
        (asserts! (is-valid-album-id album-id) ERR_INVALID_ALBUM)
        (asserts! (>= support-amount MIN_FAN_SUPPORT) ERR_INSUFFICIENT_SUPPORT)
        (asserts! (<= height (get audition-deadline album)) ERR_AUDITION_CLOSED)
        (asserts! (is-none (map-get? FanSupport {album-id: album-id, fan: tx-sender})) ERR_DUPLICATE_SUPPORT)

        (try! (stx-transfer? support-amount tx-sender (as-contract tx-sender)))

        (map-set FanSupport
            {album-id: album-id, fan: tx-sender}
            {
                support-amount: support-amount,
                likes-album: preference,
                committed-amount: support-amount
            }
        )

        (let (
            (tallies (accumulate-fans
                preference
                weight
                {
                    total-liked: (get total-liked album),
                    total-disliked: (get total-disliked album),
                    total-fan-weight: (get total-fan-weight album)
                }
            ))
        )
            (map-set AlbumContracts
                {album-id: album-id}
                (merge-album-tallies album tallies)
            )
            (ok true)
        )
    )
)

(define-public (upload-track-audio (album-id uint) (track-id uint) (audio (string-ascii 200)))
    (let (
        (album (unwrap! (map-get? AlbumContracts {album-id: album-id}) ERR_INVALID_ALBUM))
        (track (unwrap! (map-get? TrackReleases {album-id: album-id, track-id: track-id}) ERR_TRACK_INVALID))
    )
        (asserts! (is-valid-album-id album-id) ERR_INVALID_ALBUM)
        (asserts! (is-valid-track-id track-id (get track-count album)) ERR_TRACK_INVALID)
        (asserts! (is-eq (get artist album) tx-sender) ERR_ARTIST_ONLY)
        (asserts! (is-eq track-id (get current-track album)) ERR_TRACK_INVALID)

        (map-set TrackReleases
            {album-id: album-id, track-id: track-id}
            (merge track
                {
                    status: "MASTERING",
                    audio-link: (some audio)
                }
            )
        )
        (ok true)
    )
)

(define-public (release-track-payment (album-id uint) (track-id uint))
    (let (
        (album (unwrap! (map-get? AlbumContracts {album-id: album-id}) ERR_INVALID_ALBUM))
        (track (unwrap! (map-get? TrackReleases {album-id: album-id, track-id: track-id}) ERR_TRACK_INVALID))
    )
        (asserts! (is-valid-album-id album-id) ERR_INVALID_ALBUM)
        (asserts! (is-valid-track-id track-id (get track-count album)) ERR_TRACK_INVALID)
        (asserts! (is-label-executive) ERR_ARTIST_ONLY)

        (try! (as-contract (stx-transfer? (get track-budget track) tx-sender (get artist album))))

        (map-set TrackReleases
            {album-id: album-id, track-id: track-id}
            (merge track {status: "RELEASED"})
        )

        (map-set AlbumContracts
            {album-id: album-id}
            (merge album
                {
                    current-track: (+ track-id u1),
                    status: (if (>= (+ track-id u1) (get track-count album))
                        "PLATINUM"
                        "RECORDING"
                    )
                }
            )
        )
        (ok true)
    )
)

;; Read-only view functions
(define-read-only (get-album (album-id uint))
    (map-get? AlbumContracts {album-id: album-id})
)

(define-read-only (get-track (album-id uint) (track-id uint))
    (map-get? TrackReleases {album-id: album-id, track-id: track-id})
)

(define-read-only (get-fan-support (album-id uint) (fan principal))
    (map-get? FanSupport {album-id: album-id, fan: fan})
)

(define-read-only (get-signing-decision (album-id uint))
    (let ((album (unwrap! (map-get? AlbumContracts {album-id: album-id}) ERR_INVALID_ALBUM))
          (height (current-height)))
        (asserts! (is-valid-album-id album-id) ERR_INVALID_ALBUM)
        (if (>= height (get audition-deadline album))
            (let (
                (total-weight (get total-fan-weight album))
                (liked (get total-liked album))
            )
                (if (and
                    (> total-weight u0)
                    (>= (* liked u1000) (* total-weight FAN_APPROVAL))
                )
                    (ok "SIGNED")
                    (ok "DROPPED")
                )
            )
            (ok "AUDITION_ACTIVE")
        )
    )
)

(define-read-only (get-album-counter)
    (var-get album-counter)
)

(define-read-only (get-fan-account (fan principal))
    (default-to { total-committed: u0 } (map-get? FanAccounts { fan: fan }))
)