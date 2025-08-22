# SoundStage 🎵

A decentralized music label platform built on Stacks blockchain that enables artists to submit albums for fan approval and community-driven record deals.

## Overview

SoundStage revolutionizes the music industry by creating a transparent, community-driven platform where:
- Artists submit album demos for consideration
- Fans vote on albums using STX tokens
- Community approval determines which albums get signed
- Artists receive track-by-track payments as they complete their work
- Fan support directly influences record deal decisions

## Key Features

### For Artists
- **Demo Submission**: Submit album concepts with budget proposals
- **Track-by-Track Development**: Create and upload individual tracks
- **Progressive Payments**: Receive payment upon track completion and approval
- **Community Feedback**: Get direct fan engagement and support

### For Fans
- **Democratic Voting**: Use STX tokens to vote on album submissions
- **Investment Opportunity**: Support artists with real monetary backing
- **Early Access**: Participate in the artist discovery process
- **Weighted Influence**: Voting power scales with financial support

### For Label Executives
- **Community-Driven Decisions**: Let fan approval guide signing decisions
- **Risk Mitigation**: Pre-validated market demand before investment
- **Transparent Process**: All transactions and votes on-chain

## Contract Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `MIN_FAN_SUPPORT` | 400 STX | Minimum STX required to vote |
| `AUDITION_PERIOD` | 1,200 blocks | ~12.5 days for fan voting |
| `FAN_APPROVAL` | 68% | Required approval rate for signing |
| `MAX_ALBUM_BUDGET` | 900 STX | Maximum budget per album |
| `MIN_TITLE_LENGTH` | 8 chars | Minimum album title length |
| `MIN_DESCRIPTION_LENGTH` | 20 chars | Minimum description length |

## Core Functions

### Artist Functions

#### `submit-album-demo`
Submit an album for community consideration.

```clarity
(submit-album-demo 
    "My Amazing Album"           ;; album-title
    "A revolutionary pop album"  ;; genre-description  
    500000000                   ;; total-advance (5 STX in microSTX)
    10)                         ;; track-count
```

**Parameters:**
- `album-title`: Album name (8-100 characters)
- `genre-description`: Album description (20-500 characters)
- `total-advance`: Requested budget in microSTX
- `track-count`: Number of tracks (1-12)

#### `compose-track`
Create a track concept for an approved album.

```clarity
(compose-track 
    1                           ;; album-id
    0                          ;; track-id
    50000000                   ;; track-budget (0.5 STX)
    "An uplifting opening track about hope")  ;; track-concept
```

#### `upload-track-audio`
Upload completed audio for a track.

```clarity
(upload-track-audio 
    1                          ;; album-id
    0                         ;; track-id
    "https://ipfs.io/track1") ;; audio-link
```

### Fan Functions

#### `cast-fan-vote`
Vote on an album demo with STX backing.

```clarity
(cast-fan-vote 
    1                  ;; album-id
    true              ;; like (true for support, false for reject)
    500000000)        ;; support-amount (5 STX in microSTX)
```

**Requirements:**
- Minimum 4 STX support
- Voting must occur within audition period
- One vote per fan per album
- STX tokens are transferred to contract

### Label Executive Functions

#### `release-track-payment`
Release payment to artist upon track completion.

```clarity
(release-track-payment 
    1  ;; album-id
    0) ;; track-id
```

**Only callable by label executive**

## Album Lifecycle

### 1. Demo Submission
- Artist submits album concept with budget request
- Album enters "AUDITIONING" status
- 12.5-day voting period begins

### 2. Fan Voting Period
- Fans can vote with STX backing
- Votes are weighted by support amount
- Requires minimum 4 STX to vote
- Each fan can only vote once per album

### 3. Signing Decision
After audition period ends:
- **SIGNED**: If ≥68% approval with fan support
- **DROPPED**: If <68% approval or insufficient support

### 4. Production Phase (Signed Albums)
- Album status changes to "RECORDING"
- Artist creates tracks sequentially
- Each track goes through: WRITING → MASTERING → RELEASED
- Payment released per completed track

### 5. Completion
- Album status becomes "PLATINUM" when all tracks are released
- Artist receives full budget allocation

## Data Structures

### Album Contract
```clarity
{
    artist: principal,
    album-title: (string-ascii 100),
    genre-description: (string-ascii 500),
    total-advance: uint,
    track-count: uint,
    current-track: uint,
    audition-burn-block: uint,
    audition-deadline: uint,
    status: (string-ascii 20),  ;; "AUDITIONING", "RECORDING", "PLATINUM"
    total-liked: uint,
    total-disliked: uint,
    total-fan-weight: uint
}
```

### Track Release
```clarity
{
    track-budget: uint,
    track-concept: (string-ascii 200),
    status: (string-ascii 20),  ;; "WRITING", "MASTERING", "RELEASED"
    audio-link: (optional (string-ascii 200))
}
```

### Fan Support
```clarity
{
    support-amount: uint,
    likes-album: bool,
    committed-amount: uint
}
```

## Read-Only Functions

### `get-album`
Retrieve album details by ID.

### `get-track`
Get track information by album and track ID.

### `get-fan-support`
Check fan's support for a specific album.

### `get-signing-decision`
Check if album should be signed based on fan votes.
- Returns: "AUDITION_ACTIVE", "SIGNED", or "DROPPED"

### `get-album-counter`
Get total number of albums submitted.

## Error Codes

| Error | Code | Description |
|-------|------|-------------|
| `ERR_ARTIST_ONLY` | u800 | Action restricted to artist |
| `ERR_INVALID_ALBUM` | u801 | Album doesn't exist |
| `ERR_DUPLICATE_SUPPORT` | u802 | Fan already voted |
| `ERR_INSUFFICIENT_SUPPORT` | u803 | Below minimum STX requirement |
| `ERR_AUDITION_CLOSED` | u804 | Voting period ended |
| `ERR_TRACK_INVALID` | u805 | Invalid track ID |
| `ERR_ALBUM_NOT_SIGNED` | u806 | Album not approved |
| `ERR_INVALID_BUDGET` | u807 | Budget outside limits |
| `ERR_INVALID_TRACK_COUNT` | u808 | Invalid number of tracks |
| `ERR_INVALID_TITLE` | u809 | Title too short |
| `ERR_INVALID_DESCRIPTION` | u810 | Description too short |

## Example Usage Workflow

1. **Artist submits demo**:
```clarity
(submit-album-demo "Summer Vibes" "Chill electronic music for summer" 600000000 8)
;; Returns album-id: u1
```

2. **Fans vote during audition**:
```clarity
(cast-fan-vote u1 true 500000000)  ;; Fan supports with 5 STX
(cast-fan-vote u1 true 400000000)  ;; Another fan supports with 4 STX
```

3. **Check signing decision**:
```clarity
(get-signing-decision u1)  ;; Returns "SIGNED" if >68% approval
```

4. **Artist creates tracks**:
```clarity
(compose-track u1 u0 75000000 "Opening track with dreamy synths")
(upload-track-audio u1 u0 "https://ipfs.io/QmABC123")
```

5. **Label releases payment**:
```clarity
(release-track-payment u1 u0)  ;; Artist receives 0.75 STX
```

## Security Features

- **Access Control**: Functions restricted by role (artist, fan, executive)
- **One Vote Per Fan**: Prevents vote manipulation
- **Time-locked Voting**: Fixed audition period prevents rushed decisions
- **Budget Limits**: Prevents excessive funding requests
- **Sequential Track Release**: Ensures progressive work completion
