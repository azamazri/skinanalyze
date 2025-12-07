# Architecture Documentation

## System Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                         CLIENT LAYER                             │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │           React Frontend (Vite + TypeScript)             │  │
│  │  ┌────────┐  ┌────────┐  ┌────────┐  ┌────────────┐    │  │
│  │  │ Index  │→ │  Quiz  │→ │Results │  │ Components │    │  │
│  │  │  Page  │  │  Flow  │  │  Page  │  │  (shadcn)  │    │  │
│  │  └────────┘  └────────┘  └────────┘  └────────────┘    │  │
│  │                     ↓                                     │  │
│  │              src/lib/api.ts                               │  │
│  │         (API Client + Mock Mode)                          │  │
│  └──────────────────────────────────────────────────────────┘  │
│                           │                                     │
│                    HTTPS (CORS)                                │
└───────────────────────────┼─────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│                      API GATEWAY LAYER                           │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │         AWS API Gateway HTTP API v2                      │  │
│  │  ┌─────────────────┐  ┌───────────────────────────────┐ │  │
│  │  │ POST            │  │ GET                           │ │  │
│  │  │ /submit-quiz    │  │ /result/{analysisId}          │ │  │
│  │  │ (Integration)   │  │ (Integration)                 │ │  │
│  │  └────────┬────────┘  └────────┬──────────────────────┘ │  │
│  └───────────┼──────────────────────┼────────────────────────┘  │
└──────────────┼──────────────────────┼───────────────────────────┘
               │                      │
               ▼                      ▼
┌─────────────────────────────────────────────────────────────────┐
│                   SERVERLESS COMPUTE LAYER                       │
│                                                                  │
│  ┌───────────────┐   ┌────────────────┐   ┌─────────────────┐ │
│  │   Lambda 1    │   │    Lambda 2    │   │    Lambda 3     │ │
│  │ quiz_handler  │   │ analyze_quiz   │   │  get_result     │ │
│  │ (Python 3.11) │   │ (Python 3.11)  │   │ (Python 3.11)   │ │
│  │               │   │                │   │                 │ │
│  │ • Validate    │   │ • Rule-based   │   │ • Query DB      │ │
│  │ • Save to DB  │   │   scoring      │   │ • Return 202    │ │
│  │ • Async invoke│   │ • Generate     │   │   (pending) or  │ │
│  │   Lambda 2    │   │   recommends   │   │   200 (ready)   │ │
│  │ • Return ID   │   │ • Update DB    │   │                 │ │
│  └───────┬───────┘   └────────┬───────┘   └────────┬────────┘ │
│          │                    │                     │          │
│          └────────────────────┴─────────────────────┘          │
│                              │                                  │
└──────────────────────────────┼──────────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────────┐
│                      DATA & STORAGE LAYER                        │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │              DynamoDB Table: SkinAnalysis                │  │
│  │  ┌────────────────────────────────────────────────────┐ │  │
│  │  │  PK: analysisId (String)                           │ │  │
│  │  │  Attributes:                                       │ │  │
│  │  │    • userId: String                                │ │  │
│  │  │    • quizAnswers: Map                              │ │  │
│  │  │    • status: String (pending/completed/failed)     │ │  │
│  │  │    • inferredSkinType: String (after analysis)     │ │  │
│  │  │    • recommendations: List (after analysis)        │ │  │
│  │  │    • score: Map (hydration, oil_control, etc.)     │ │  │
│  │  │    • createdAt: String (ISO timestamp)             │ │  │
│  │  │    • updatedAt: String (ISO timestamp)             │ │  │
│  │  └────────────────────────────────────────────────────┘ │  │
│  │                                                          │  │
│  │  Billing: PAY_PER_REQUEST (On-Demand)                   │  │
│  └──────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────┐
│                      MONITORING LAYER                            │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │                    AWS CloudWatch                        │  │
│  │  • Lambda execution logs                                 │  │
│  │  • API Gateway access logs                               │  │
│  │  • DynamoDB metrics (read/write capacity)                │  │
│  │  • Lambda metrics (invocations, errors, duration)        │  │
│  └──────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
```

## Data Flow

### Quiz Submission Flow

```
1. User fills quiz on frontend (4 questions)
   ↓
2. Frontend calls: POST /submit-quiz
   Body: { userId, answers: { skin-type, concerns, routine, budget } }
   ↓
3. API Gateway routes to quiz_handler Lambda
   ↓
4. quiz_handler:
   a. Validates input (all 4 answer keys present)
   b. Generates unique analysisId (UUID)
   c. Saves initial item to DynamoDB:
      {
        analysisId: "uuid",
        userId: "guest",
        quizAnswers: {...},
        status: "pending",
        createdAt: "ISO timestamp",
        updatedAt: "ISO timestamp"
      }
   d. Asynchronously invokes analyze_quiz Lambda
   e. Returns { analysisId: "uuid" } to client (200 OK)
   ↓
5. Frontend receives analysisId
   ↓
6. Frontend navigates to /results with analysisId in state
```

### Analysis Flow (Asynchronous)

```
1. analyze_quiz Lambda invoked by quiz_handler
   Event: { analysisId, answers }
   ↓
