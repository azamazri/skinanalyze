# Troubleshooting Guide

Common issues and solutions for the Skin Analyzer application.

## Table of Contents
1. [Frontend Issues](#frontend-issues)
2. [Backend Issues](#backend-issues)
3. [Deployment Issues](#deployment-issues)
4. [Performance Issues](#performance-issues)
5. [AWS Console Quick Fixes](#aws-console-quick-fixes)

---

## Frontend Issues

### Issue: "npm run dev" fails to start

**Symptoms:**
- Port 8080 already in use
- Dependencies not found

**Solutions:**
```bash
# Check if port is in use
netstat -ano | findstr :8080  # Windows
lsof -i :8080                 # Mac/Linux

# Kill process or change port in vite.config.ts

# Reinstall dependencies
rm -rf node_modules package-lock.json
npm install
```

---

### Issue: Frontend shows "Failed to submit quiz"

**Symptoms:**
- Error appears after clicking "See My Results"
- Console shows network error

**Solutions:**

1. **Check API Base URL:**
```bash
# .env file
cat .env
# Should show: VITE_API_BASE=https://...

# Verify it's loaded in browser console:
console.log(import.meta.env.VITE_API_BASE)
```

2. **Restart dev server after changing .env:**
```bash
# Kill current server (Ctrl+C)
npm run dev
```

3. **Test API directly:**
```bash
curl -X POST "YOUR_API_BASE/submit-quiz" \
  -H "Content-Type: application/json" \
  -d '{"userId":"test","answers":{"skin-type":"oily","concerns":"acne","routine":"moderate","budget":"mid"}}'
```

4. **Check CORS in browser console:**
- Open DevTools → Network tab
- Look for CORS errors
- Should see `Access-Control-Allow-Origin: *` in response headers

---

### Issue: Results page stuck on "Analyzing Your Skin"

**Symptoms:**
- Loading spinner doesn't stop
- No recommendations appear

**Possible Causes & Solutions:**

1. **Backend analysis failed:**
```bash
# Check Lambda logs
aws logs tail /aws/lambda/skin-analyzer-analyze-quiz --follow

# Look for errors or timeouts
```

2. **Polling timeout:**
- Results page polls 12 times (12 × 700ms = 8.4 seconds)
- If analysis takes longer, increase polling attempts in `Results.tsx`:
```typescript
const maxPollingAttempts = 20; // Increase from 12
```

3. **analysisId not passed correctly:**
- Check browser console for analysisId
- Verify it's in sessionStorage or location.state

---

### Issue: TypeScript errors in VS Code

**Symptoms:**
- Red squiggly lines
- "Cannot find module" errors

**Solutions:**
```bash
# Reload VS Code TypeScript server
# In VS Code: Ctrl+Shift+P → "TypeScript: Restart TS Server"

# Regenerate types
npm run dev  # This triggers Vite type checking

# Check tsconfig.json is correct
cat tsconfig.json
```

---

## Backend Issues

### Issue: deploy.sh fails with "Access Denied"

**Symptoms:**
- IAM permission errors
- "User: ... is not authorized to perform: ..."

**Solutions:**

1. **Check AWS credentials:**
```bash
aws sts get-caller-identity
# Should return Account ID, UserId, Arn
```

2. **Verify IAM permissions:**
Required permissions:
- `lambda:CreateFunction`, `lambda:UpdateFunctionCode`
- `dynamodb:CreateTable`, `dynamodb:DescribeTable`
- `iam:CreateRole`, `iam:PutRolePolicy`
- `apigatewayv2:CreateApi`, `apigatewayv2:CreateRoute`
- `logs:CreateLogGroup`

3. **Use admin user temporarily for first deployment:**
```bash
aws configure --profile admin
export AWS_PROFILE=admin
./deploy.sh
```

---

### Issue: Lambda function times out

**Symptoms:**
- CloudWatch logs show "Task timed out after X seconds"
- 500 errors from API

**Solutions:**

1. **Increase Lambda timeout:**
```bash
aws lambda update-function-configuration \
  --function-name skin-analyzer-analyze-quiz \
  --timeout 90  # Increase from 60 to 90 seconds
```

2. **Check for infinite loops in code:**
- Review `analyze_quiz/app.py`
- Add print statements for debugging
- Redeploy with fixes

3. **Monitor execution time:**
```bash
# Check average duration
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Duration \
  --dimensions Name=FunctionName,Value=skin-analyzer-analyze-quiz \
  --start-time 2025-01-01T00:00:00Z \
  --end-time 2025-01-31T23:59:59Z \
  --period 3600 \
  --statistics Average
```

---

### Issue: DynamoDB "Item not found" errors

**Symptoms:**
- GET /result/{id} returns 404
- But quiz submission succeeded

**Possible Causes:**

1. **Wrong region:**
```bash
# Check table exists in correct region
aws dynamodb describe-table --table-name SkinAnalysis --region us-east-1
```

2. **Table name mismatch:**
```bash
# Check Lambda environment variables
aws lambda get-function-configuration \
  --function-name skin-analyzer-quiz-handler \
  --query 'Environment.Variables.DYNAMODB_TABLE'
```

3. **Async invoke failed:**
```bash
# Check quiz_handler logs for invoke errors
aws logs tail /aws/lambda/skin-analyzer-quiz-handler --follow
# Look for: "Failed to invoke analyze function"
```

---

### Issue: CORS errors in browser

**Symptoms:**
- Console shows: "Access to fetch at '...' has been blocked by CORS policy"
- Preflight OPTIONS request fails

**Solutions:**

1. **Verify CORS configuration:**
```bash
aws apigatewayv2 get-api --api-id YOUR_API_ID --query 'CorsConfiguration'
```

2. **Update CORS to allow all origins (dev only):**
```bash
aws apigatewayv2 update-api \
  --api-id YOUR_API_ID \
  --cors-configuration \
    AllowOrigins="*",\
    AllowMethods="GET,POST,OPTIONS",\
    AllowHeaders="Content-Type"
```

3. **For production, restrict to your domain:**
```bash
aws apigatewayv2 update-api \
  --api-id YOUR_API_ID \
  --cors-configuration \
    AllowOrigins="https://yourdomain.com",\
    AllowMethods="GET,POST,OPTIONS",\
    AllowHeaders="Content-Type"
```

---

### Issue: 500 Internal Server Error

**Symptoms:**
- All requests return 500
- CloudWatch shows errors

**Debug Steps:**

1. **Check CloudWatch logs:**
```bash
# View last 20 errors
aws logs filter-log-events \
  --log-group-name /aws/lambda/skin-analyzer-quiz-handler \
  --filter-pattern "ERROR" \
  --max-items 20
```

2. **Test Lambda directly in AWS Console:**
- Go to Lambda console
- Select function
- Click "Test" tab
- Use test event:
```json
{
  "body": "{\"userId\":\"test\",\"answers\":{\"skin-type\":\"oily\",\"concerns\":\"acne\",\"routine\":\"moderate\",\"budget\":\"mid\"}}"
}
```

3. **Common fixes:**
- Missing boto3: Add to requirements.txt and redeploy
- Wrong environment variable: Update in Lambda console
- Code syntax error: Check logs for traceback

---

## Deployment Issues

### Issue: API Gateway URL not working

**Symptoms:**
- curl returns "Could not resolve host"
- URL looks incomplete

**Solutions:**

1. **Get correct API URL:**
```bash
# List APIs
aws apigatewayv2 get-apis --query 'Items[?Name==`skin-analyzer-api`]'

# Get API ID
API_ID=$(aws apigatewayv2 get-apis \
  --query 'Items[?Name==`skin-analyzer-api`].ApiId' \
  --output text)

# Construct URL
echo "https://${API_ID}.execute-api.us-east-1.amazonaws.com/prod"
```

2. **Verify stage is deployed:**
```bash
aws apigatewayv2 get-stages --api-id $API_ID
```

3. **Redeploy stage:**
```bash
aws apigatewayv2 create-deployment --api-id $API_ID --stage-name prod
```

---

### Issue: Lambda shows old code after redeployment

**Symptoms:**
- Changes not reflected
- Old bugs still present

**Solutions:**

1. **Force update:**
```bash
cd aws-backend/quiz_handler
rm -rf package *.zip
pip install -r requirements.txt -t ./package
cd package && zip -r ../function.zip . && cd ..
zip -g function.zip app.py

aws lambda update-function-code \
  --function-name skin-analyzer-quiz-handler \
  --zip-file fileb://function.zip
```

2. **Wait for update to complete:**
```bash
aws lambda get-function \
  --function-name skin-analyzer-quiz-handler \
  --query 'Configuration.LastUpdateStatus'
# Wait until returns "Successful"
```

3. **Verify code version:**
```bash
aws lambda get-function \
  --function-name skin-analyzer-quiz-handler \
  --query 'Configuration.CodeSha256'
# SHA should change after update
```

---

## Performance Issues

### Issue: Slow quiz submission (>2 seconds)

**Possible Causes:**

1. **Cold start (Lambda):**
- First request after 5+ minutes is slow
- Solution: Use Lambda provisioned concurrency (costs extra) or accept cold starts

2. **DynamoDB throttling:**
```bash
# Check throttled requests
aws cloudwatch get-metric-statistics \
  --namespace AWS/DynamoDB \
  --metric-name UserErrors \
  --dimensions Name=TableName,Value=SkinAnalysis \
  --start-time 2025-01-01T00:00:00Z \
  --end-time 2025-01-31T23:59:59Z \
  --period 3600 \
  --statistics Sum
```

3. **Network latency:**
- Test from different locations
- Consider adding CloudFront CDN for API

---

### Issue: Frontend build is too large

**Symptoms:**
- `npm run build` creates 5MB+ files
- Slow page loads

**Solutions:**

1. **Analyze bundle:**
```bash
npm run build
# Check dist/ folder sizes
du -sh dist/*
```

2. **Enable compression:**
- Most hosting (Vercel, Netlify) does this automatically
- For S3: Enable gzip compression

3. **Code splitting already enabled:**
- Vite does this by default
- Check `dist/assets/` for multiple JS chunks

---

## AWS Console Quick Fixes

### Manually Test Lambda Function

1. Go to AWS Lambda Console
2. Select function (e.g., `skin-analyzer-quiz-handler`)
3. Click "Test" tab
4. Create new test event:

**For quiz_handler:**
```json
{
  "body": "{\"userId\":\"console-test\",\"answers\":{\"skin-type\":\"oily\",\"concerns\":\"acne\",\"routine\":\"moderate\",\"budget\":\"mid\"}}"
}
```

**For analyze_quiz:**
```json
{
  "analysisId": "test-12345",
  "answers": {
    "skin-type": "oily",
    "concerns": "acne",
    "routine": "moderate",
    "budget": "mid"
  }
}
```

**For get_result:**
```json
{
  "pathParameters": {
    "id": "test-12345"
  }
}
```

5. Click "Test" and check execution results

---

### View DynamoDB Items

1. Go to DynamoDB Console
2. Click "Tables" → "SkinAnalysis"
3. Click "Explore table items"
4. View recent items
5. Check structure matches expected format

---

### Enable Detailed CloudWatch Metrics

```bash
# Enable Lambda Insights (costs extra)
aws lambda update-function-configuration \
  --function-name skin-analyzer-quiz-handler \
  --layers arn:aws:lambda:us-east-1:580247275435:layer:LambdaInsightsExtension:21

# Enable X-Ray tracing
aws lambda update-function-configuration \
  --function-name skin-analyzer-quiz-handler \
  --tracing-config Mode=Active
```

---

## Emergency Rollback

If everything is broken:

```bash
# 1. Clean up current deployment
cd aws-backend
./cleanup.sh

# 2. Checkout last working commit
git log --oneline
git checkout <working-commit-hash>

# 3. Redeploy
./deploy.sh

# 4. Update frontend .env with new API URL
```

---

## Getting Help

### Useful AWS CLI Commands

```bash
# Check all resources exist
aws lambda list-functions --query 'Functions[?contains(FunctionName, `skin-analyzer`)].FunctionName'
aws apigatewayv2 get-apis --query 'Items[?Name==`skin-analyzer-api`].{Name:Name,Id:ApiId}'
aws dynamodb list-tables --query 'TableNames[?contains(@, `SkinAnalysis`)]'

# Get IAM role details
aws iam get-role --role-name SkinAnalyzerLambdaRole

# View recent CloudWatch logs
aws logs tail /aws/lambda/skin-analyzer-quiz-handler --since 1h

# Check API Gateway stages
aws apigatewayv2 get-stages --api-id YOUR_API_ID
```

### Log Analysis Tips

**Look for these patterns in CloudWatch:**

✅ **Successful request:**
```
START RequestId: abc-123
...
END RequestId: abc-123
REPORT RequestId: abc-123 Duration: 234.56 ms
```

❌ **Failed request:**
```
[ERROR] Exception: ...
Traceback (most recent call last):
  File "/var/task/app.py", line 42, in lambda_handler
    ...
```

❌ **Timeout:**
```
Task timed out after 30.00 seconds
```

### Contact Points

- **AWS Support:** https://console.aws.amazon.com/support
- **GitHub Issues:** Open an issue in the repository
- **Documentation:** See README.md, ARCHITECTURE.md

---

## Still Stuck?

1. Check [manual_test_plan.md](manual_test_plan.md) for test cases
2. Review [ARCHITECTURE.md](../ARCHITECTURE.md) for system design
3. Run E2E test: `./tests/e2e-test.sh <API_URL>`
4. Enable verbose logging in Lambda functions
5. Test each component independently
6. Ask for help on GitHub Issues with:
   - Error messages
   - CloudWatch logs
   - Steps to reproduce
   - Environment details (OS, Node version, AWS region)

Good luck! 🎉
