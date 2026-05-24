# SecureChat — Success Metrics & Measurement

## Primary Metrics

| Metric | Target | Instrumentation |
|---|---|---|
| **Messages Sent / Day (MAU)** | 50+ per active user | Count via `messages` table grouped by sender_id and date |
| **Delivery Latency (P50/P95)** | <200ms / <500ms | Server-side timestamp diff: received_at - created_at |
| **Registration Completion Rate** | >80% | Funnel: phone entry → OTP verified → profile created |
| **D7 Retention** | >60% | Users who send a message on day 7 after registration |
| **DAU/MAU Ratio** | >0.4 | Daily active / monthly active users |

## Secondary Metrics

| Metric | Target | Instrumentation |
|---|---|---|
| **Media Messages %** | >15% of total messages | `message_type` distribution |
| **Group Chat Engagement** | >3 messages/group/day | Messages per group_id per day |
| **Encryption Session Errors** | <0.1% of messages | Ratchet desync events logged client-side |
| **Push Notification CTR** | >25% | Notification tap → app open events |
| **Contact Discovery Rate** | >30% of contacts found | Registered contacts / total phone contacts |

## A/B Test Funnel

```
1. App Install (100%)
2. Phone Entry (90%)
3. OTP Verification (82%)
4. Profile Creation (78%)
5. Send First Message (70%)
6. Day 7 Active (42%)
```

## Data Collection
- All analytics events are client-side only, no PII sent to server
- Aggregated counts (no individual message content)
- Opt-out available in Privacy Settings
- GDPR/CCPA compliant with data retention: 90 days for raw events, 2 years for aggregates
