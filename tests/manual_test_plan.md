# Manual Test Plan - Skin Analyzer API

This document provides comprehensive test cases for manually testing the Skin Analyzer backend API.

## Prerequisites

- Backend deployed to AWS (run `aws-backend/deploy.sh`)
- API Gateway URL obtained from deployment output
- `curl` or similar HTTP client installed
- `jq` installed for pretty JSON formatting (optional)

## Environment Setup

```bash
# Set your API base URL
export API_BASE="https://YOUR_API_ID.execute-api.us-east-1.amazonaws.com/prod"

# Verify it's set
echo $API_BASE
```

## Test Cases

### Test 1: Submit Quiz - Valid Request (Oily Skin + Acne)

**Request:**
```bash
curl -X POST "$API_BASE/submit-quiz" \
  -H "Content-Type: application/json" \
  -d '{
    "userId": "test-user-001",
    "answers": {
      "skin-type": "oily",
      "concerns": "acne",
      "routine": "moderate",
      "budget": "mid"
    }
  }' | jq
```

**Expected Response (200 OK):**
```json
{
  "analysisId": "123e4567-e89b-12d3-a456-426614174000"
}
```

**Save analysisId for next tests:**
```bash
export ANALYSIS_ID="<paste-analysis-id-here>"
```

---

### Test 2: Get Result - Pending State

**Request (immediately after submit):**
```bash
curl "$API_BASE/result/$ANALYSIS_ID" | jq
```

**Expected Response (202 Accepted):**
```json
{
  "status": "pending",
  "message": "Analysis in progress"
}
```

---

### Test 3: Get Result - Completed State

**Request (after 2-3 seconds):**
```bash
sleep 3
curl "$API_BASE/result/$ANALYSIS_ID" | jq
```

**Expected Response (200 OK):**
```json
{
  "analysisId": "123e4567-e89b-12d3-a456-426614174000",
  "inferredSkinType": "oily",
  "recommendations": [
    {
      "name": "Gentle Foam Cleanser",
      "type": "Step 1: Pembersih",
      "description": "Membersihkan kotoran tanpa menghilangkan kelembaban alami",
      "time": "both",
      "reason": "Cocok untuk kulit kulit berminyak"
    },
    {
      "name": "Balancing Essence Toner",
      "type": "Step 2: Toner",
      "description": "Menyeimbangkan pH dan mempersiapkan kulit menyerap produk",
      "time": "both",
      "reason": "Meningkatkan efektivitas produk berikutnya"
    },
    {
      "name": "BHA Exfoliating Serum",
      "type": "Step 3: Serum Treatment",
      "description": "Membersihkan pori dan mengurangi jerawat",
      "time": "morning",
      "reason": "Mengatasi masalah acne dengan Salicylic Acid"
    }
    // ... more products
  ],
  "score": {
    "hydration": 60,
    "oil_control": 30,
    "sensitivity": 50,
    "aging_prevention": 50
  },
  "timestamp": "2025-01-15T10:30:45.123456",
  "status": "completed"
}
```

---

### Test 4: Submit Quiz - Dry Skin + Aging

**Request:**
```bash
curl -X POST "$API_BASE/submit-quiz" \
  -H "Content-Type: application/json" \
  -d '{
    "userId": "test-user-002",
    "answers": {
      "skin-type": "dry",
      "concerns": "aging",
      "routine": "extensive",
      "budget": "premium"
    }
  }' | jq
```

**Expected Response:**
```json
{
  "analysisId": "<new-uuid>"
}
```

**Verify recommendations include:**
- Cream Cleanser (for dry skin)
- Retinol Renewal Serum (for aging concerns)
- Rich Cream Moisturizer
- SPF 50+ Sunscreen
- Overnight Recovery Mask (for extensive routine)

---

### Test 5: Submit Quiz - Combination Skin + Pigmentation

**Request:**
```bash
curl -X POST "$API_BASE/submit-quiz" \
  -H "Content-Type: application/json" \
  -d '{
    "userId": "test-user-003",
    "answers": {
      "skin-type": "combination",
      "concerns": "pigmentation",
      "routine": "minimal",
      "budget": "budget"
    }
  }' | jq
```

**Expected Response:**
Recommendations should include:
- Foam Cleanser (combination skin)
- Vitamin C Brightening Serum (pigmentation)
- Minimal routine (only essential products)

---

### Test 6: Submit Quiz - Sensitive Skin

**Request:**
```bash
curl -X POST "$API_BASE/submit-quiz" \
  -H "Content-Type: application/json" \
  -d '{
    "userId": "test-user-004",
    "answers": {
      "skin-type": "normal",
      "concerns": "sensitivity",
      "routine": "moderate",
      "budget": "mid"
    }
  }' | jq
```

**Expected Response:**
- Calming Relief Serum (with Centella Asiatica)
- Sensitivity score should be 30

---

### Test 7: Invalid Request - Missing userId

**Request:**
```bash
curl -X POST "$API_BASE/submit-quiz" \
  -H "Content-Type: application/json" \
  -d '{
    "answers": {
      "skin-type": "oily",
      "concerns": "acne",
      "routine": "moderate",
      "budget": "mid"
    }
  }' | jq
```

**Expected Response (400 Bad Request):**
```json
{
  "error": "Missing required fields: userId and answers"
}
```

---

### Test 8: Invalid Request - Missing Answer Key

**Request:**
```bash
curl -X POST "$API_BASE/submit-quiz" \
  -H "Content-Type: application/json" \
  -d '{
    "userId": "test-user",
    "answers": {
      "skin-type": "oily",
      "concerns": "acne"
    }
  }' | jq
```