2. analyze_quiz:
   a. Calculates score based on answers:
      - skin-type affects oil_control & hydration scores
      - concerns affect sensitivity & aging_prevention scores
   b. Determines inferredSkinType (same as self-reported for now)
   c. Generates 3-6 product recommendations:
      - Cleanser (foam/cream based on skin type)
      - Toner (hydrating/balancing)
      - Treatment serum (based on concerns)
      - Moisturizer (if routine is moderate/extensive)
      - Sunscreen (if routine is moderate/extensive)
      - Night treatment (if routine is extensive)
   d. Updates DynamoDB:
      SET score = {...},
          inferredSkinType = "...",
          recommendations = [...],
          status = "completed",
          updatedAt = "ISO timestamp"
   ↓
3. Analysis complete (typically 1-3 seconds)
```

### Results Polling Flow

```
1. Results page loads with analysisId from navigation state
   ↓
2. Frontend starts polling: GET /result/{analysisId}
   Interval: 700ms, Max attempts: 12 (total ~8 seconds)
   ↓
3. API Gateway routes to get_result Lambda
   ↓
4. get_result queries DynamoDB for analysisId
   ↓
5. If status = "pending" OR inferredSkinType missing:
   → Return 202 Accepted { status: "pending", message: "..." }
   ↓
6. Frontend continues polling
   ↓
7. If status = "completed" AND inferredSkinType present:
   → Return 200 OK with full result:
   {
     analysisId,
     inferredSkinType,
     recommendations: [...],
     score: {...},
     timestamp,
     status
   }
   ↓
8. Frontend stops polling and renders recommendations
```

## Component Responsibilities

### Frontend Components

**Index.tsx (Landing Page)**
- Hero section with "Start Quiz" CTA
- Feature highlights
- Navigation

**Quiz.tsx (Quiz Flow)**
- Renders 4 questions sequentially
- Progress bar (25% per question)
- Answer validation (can't proceed without selection)
- On completion:
  - Calls `submitQuiz()` from api.ts
  - Shows loading spinner during submission
  - Handles errors (network, validation)
  - Navigates to /results with analysisId

**Results.tsx (Results Display)**
- Accepts analysisId from navigation state
- Implements polling mechanism:
  - Polls every 700ms
  - Max 12 attempts (~8 seconds)
  - Shows loading animation during polling
  - Handles timeout gracefully
- Renders product recommendations:
  - Product cards with icons
  - AM/PM badges
  - Step-by-step routine layout
- Fallback to mock mode if no analysisId

**src/lib/api.ts (API Client)**
- `submitQuiz()`: POST to /submit-quiz
- `getResult()`: GET to /result/{id}
- `getMockRecommendations()`: Client-only fallback
- Reads VITE_API_BASE from env
- Throws "MOCK_MODE" error if API_BASE not set

### Backend Lambda Functions

**quiz_handler (POST /submit-quiz)**
- Runtime: Python 3.11
- Timeout: 30s
- Memory: 128MB (default)
- Environment Variables:
  - `DYNAMODB_TABLE`: "SkinAnalysis"
  - `ANALYZE_FUNCTION_NAME`: "skin-analyzer-analyze-quiz"
- Responsibilities:
  1. Parse and validate request body
  2. Check required fields (userId, answers)
  3. Validate answer keys (skin-type, concerns, routine, budget)
  4. Generate UUID for analysisId
  5. Write initial item to DynamoDB
  6. Invoke analyze_quiz asynchronously (Event invocation)
  7. Return analysisId (even if async invoke fails)

**analyze_quiz (Async processor)**
- Runtime: Python 3.11
- Timeout: 60s
- Memory: 256MB
- Environment Variables:
  - `DYNAMODB_TABLE`: "SkinAnalysis"
- Responsibilities:
  1. Parse event (analysisId, answers)
  2. Calculate score based on rules
  3. Generate recommendations (3-6 products)
  4. Update DynamoDB with results
  5. Set status to "completed"
  6. Handle errors (set status to "failed" if exception)

**get_result (GET /result/{id})**
- Runtime: Python 3.11
- Timeout: 30s
- Memory: 128MB
- Environment Variables:
  - `DYNAMODB_TABLE`: "SkinAnalysis"
- Responsibilities:
  1. Extract analysisId from path parameters
  2. Query DynamoDB for item
  3. Return 404 if not found
  4. Return 202 if status="pending" or no inferredSkinType
  5. Return 200 with full result if completed
  6. Convert Decimal types to float for JSON serialization

## Rule-Based Analysis Algorithm

### Score Calculation

```python
score = {
    'hydration': 50,      # Base: 50 (neutral)
    'oil_control': 50,    # Base: 50 (neutral)
    'sensitivity': 50,    # Base: 50 (neutral)
    'aging_prevention': 50 # Base: 50 (neutral)
}

# Adjust based on skin type
if skin_type == 'oily':
    score['oil_control'] = 30   # Needs more oil control
    score['hydration'] = 60     # Adequate hydration
