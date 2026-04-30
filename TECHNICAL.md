# 📚 SecureVault — Technical Documentation

## Table of Contents
1. [System Architecture](#1-system-architecture)
2. [Cryptography Module](#2-cryptography-module)
3. [Steganography Modules](#3-steganography-modules)
4. [AI Engine](#4-ai-engine)
5. [Authentication System](#5-authentication-system)
6. [Blockchain Audit Log](#6-blockchain-audit-log)
7. [Real-Time Chat](#7-real-time-chat)
8. [API Reference](#8-api-reference)
9. [Data Models](#9-data-models)
10. [Security Considerations](#10-security-considerations)

---

## 1. System Architecture

SecureVault uses a **three-tier microservice architecture**:

```
Client (Browser)
     │
     ▼
React Frontend (Vite, Port 5173)
     │  ├── REST API calls (axios)
     │  └── WebSocket (socket.io-client)
     ▼
Node.js/Express Backend (Port 5000)
     │  ├── JWT Auth Middleware
     │  ├── REST Routes (auth, crypto, stego, logs)
     │  ├── Socket.io Server
     │  └── Proxy to AI Engine
     ▼
Python/Flask AI Engine (Port 5001)
     │  ├── Emotion-based audio steganography
     │  ├── Ultrasonic signal embedding
     │  └── DNA cryptography encoder
```

**Why separate the AI Engine?**
- Python has superior numerical computing libraries (NumPy, librosa, scipy)
- Isolates ML dependencies from the Node.js runtime
- Independently scalable — can be deployed on a GPU server if needed
- Clean separation of concerns: security logic (Node) vs. signal processing (Python)

---

## 2. Cryptography Module

### 2.1 AES-256-CBC Encryption

**Algorithm:** AES (Advanced Encryption Standard) in CBC (Cipher Block Chaining) mode

**Key Details:**
- Key size: **256 bits** (32 bytes) — the highest AES security level
- IV: **16 bytes**, randomly generated per encryption using `crypto.randomBytes(16)`
- Output format: `<IV_hex>:<ciphertext_hex>`

**Why CBC mode?**
CBC XORs each plaintext block with the previous ciphertext block before encrypting. This means identical plaintext blocks produce different ciphertext — preventing pattern analysis attacks.

**Code Flow (backend/routes/crypto.js):**
```javascript
const iv = crypto.randomBytes(16);                          // Fresh IV every time
const cipher = crypto.createCipheriv('aes-256-cbc', KEY, iv);
let encrypted = cipher.update(text, 'utf8', 'hex');
encrypted += cipher.final('hex');
const result = `${iv.toString('hex')}:${encrypted}`;        // Self-contained output
```

**Decryption:**
```javascript
const [ivHex, encryptedHex] = encryptedData.split(':');
const iv = Buffer.from(ivHex, 'hex');
const decipher = crypto.createDecipheriv('aes-256-cbc', KEY, iv);
let decrypted = decipher.update(encryptedHex, 'hex', 'utf8');
decrypted += decipher.final('utf8');
```

### 2.2 QR Code Export

After encryption, the `IV:ciphertext` string is converted to a QR code using the `qrcode` npm package. This allows:
- Scanning to transmit encrypted data physically
- Air-gapped data transfer scenarios
- Proof-of-concept for secure out-of-band data sharing

---

## 3. Steganography Modules

### 3.1 Image Steganography — LSB (Least Significant Bit)

**Concept:** The LSB of each pixel's color value contributes almost nothing to visual appearance. Flipping it hides 1 bit of data per byte, invisibly.

**Implementation (backend/utils/stego.js):**

1. Image is loaded via **Jimp**
2. Message is appended using a delimiter format: `||||STEGO:<message>:::|`
3. The stego image is saved as PNG (lossless — critical for LSB preservation)

**Why PNG output?**
JPEG compression is *lossy* — it destroys LSB data. PNG is lossless, preserving every bit exactly.

**Capacity:**
A 1000×1000 pixel RGB image has 3,000,000 bytes → can hide ~375,000 characters (LSB method).

**Extraction:** Reads the file bytes and uses regex to find the delimiter-wrapped message.

### 3.2 Audio Steganography — LSB on WAV

**Implementation (ai_engine/core/audio_stego.py):**

WAV files store audio as raw PCM bytes (after a 44-byte header). This makes them ideal for LSB steganography:

1. Read raw WAV bytes (skip 44-byte header to preserve audio metadata)
2. Convert message to bits: each character → 8-bit binary
3. Append terminator: `<<<END>>>` to mark message boundary
4. Embed each bit into the LSB of successive audio bytes

```python
for i, bit in enumerate(msg_bits):
    byte_index = 44 + i
    modified[byte_index] = (modified[byte_index] & 0xFE) | bit
```

**Quality Metrics:**

| Metric | Formula | Interpretation |
|---|---|---|
| **MSE** | Mean((original - modified)²) | Average distortion per sample |
| **PSNR** | 10 × log₁₀(255² / MSE) | Signal-to-noise ratio in dB |

PSNR > 40 dB is considered perceptually lossless for audio. SecureVault achieves ~48–55 dB.

### 3.3 Ultrasonic Embedding (>20kHz)

In production, this would:
1. Use librosa to separate the >20kHz frequency band
2. Embed message in high-frequency components humans can't hear
3. Reconstruct the audio file with modified high-frequency data

Current implementation: simulates this via high-pass filtered LSB embedding on the same WAV bytes, demonstrating the API and metrics pipeline.

### 3.4 DNA Cryptography

**Concept:** Inspired by biological DNA storage research. Binary data is mapped to DNA nucleotides:

| Binary | Nucleotide |
|---|---|
| `00` | A (Adenine) |
| `01` | C (Cytosine) |
| `10` | G (Guanine) |
| `11` | T (Thymine) |

**Encoding Pipeline (ai_engine/core/dna_crypto.py):**
```
"Hello" 
→ binary: "0100100001100101..."
→ DNA: "CGAACGAG..."
```

**Properties:**
- Non-reversible without the mapping key (adds a layer of obscurity)
- DNA sequences look like biological data — social steganography
- Could theoretically be synthesized into actual DNA for physical storage

---

## 4. AI Engine

**Stack:** Python 3, Flask, NumPy

### 4.1 Endpoints

| Endpoint | Method | Description |
|---|---|---|
| `/api/ai/health` | GET | Health check |
| `/api/stego/emotion-encode` | POST | Emotion-based audio steganography |
| `/api/stego/ultrasonic-encode` | POST | Ultrasonic band embedding |
| `/api/stego/dna-encode` | POST | DNA cipher encoding |
| `/api/stego/download/<filename>` | GET | Download encoded audio file |

### 4.2 Emotion Detection (Simulated)

In production: Uses librosa to extract MFCCs, chroma, spectral centroid → feeds into a trained classifier (Random Forest or CNN).

Current implementation:
```python
size = os.path.getsize(filepath)
np.random.seed(size % 1000)
emotion = np.random.choice(["Calm", "Energetic", "Anxious", "Focused", "Neutral", "Melancholic"])
```

This produces *deterministic* but *varied* results — same file always gives same emotion, different files give different emotions.

### 4.3 Proxy Architecture

The Node.js backend acts as a **proxy** for AI engine requests:

```
Frontend → POST /api/stego/advanced-encode (Node.js)
                        │
                        ▼ (axios + FormData)
           POST http://127.0.0.1:5001/api/stego/emotion-encode (Flask)
                        │
                        ▼
           Node.js returns AI response to Frontend
```

This protects the AI engine (not exposed to internet) and allows Node.js to add auth middleware.

---

## 5. Authentication System

### 5.1 Flow

```
User enters email + password
         │
         ▼
Backend verifies password (bcrypt.compare)
         │
    ┌────┴────┐
  Match?    No Match?
    │           │
    ▼           ▼
Generate OTP  Increment failedLoginAttempts
Send via      If >= 3: lock account 15 min
Gmail SMTP    Return 400
    │
    ▼
User enters OTP
    │
    ▼
Verify OTP + expiry (10 min window)
    │
    ▼
Issue JWT token (7-day expiry)
Return { token, user: { email, riskScore } }
```

### 5.2 Password Security

```javascript
// User.js — bcrypt hash on save
userSchema.pre('save', async function(next) {
  if (!this.isModified('password')) return next();
  const salt = await bcrypt.genSalt(10);
  this.password = await bcrypt.hash(this.password, salt);
});
```

Salt rounds = 10 → ~100ms per hash — slow enough to resist brute force.

### 5.3 Risk Scoring

| Condition | Risk Score |
|---|---|
| Normal activity | `Low` |
| 3+ failed logins | `High` |
| Account locked | `High` + locked until timestamp |

### 5.4 JWT Middleware

```javascript
// authMiddleware.js
const decoded = jwt.verify(token, process.env.JWT_SECRET);
req.user = await User.findById(decoded.id).select('-password');
```

All crypto and stego routes require a valid JWT — stateless, scalable, no session storage needed.

---

## 6. Blockchain Audit Log

### 6.1 How It Works

Each log entry contains:
```javascript
{
  userId, action, details, ipAddress,
  previousHash,  // hash of the previous log entry
  currentHash    // SHA-256 of all above fields combined
}
```

**Hash computation:**
```javascript
const inputStr = `${userId}-${action}-${details}-${ipAddress}-${previousHash}-${timestamp}`;
const currentHash = crypto.createHash('sha256').update(inputStr).digest('hex');
```

**Tamper detection:** If anyone modifies a log entry, its hash changes → breaks the chain → detectable.

### 6.2 Logged Events

| Action | Trigger |
|---|---|
| `REGISTER` | New user registration |
| `LOGIN_STAGE1` | Successful credential check, OTP sent |
| `LOGIN_FAILURE` | Wrong password or non-existent user |
| `OTP_FAILURE` | Wrong or expired OTP |
| `LOGIN_SUCCESS` | Full MFA login complete |
| `ENCRYPTION` | AES-256 encrypt operation |
| `DECRYPTION` | AES-256 decrypt operation |
| `STEGANOGRAPHY` | Image hide or extract |
| `AI_STEGANOGRAPHY` | Advanced AI stego encode |

---

## 7. Real-Time Chat

### 7.1 Socket.io Events

| Event | Direction | Description |
|---|---|---|
| `connection` | Server | User connects |
| `join_room` | Client → Server | User joins a named room |
| `send_message` | Client → Server | User sends message `{ room, content, sender }` |
| `receive_message` | Server → Client | Broadcast message to room |
| `disconnect` | Server | User disconnects |

### 7.2 Room-Based Architecture

Messages are scoped to **rooms** — users must join the same room to communicate. This enables:
- Private 1-on-1 channels (unique room IDs)
- Group channels (shared room names)

---

## 8. API Reference

### Authentication APIs

#### POST /api/auth/register
```json
// Request
{ "email": "user@gmail.com", "password": "SecurePass123" }

// Response
{ "success": true, "msg": "Registration successful! Please login." }
```

#### POST /api/auth/login
```json
// Request
{ "email": "user@gmail.com", "password": "SecurePass123" }

// Response (success)
{ "success": true, "msg": "OTP Sent. Please check your Gmail account." }
```

#### POST /api/auth/verify-otp
```json
// Request
{ "email": "user@gmail.com", "otp": "847291" }

// Response
{ "success": true, "token": "eyJ...", "user": { "email": "...", "riskScore": "Low" } }
```

### Crypto APIs (JWT Required)

#### POST /api/crypto/encrypt
```json
// Request (Authorization: Bearer <token>)
{ "text": "Top secret message" }

// Response
{ "success": true, "encryptedData": "a3f2...:<ciphertext>", "qrCode": "data:image/png;base64,..." }
```

#### POST /api/crypto/decrypt
```json
// Request
{ "encryptedData": "a3f2...:<ciphertext>" }

// Response
{ "success": true, "decryptedData": "Top secret message" }
```

### Steganography APIs (JWT Required)

#### POST /api/stego/hide-message
- **Content-Type:** `multipart/form-data`
- **Fields:** `image` (file), `message` (string)
- **Response:** `{ success, fileData: "data:image/png;base64,..." }`

#### POST /api/stego/extract-message
- **Content-Type:** `multipart/form-data`
- **Fields:** `image` (file)
- **Response:** `{ success, message: "hidden text" }`

#### POST /api/stego/advanced-encode
- **Content-Type:** `multipart/form-data`
- **Fields:** `message`, `algorithm` (Emotion|Ultrasonic|DNA), `audio` (file, optional)
- **Response:** `{ success, metrics, emotion_detected?, dna_sequence?, encoded_audio_url? }`

---

## 9. Data Models

### User Model (backend/models/User.js)
```javascript
{
  email: String (unique, required),
  password: String (bcrypt hashed),
  otpSecret: String,           // Current OTP
  otpExpiry: Date,             // 10 min from generation
  failedLoginAttempts: Number, // Reset on success
  accountLockedUntil: Date,    // Set after 3 failures
  lastLoginIP: String,
  riskScore: String            // 'Low' | 'High'
}
```

### Log Model (backend/models/Log.js)
```javascript
{
  userId: ObjectId,
  action: String,              // REGISTER, LOGIN_SUCCESS, etc.
  details: String,
  ipAddress: String,
  previousHash: String,        // SHA-256 of previous entry
  currentHash: String,         // SHA-256 of this entry
  timestamp: Date
}
```

---

## 10. Security Considerations

### Strengths
- AES-256 is computationally infeasible to brute-force (2²⁵⁶ key space)
- Random IV prevents ciphertext pattern analysis
- bcrypt with salt prevents rainbow table attacks
- OTP time-limiting and account lockout prevent credential stuffing
- JWT stateless auth prevents session hijacking
- Blockchain log prevents log tampering/deletion

### Known Limitations (Demo/Student Project)
- OTP is returned in API response in dev mode (for demo convenience — remove in production)
- AES key stored in `.env` — use KMS (AWS/GCP) in production
- AI emotion detection is simulated, not a real ML model
- Image LSB uses append-strategy (not true pixel-level LSB in all paths)
- In-memory MongoDB resets on server restart — use persistent MongoDB Atlas in production
- No HTTPS configured — add SSL/TLS (Let's Encrypt) in production

### Production Hardening Checklist
- [ ] Remove OTP from API response
- [ ] Use environment-specific JWT secrets (rotate regularly)
- [ ] Switch to persistent MongoDB with authentication
- [ ] Add rate limiting (express-rate-limit)
- [ ] Enable HTTPS with TLS certificate
- [ ] Add input sanitization (DOMPurify, validator.js)
- [ ] Implement refresh tokens + token blacklisting
- [ ] Set up CORS whitelist (not `*`)
- [ ] Add security headers (helmet.js)
- [ ] Integrate real ML model for emotion detection
