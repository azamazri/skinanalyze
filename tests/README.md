# Tests Directory

This directory contains all testing resources for the Skin Analyzer application.

## Files

### 1. manual_test_plan.md
Comprehensive manual testing guide with:
- 10+ test cases covering all API endpoints
- curl command examples
- Expected responses
- Load testing scenarios
- Complete E2E test bash script
- Verification checklist

**Usage:**
```bash
# Follow the test cases in the document
cat manual_test_plan.md
```

### 2. e2e-test.sh
Automated end-to-end test script for backend validation.

**Features:**
- Tests POST /submit-quiz
- Tests GET /result/{id} (pending and completed)
- Validates response structure
- Tests multiple skin type combinations
- Color-coded output (pass/fail)
- Automatic polling until completion

**Usage:**
```bash
# Make executable
chmod +x e2e-test.sh

# Run tests
./e2e-test.sh https://YOUR_API.execute-api.us-east-1.amazonaws.com/prod
```

**Expected Output:**
```
================================================
End-to-End Test: Skin Analyzer API
API Base: https://...
================================================

[1/5] Submitting quiz...
✅ Quiz submitted successfully
   Analysis ID: abc-123-xyz

[2/5] Checking pending status...
✅ Status is pending (as expected)

[3/5] Waiting for analysis completion...
✅ Analysis completed after 4 seconds

[4/5] Validating response structure...
✅ Response structure is valid
   Inferred Skin Type: oily
   Response contains recommendations

[5/5] Testing different skin type combinations...
   Test 1/3...
   Test 2/3...
   Test 3/3...
✅ Completed 3/3 additional test cases

================================================
All Tests Passed! ✅
================================================
```

## Quick Start

### Test Backend Deployment
```bash
# Get your API URL from deployment
cd aws-backend
./deploy.sh
# Copy the API URL from output

# Run E2E tests
cd ../tests
./e2e-test.sh https://YOUR_API_URL.execute-api.us-east-1.amazonaws.com/prod
```

### Manual Testing
```bash
# Set API base URL
export API_BASE="https://YOUR_API.execute-api.us-east-1.amazonaws.com/prod"

# Test submit quiz
curl -X POST "$API_BASE/submit-quiz" \
  -H "Content-Type: application/json" \
  -d '{"userId":"test","answers":{"skin-type":"oily","concerns":"acne","routine":"moderate","budget":"mid"}}'

# Save the analysisId from response, then:
curl "$API_BASE/result/YOUR_ANALYSIS_ID"
```

## Test Coverage

| Test Case | Endpoint | Method | Status |
|-----------|----------|--------|--------|
| Valid quiz submission | /submit-quiz | POST | ✅ |
| Invalid request (missing userId) | /submit-quiz | POST | ✅ |
| Invalid request (missing answer key) | /submit-quiz | POST | ✅ |
| Get pending result | /result/{id} | GET | ✅ |
| Get completed result | /result/{id} | GET | ✅ |
| Non-existent analysis | /result/{id} | GET | ✅ |
| CORS preflight | /submit-quiz | OPTIONS | ✅ |
| Multiple skin types | /submit-quiz | POST | ✅ |
| Different concerns | /submit-quiz | POST | ✅ |
| Concurrent requests | /submit-quiz | POST | ✅ |

## Performance Benchmarks

Expected performance metrics:

| Metric | Target | Typical |
|--------|--------|---------|
| Submit quiz | < 500ms | ~200ms |
| Analysis completion | < 5s | 1-3s |
| Get result (completed) | < 300ms | ~150ms |
| End-to-end flow | < 8s | 3-5s |

## Troubleshooting Tests

### e2e-test.sh fails with "Could not resolve host"
- Verify API URL is correct
- Check API Gateway is deployed
- Ensure you're connected to internet

### Tests return 403 Forbidden
- Check Lambda permissions for API Gateway
- Verify API Gateway stage is deployed: `aws apigatewayv2 get-stages --api-id YOUR_API_ID`

### Tests timeout waiting for analysis
- Check analyze_quiz Lambda logs: `aws logs tail /aws/lambda/skin-analyzer-analyze-quiz --follow`
- Verify async invocation succeeded
- Increase timeout in e2e-test.sh (edit MAX_ATTEMPTS)

### CORS errors in manual testing
- Use curl (CORS doesn't apply to curl)
- If testing from browser, check CORS config in API Gateway
- Update CORS: See aws-backend/README.md

## Adding New Tests

To add a new test case:

1. Add to `manual_test_plan.md`:
```markdown
### Test X: Description

**Request:**
```bash
curl ...
```

**Expected Response:**
```json
{...}
```
```

2. Add to `e2e-test.sh` if automated:
```bash
# Add new test section
echo -e "${YELLOW}[X/Y] Testing new feature...${NC}"
# Add test logic
```

## CI/CD Integration

This test suite can be integrated into CI/CD pipelines:

### GitHub Actions Example
```yaml
- name: Run E2E Tests
  run: |
    cd tests
    chmod +x e2e-test.sh
    ./e2e-test.sh ${{ secrets.API_BASE_URL }}
```

### GitLab CI Example
```yaml
test:
  script:
    - cd tests
    - chmod +x e2e-test.sh
    - ./e2e-test.sh $API_BASE_URL
```

## Related Documentation

- [Manual Test Plan](manual_test_plan.md) - Detailed test cases
- [TROUBLESHOOTING.md](../TROUBLESHOOTING.md) - Debugging guide
- [ARCHITECTURE.md](../ARCHITECTURE.md) - System design
- [aws-backend/README.md](../aws-backend/README.md) - Backend details

## Notes

- Tests use `guest` or test user IDs (no authentication)
- Data persists in DynamoDB (use cleanup.sh to remove)
- Free Tier limits: 1M Lambda requests/month
- Tests are safe to run multiple times
- No cleanup needed (test data is harmless)

---

For more information, see [README.md](../README.md)