elif skin_type == 'dry':
    score['oil_control'] = 70   # Low oil production
    score['hydration'] = 30     # Needs more hydration
elif skin_type == 'combination':
    score['oil_control'] = 45   # Moderate need
    score['hydration'] = 45     # Moderate need

# Adjust based on concerns
if concerns == 'aging':
    score['aging_prevention'] = 30  # High need
elif concerns == 'sensitivity':
    score['sensitivity'] = 30       # High need
```

### Recommendation Logic

**Step 1: Cleanser**
- Oily/Combination → "Gentle Foam Cleanser"
- Dry/Normal → "Gentle Cream Cleanser"
- Time: both (AM/PM)

**Step 2: Toner**
- Dry/Normal → "Hydrating Essence Toner"
- Oily/Combination → "Balancing Essence Toner"
- Time: both

**Step 3: Treatment Serum** (Based on concerns)
- Acne → "BHA Exfoliating Serum" (Salicylic Acid) - morning
- Aging → "Retinol Renewal Serum" (Retinol) - evening
- Pigmentation → "Vitamin C Brightening Serum" (Vitamin C) - morning
- Sensitivity → "Calming Relief Serum" (Centella Asiatica) - morning

**Step 4: Moisturizer** (If routine = moderate/extensive)
- Dry → "Rich Cream Moisturizer"
- Others → "Lightweight Gel Moisturizer"
- Time: both

**Step 5: Sunscreen** (If routine = moderate/extensive)
- "Invisible Shield SPF 50+ PA++++"
- Time: morning only

**Step 6: Night Treatment** (If routine = extensive AND concerns = aging/pigmentation)
- "Overnight Recovery Mask"
- Time: evening only

## Security Considerations

### Current Implementation (Development)
- ✅ HTTPS via API Gateway
- ✅ CORS enabled (all origins: `*`)
- ⚠️ No authentication (public access)
- ⚠️ No rate limiting
- ⚠️ Basic input validation only

### Production Recommendations
1. **Authentication**: AWS Cognito or API Gateway API Keys
2. **CORS**: Restrict to production domain only
3. **Rate Limiting**: AWS WAF with rate-based rules
4. **Input Sanitization**: Comprehensive validation & escaping
5. **Encryption**: Enable DynamoDB encryption at rest
6. **Monitoring**: CloudWatch alarms for errors/latency
7. **Backup**: Enable DynamoDB point-in-time recovery

## Cost Analysis

### AWS Free Tier (First 12 Months)
- Lambda: 1M requests/month + 400,000 GB-seconds compute
- DynamoDB: 25GB storage + 25 RCU/WCU
- API Gateway: 1M HTTP API requests/month
- CloudWatch: 10 custom metrics + 5GB logs

### Expected Usage (Moderate Traffic)
- 1,000 quiz submissions/month
- 12,000 Lambda invocations (quiz × 3 functions × 4 for polling)
- 1,000 DynamoDB writes + 12,000 reads
- Well within Free Tier limits → **$0/month**

### Post Free Tier (Estimated)
- Lambda: $0.20 per 1M requests + $0.0000166667 per GB-second
- DynamoDB (on-demand): $1.25 per 1M WRU, $0.25 per 1M RRU
- API Gateway: $1.00 per 1M requests
- **Total for 1,000 submissions/month: ~$0.50-2.00**

## Scalability

### Current Limits
- Lambda concurrent executions: 1,000 (default)
- API Gateway throttle: 10,000 requests/second
- DynamoDB on-demand: Unlimited (scales automatically)

### Handling Growth
1. **1K→10K submissions/month**: No changes needed, stays in Free Tier
2. **10K→100K submissions/month**: 
   - Consider Lambda reserved concurrency
   - Monitor CloudWatch metrics
   - Cost: ~$5-15/month
3. **100K+ submissions/month**:
   - Implement caching (API Gateway cache or CloudFront)
   - Consider DynamoDB provisioned capacity
   - Add read replicas if needed
   - Cost: ~$50-100/month

## Monitoring & Debugging

### CloudWatch Log Groups
- `/aws/lambda/skin-analyzer-quiz-handler`
- `/aws/lambda/skin-analyzer-analyze-quiz`
- `/aws/lambda/skin-analyzer-get-result`

### Key Metrics to Monitor
- Lambda invocations (count)
- Lambda errors (count)
- Lambda duration (ms)
- API Gateway 4xx/5xx errors
- DynamoDB consumed capacity

### Debug Commands
```bash
# Tail logs
aws logs tail /aws/lambda/skin-analyzer-quiz-handler --follow

# View recent errors
aws logs filter-log-events \
  --log-group-name /aws/lambda/skin-analyzer-analyze-quiz \
  --filter-pattern "ERROR"

# Check DynamoDB items
aws dynamodb scan --table-name SkinAnalysis --max-items 5
```

---

For more information, see:
- [README.md](../README.md) - Main documentation
- [aws-backend/README.md](../aws-backend/README.md) - Backend details
- [tests/manual_test_plan.md](../tests/manual_test_plan.md) - Testing guide
