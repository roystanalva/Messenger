# SecureChat — UI Wireframe Descriptions

## Brand Identity
- **Name**: SecureChat (placeholder; final name TBD)
- **Primary Color**: `#1A73E8` (trustworthy blue)
- **Secondary**: `#34A853` (secure green, used for success/online states)
- **Background**: `#FAFAFA` (light mode), `#121212` (dark mode)
- **Chat Bubbles**: Sent — `#D2E3FC` (light blue), Received — `#FFFFFF` (white)
- **Typography**: Inter (headings), System UI (body)
- **Radius**: 16px for bubbles, 12px for cards, 8px for buttons

---

## Screen 1: Registration — Phone Entry

```
┌──────────────────────────────────┐
│          SecureChat               │  ← Logo centered, top 20%
│                                  │
│   Welcome to SecureChat          │
│   Enter your phone number to     │
│   get started.                   │
│                                  │
│   ┌──┐ ┌──────────────────────┐  │
│   │🇺🇸│ │  (555) 123-4567     │  │  ← Country code picker + phone input
│   └──┘ └──────────────────────┘  │
│                                  │
│   ┌──────────────────────────────┤
│   │     Send Verification Code   │  ← Primary button, full width
│   └──────────────────────────────┘
│                                  │
│   By continuing, you agree to    │
│   our Terms & Privacy Policy.    │  ← Link
└──────────────────────────────────┘
```

**States**: Input validation on phone number; loading spinner on button press; error state for invalid number.

---

## Screen 2: Registration — OTP Verification

```
┌──────────────────────────────────┐
│   ← Back          SecureChat     │
│                                  │
│   Enter the 6-digit code         │
│   sent to +1 (555) 123-4567.     │
│                                  │
│   ┌──┐ ┌──┐ ┌──┐ ┌──┐ ┌──┐ ┌──┐│
│   │  │ │  │ │  │ │  │ │  │ │  │ │  ← OTP input boxes (auto-advance)
│   └──┘ └──┘ └──┘ └──┘ └──┘ └──┘│
│                                  │
│   Resend code in 0:45            │  ← Countdown timer
│                                  │
│   ┌──────────────────────────────┤
│   │          Verify              │
│   └──────────────────────────────┘
└──────────────────────────────────┘
```

**States**: Auto-submit on 6 digits; error shake animation on wrong code; resend button activates after 60s.

---

## Screen 3: Profile Setup

```
┌──────────────────────────────────┐
│   ← Back        Skip >           │
│                                  │
│          ┌──────┐                │
│          │  📷  │                │  ← Circular avatar (tap to add photo)
│          └──────┘                │
│        Add Profile Photo         │
│                                  │
│   ┌──────────────────────────────┤
│   │  Your Name                   │  ← Text input, max 30 chars
│   └──────────────────────────────┘
│                                  │
│   ┌──────────────────────────────┤
│   │  About (optional status)     │  ← Text input, max 140 chars
│   └──────────────────────────────┘
│                                  │
│   ┌──────────────────────────────┤
│   │        Continue              │
│   └──────────────────────────────┘
└──────────────────────────────────┘
```

**States**: Real-time character count; photo cropper opens on tap; continue disabled until name entered.

---

## Screen 4: Chats List

```
┌──────────────────────────────────┐
│  SecureChat            ⋮  ✎     │  ← Header with menu + new chat FAB
│                                  │
│  🔍 Search chats or contacts     │  ← Search bar
│                                  │
│  ┌──────────────────────────────┐│
│  │ 📸  Alice Johnson            ││  ← Status circle around avatar
│  │      Hey! How are you?    2️⃣ ││
│  │       10:45 AM               ││  ← Timestamp
│  └──────────────────────────────┘│
│  ┌──────────────────────────────┐│
│  │ 👤  Bob Smith                ││  ← Online indicator (green dot)
│  │      Sounds good!            ││
│  │       9:30 AM                ││
│  └──────────────────────────────┘│
│  ┌──────────────────────────────┐│
│  │ 👥  Design Team (3)          ││  ← Group chat (multiple avatars)
│  │      Charlie: Meet at 3pm 🗓 ││
│  │       8:15 AM           📌   ││  ← Pinned indicator
│  └──────────────────────────────┘│
│                                  │
│  ┌──────────────────────────────┐│
│  │ ⭐  Status                   ││  ← Status section header
│  └──────────────────────────────┘│
│  ┌──────────────────────────────┐│
│  │ 👤  My status      +         ││  ← My status + add button
│  │ 👤  Alice (10m ago)    ●     ││  ← Viewed status (faded), unread (blue dot)
│  │ 👤  Bob (1h ago)        ●    ││
│  └──────────────────────────────┘│
└──────────────────────────────────┘
```

**States**: Empty state (no chats → illustration + "Start a conversation"); loading skeleton; pull-to-refresh; swipe to archive/mute; long press for context menu (pin, mute, delete).

---

## Screen 5: Chat View