**Expected Response (400 Bad Request):**
```json
{
  "error": "Missing required answer key: routine"
}
```

---

### Test 9: Get Result - Non-existent Analysis

**Request:**
```bash
curl "$API_BASE/result/00000000-0000-0000-0000-000000000000" | jq
```

**Expected Response (404 Not Found):**
```json
{
  "error": "Analysis not found"
}
```

---

### Test 10: CORS Preflight

**Request:**
```bash
curl -X OPTIONS "$API_BASE/submit-quiz" \
  -H "Origin: http://localhost:8080" \
  -H "Access-Control-Request-Method: POST" \
  -H "Access-Control-Request-Headers: Content-Type" \
  -v
```

**Expected Headers:**
```
Access-Control-Allow-Origin: *
Access-Control-Allow-Methods: GET,POST,OPTIONS
Access-Control-Allow-Headers: Content-Type
```

---

## Load Testing (Optional)

### Concurrent Submissions

```bash
# Submit 10 quizzes simultaneously
for i in {1..10}; do
  curl -X POST "$API_BASE/submit-quiz" \
    -H "Content-Type: application/json" \
    -d "{\"userId\":\"load-test-$i\",\"answers\":{\"skin-type\":\"oily\",\"concerns\":\"acne\",\"routine\":\"moderate\",\"budget\":\"mid\"}}" &
done
wait
```

### Verify All Complete

```bash
# Replace with actual analysis IDs from above
for id in "${ANALYSIS_IDS[@]}"; do
  echo "Checking $id..."
  curl "$API_BASE/result/$id" | jq '.status'
  sleep 1
done
```

---

## Integration Test Script

Complete end-to-end test:

```bash
#!/bin/bash

API_BASE="https://YOUR_API_ID.execute-api.us-east-1.amazonaws.com/prod"

echo "=== E2E Test: Skin Analyzer API ==="
echo ""

# Test 1: Submit quiz
echo "[1/3] Submitting quiz..."
RESPONSE=$(curl -s -X POST "$API_BASE/submit-quiz" \
  -H "Content-Type: application/json" \
  -d '{
    "userId": "e2e-test",
    "answers": {
      "skin-type": "oily",
      "concerns": "acne",
      "routine": "moderate",
      "budget": "mid"
    }
  }')

ANALYSIS_ID=$(echo $RESPONSE | jq -r '.analysisId')

if [ -z "$ANALYSIS_ID" ] || [ "$ANALYSIS_ID" == "null" ]; then
  echo "❌ Failed to get analysisId"
  echo "Response: $RESPONSE"
  exit 1
fi

echo "✅ Quiz submitted: $ANALYSIS_ID"
echo ""

# Test 2: Check pending
echo "[2/3] Checking pending status..."
sleep 1
STATUS=$(curl -s "$API_BASE/result/$ANALYSIS_ID" | jq -r '.status')

if [ "$STATUS" == "pending" ]; then
  echo "✅ Status is pending (as expected)"
else
  echo "⚠️  Status is not pending: $STATUS"
fi
echo ""

# Test 3: Wait and check completed
echo "[3/3] Waiting for completion..."
MAX_ATTEMPTS=10
ATTEMPT=0

while [ $ATTEMPT -lt $MAX_ATTEMPTS ]; do
  RESULT=$(curl -s "$API_BASE/result/$ANALYSIS_ID")
  STATUS=$(echo $RESULT | jq -r '.status')
  
  if [ "$STATUS" == "completed" ]; then
    echo "✅ Analysis completed!"
    echo ""
    echo "Results:"
    echo $RESULT | jq '{inferredSkinType, recommendationCount: (.recommendations | length), score}'
    exit 0
  fi
  
  ATTEMPT=$((ATTEMPT + 1))
  echo "  Attempt $ATTEMPT/$MAX_ATTEMPTS - still pending..."
  sleep 2
done

echo "❌ Timeout waiting for results"
exit 1
```

---

## Verification Checklist

After running tests, verify:

- [ ] All valid requests return 200/202 status codes
- [ ] Invalid requests return appropriate 400 errors
- [ ] Analysis completes within 5 seconds
- [ ] Recommendations match skin type and concerns
- [ ] CORS headers are present in all responses
- [ ] CloudWatch logs show no errors
- [ ] DynamoDB items are created correctly

---

## Troubleshooting

### Test fails with "Could not resolve host"
- Verify `API_BASE` is set correctly
- Check API Gateway deployment completed successfully

### Test returns 403 Forbidden
- Check Lambda permissions for API Gateway
- Verify API Gateway stage is deployed

### Test returns 500 Internal Server Error
- Check CloudWatch logs: `aws logs tail /aws/lambda/skin-analyzer-quiz-handler --follow`
- Verify DynamoDB table exists and Lambda has permissions

### Analysis never completes (stuck on pending)
- Check `analyze_quiz` Lambda logs
- Verify async invocation succeeded in `quiz_handler` logs
- Test `analyze_quiz` function directly in AWS Console

### CORS errors in browser
- Check CORS configuration: `aws apigatewayv2 get-api --api-id YOUR_API_ID`
- Update if needed (see aws-backend/README.md)

---

## Expected Performance

- Submit quiz: < 500ms
- Analysis completion: 1-3 seconds
- Get result (completed): < 300ms
- Total E2E flow: 2-5 seconds

---

## Notes

- All tests use `guest` or test user IDs (no authentication)
- Data persists in DynamoDB (use cleanup.sh to remove)
- Free Tier limits: 1M Lambda requests/month
- Test data is in Bahasa Indonesia (Indonesian language) as per design
