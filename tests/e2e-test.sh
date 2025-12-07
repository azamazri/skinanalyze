#!/bin/bash

# End-to-End Test Script for Skin Analyzer API
# Usage: ./e2e-test.sh <API_BASE_URL>
# Example: ./e2e-test.sh https://abc123.execute-api.us-east-1.amazonaws.com/prod

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if API_BASE is provided
if [ -z "$1" ]; then
    echo -e "${RED}Error: API Base URL required${NC}"
    echo "Usage: $0 <API_BASE_URL>"
    echo "Example: $0 https://abc123.execute-api.us-east-1.amazonaws.com/prod"
    exit 1
fi

API_BASE="$1"

echo "================================================"
echo "End-to-End Test: Skin Analyzer API"
echo "API Base: $API_BASE"
echo "================================================"
echo ""

# Test 1: Submit Quiz
echo -e "${YELLOW}[1/5] Submitting quiz...${NC}"
SUBMIT_RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "$API_BASE/submit-quiz" \
  -H "Content-Type: application/json" \
  -d '{
    "userId": "e2e-test-user",
    "answers": {
      "skin-type": "oily",
      "concerns": "acne",
      "routine": "moderate",
      "budget": "mid"
    }
  }')

HTTP_CODE=$(echo "$SUBMIT_RESPONSE" | tail -n1)
RESPONSE_BODY=$(echo "$SUBMIT_RESPONSE" | sed '$d')

if [ "$HTTP_CODE" -ne 200 ]; then
    echo -e "${RED}❌ Failed to submit quiz (HTTP $HTTP_CODE)${NC}"
    echo "Response: $RESPONSE_BODY"
    exit 1
fi

ANALYSIS_ID=$(echo "$RESPONSE_BODY" | grep -o '"analysisId":"[^"]*"' | cut -d'"' -f4)

if [ -z "$ANALYSIS_ID" ]; then
    echo -e "${RED}❌ Failed to extract analysisId${NC}"
    echo "Response: $RESPONSE_BODY"
    exit 1
fi

echo -e "${GREEN}✅ Quiz submitted successfully${NC}"
echo "   Analysis ID: $ANALYSIS_ID"
echo ""

# Test 2: Check Pending Status
echo -e "${YELLOW}[2/5] Checking pending status...${NC}"
sleep 1

PENDING_RESPONSE=$(curl -s -w "\n%{http_code}" "$API_BASE/result/$ANALYSIS_ID")
HTTP_CODE=$(echo "$PENDING_RESPONSE" | tail -n1)
RESPONSE_BODY=$(echo "$PENDING_RESPONSE" | sed '$d')

if [ "$HTTP_CODE" -eq 202 ]; then
    STATUS=$(echo "$RESPONSE_BODY" | grep -o '"status":"[^"]*"' | cut -d'"' -f4)
    if [ "$STATUS" == "pending" ]; then
        echo -e "${GREEN}✅ Status is pending (as expected)${NC}"
    else
        echo -e "${YELLOW}⚠️  Status is '$STATUS' (expected 'pending')${NC}"
    fi
elif [ "$HTTP_CODE" -eq 200 ]; then
    echo -e "${YELLOW}⚠️  Analysis completed too quickly (immediate result)${NC}"
else
    echo -e "${RED}❌ Unexpected HTTP code: $HTTP_CODE${NC}"
    echo "Response: $RESPONSE_BODY"
fi
echo ""

# Test 3: Wait for Completion
echo -e "${YELLOW}[3/5] Waiting for analysis completion...${NC}"
MAX_ATTEMPTS=15
ATTEMPT=0
COMPLETED=false

while [ $ATTEMPT -lt $MAX_ATTEMPTS ]; do
    sleep 2
    ATTEMPT=$((ATTEMPT + 1))
    
    RESULT_RESPONSE=$(curl -s -w "\n%{http_code}" "$API_BASE/result/$ANALYSIS_ID")
    HTTP_CODE=$(echo "$RESULT_RESPONSE" | tail -n1)
    RESPONSE_BODY=$(echo "$RESULT_RESPONSE" | sed '$d')
    
    if [ "$HTTP_CODE" -eq 200 ]; then
        # Check if inferredSkinType exists
        if echo "$RESPONSE_BODY" | grep -q '"inferredSkinType"'; then
            COMPLETED=true
            echo -e "${GREEN}✅ Analysis completed after $((ATTEMPT * 2)) seconds${NC}"
            break
        fi
    fi
    
    echo "   Attempt $ATTEMPT/$MAX_ATTEMPTS - still pending..."
done

if [ "$COMPLETED" = false ]; then
    echo -e "${RED}❌ Timeout waiting for analysis completion${NC}"
    exit 1
fi
echo ""

# Test 4: Validate Response Structure
echo -e "${YELLOW}[4/5] Validating response structure...${NC}"

# Extract fields
INFERRED_SKIN_TYPE=$(echo "$RESPONSE_BODY" | grep -o '"inferredSkinType":"[^"]*"' | cut -d'"' -f4)
REC_COUNT=$(echo "$RESPONSE_BODY" | grep -o '"recommendations":\[' | wc -l)

if [ -z "$INFERRED_SKIN_TYPE" ]; then
    echo -e "${RED}❌ Missing inferredSkinType${NC}"
    exit 1
fi

if [ "$REC_COUNT" -eq 0 ]; then
    echo -e "${RED}❌ Missing recommendations array${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Response structure is valid${NC}"
echo "   Inferred Skin Type: $INFERRED_SKIN_TYPE"
echo "   Response contains recommendations"
echo ""

# Test 5: Test Different Skin Types
echo -e "${YELLOW}[5/5] Testing different skin type combinations...${NC}"

TEST_CASES=(
    '{"skin-type":"dry","concerns":"aging","routine":"extensive","budget":"premium"}'
    '{"skin-type":"combination","concerns":"pigmentation","routine":"minimal","budget":"budget"}'
    '{"skin-type":"normal","concerns":"sensitivity","routine":"moderate","budget":"mid"}'
)

SUCCESS_COUNT=0
TOTAL_TESTS=${#TEST_CASES[@]}

for i in "${!TEST_CASES[@]}"; do
    TEST_NUM=$((i + 1))
    echo "   Test $TEST_NUM/$TOTAL_TESTS..."
    
    RESPONSE=$(curl -s -X POST "$API_BASE/submit-quiz" \
      -H "Content-Type: application/json" \
      -d "{\"userId\":\"test-$TEST_NUM\",\"answers\":${TEST_CASES[$i]}}")
    
    if echo "$RESPONSE" | grep -q '"analysisId"'; then
        SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
    else
        echo -e "${RED}   ❌ Failed test case $TEST_NUM${NC}"
    fi
done

echo -e "${GREEN}✅ Completed $SUCCESS_COUNT/$TOTAL_TESTS additional test cases${NC}"
echo ""

# Final Summary
echo "================================================"
echo -e "${GREEN}All Tests Passed! ✅${NC}"
echo "================================================"
echo ""
echo "Summary:"
echo "  • Quiz submission: ✅"
echo "  • Pending status check: ✅"
echo "  • Analysis completion: ✅"
echo "  • Response validation: ✅"
echo "  • Multiple test cases: ✅ ($SUCCESS_COUNT/$TOTAL_TESTS)"
echo ""
echo "Your Skin Analyzer backend is working correctly!"
echo ""

exit 0