```
┌──────────────────────────────────┐
│  ←  Alice Johnson   📞  ⋮  👤   │  ← Back, name, call, menu, profile pic
│     Online / Last seen today     │  ← Status subtitle
├──────────────────────────────────┤
│                                  │
│  ┌────────────────────┐          │
│  │  10:30 AM           │          │  ← Date separator
│  └────────────────────┘          │
│                                  │
│          ┌──────────────────────┐│
│          │ Hey! How are you?   ││  ← Received message bubble (white)
│          │              10:31  ││  ← Timestamp bottom-right
│          └──────────────────────┘│
│                                  │
│  ┌──────────────────────┐        │
│  │ I'm good! You?      │  ✅✅  │  ← Sent message bubble (blue) + read receipts
│  │              10:32   │        │
│  └──────────────────────┘        │
│                                  │
│          ┌──────────────────────┐│
│          │ 📎 document.pdf     ││  ← File message with icon
│          │ 2.4 MB · PDF        ││
│          │              10:33  ││
│          └──────────────────────┘│
│                                  │
│          ┌──────────────────────┐│
│          │ ┌───┐               ││
│          │ │🖼️│  Image.jpg     ││  ← Image message (thumbnail)
│          │ └───┘               ││
│          │              10:34  ││
│          └──────────────────────┘│
│                                  │
│  ┌──────────────────────┐        │
│  │ 🔊 0:32             │        │  ← Voice message with waveform
│  │              10:35   │        │
│  └──────────────────────┘        │
│                                  │
│          ┌──────────────────────┐│
│          │ securechat.io/news  ││  ← Link preview card
│          │ ┌──────────────────┐││  ← OG image
│          │ │ News Headline... │││
│          │ │ Description...   │││
│          │ └──────────────────┘││
│          │              10:36  ││
│          └──────────────────────┘│
│                                  │
│  Alice is typing...      ●●      │  ← Typing indicator (animated dots)
│                                  │
├──────────────────────────────────┤
│  😊  📎  📷  ┌──────────────┐ ➤│  ← Input bar: emoji, attach, camera,
│               │ Type a message │      text field, send button
│               └──────────────┘  │
└──────────────────────────────────┘
```

**States**: Empty chat (illustration + "Say hello!"); loading older messages (spinner at top); scroll-to-bottom FAB; failed message (red exclamation, tap to retry).

---

## Screen 6: Media Gallery

```
┌──────────────────────────────────┐
│  ←  Shared Media    (12)        │
├──────────────────────────────────┤
│                                  │
│  ┌────┬────┬────┬────┐          │
│  │ 🖼️ │ 🖼️ │ 🖼️ │ 🖼️ │          │  ← Grid of media thumbnails
│  ├────┼────┼────┼────┤          │      (3-4 columns)
│  │ 🖼️ │ 🖼️ │ 🖼️ │ 🖼️ │          │
│  ├────┼────┼────┼────┤          │
│  │ 🖼️ │ 🖼️ │ 🖼️ │ 🖼️ │          │
│  ├────┼────┼────┼────┤          │
│  │ 🖼️ │ 🖼️ │ 🖼️ │    │          │
│  └────┴────┴────┴────┘          │
│                                  │
│  Tab bar: [Media] [Links] [Files]│
└──────────────────────────────────┘
```

**States**: Empty tab ("No media shared"); tap thumbnail → full-screen viewer with swipe navigation; long press → share/save.

---

## Screen 7: Settings

```
┌──────────────────────────────────┐
│  ← Back         Settings         │
├──────────────────────────────────┤
│  ┌──────────────────────────────┐│
│  │  ┌────┐                     ││
│  │  │ 👤 │  Alice Johnson      ││  ← Profile card (tap to edit)
│  │  └────┘  Online             ││
│  └──────────────────────────────┘│
│                                  │
│  ─── Account ───                 │
│  Privacy                      >  │
│  Security                     >  │
│  Notifications                >  │
│  Data & Storage               >  │
│                                  │
│  ─── Chats ───                   │
│  Archived Chats               >  │
│  Chat Backup                  >  │
│                                  │
│  ─── Security ───                │
│  App Lock                     >  │  ← Passcode/biometric
│  Security Code (verify)       >  │
│                                  │
│  ─── About ───                   │
│  Help                            │
│  Privacy Policy                  │
│  Version 1.0.0                   │
└──────────────────────────────────┘
```

---

## Screen 8: Privacy Settings

```
┌──────────────────────────────────┐
│  ← Back         Privacy          │
├──────────────────────────────────┤
│                                  │
│  Who can see my personal info    │
│                                  │
│  Last Seen & Online              │
│  ┌────────────────────────────┐  │
│  │ ● Everyone                 │  │  ← Radio button group
│  │ ○ My Contacts              │  │
│  │ ○ Nobody                   │  │
│  └────────────────────────────┘  │
│                                  │
│  Profile Photo                   │
│  ┌────────────────────────────┐  │
│  │ ○ Everyone                 │  │
│  │ ● My Contacts              │  │
│  │ ○ Nobody                   │  │
│  └────────────────────────────┘  │
│                                  │
│  Status                          │
│  ┌────────────────────────────┐  │
│  │ ○ Everyone                 │  │
│  │ ● My Contacts              │  │
│  │ ○ Nobody                   │  │
│  └────────────────────────────┘  │
│                                  │
│  ─── Blocked Contacts ───        │
│  Blocked users (2)            >  │
│                                  │
│  Disappearing Messages           │
│  Default timer                   │
│  ┌────────────────────────────┐  │
│  │ ○ Off                     │  │
│  │ ● 24 hours                │  │
│  │ ○ 7 days                  │  │
│  │ ○ 90 days                 │  │
│  └────────────────────────────┘  │
└──────────────────────────────────┘
```

---

## Interaction Patterns

| Action | Pattern |
|---|---|
| Send message | Enter key or tap send icon |
| Record voice | Hold mic icon → record → release to send (swipe left to cancel) |
| Reply to message | Swipe message right → reply bar appears |
| React to message | Double-tap message → default reaction (👍); long press → reaction picker |
| Forward message | Long press message → Forward → select chats |
| View media | Tap image/video in chat → full-screen viewer with pinch-to-zoom |
| Open link | Tap link preview → confirmation dialog → open in browser |
| Switch between chats | Swipe left/right on chat header to go to prev/next chat |
| Archive chat | Swipe left in chats list → Archive |
| Mute chat | Long press → Mute → 8h/1w/always |
| Pull to refresh | Pull down in chats list to sync |
