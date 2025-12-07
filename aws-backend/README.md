# AWS Backend for Skin Analyzer

This directory contains the serverless backend implementation using AWS Lambda, API Gateway, and DynamoDB.

## Architecture

```
Frontend (React) → API Gateway → Lambda Functions → DynamoDB
                                      ↓
                                 CloudWatch Logs
```

### Components

1. **quiz_handler** - POST /submit-quiz endpoint
   - Validates quiz answers
   - Saves initial analysis to DynamoDB
   - Asynchronously invokes analyze_quiz
   - Returns analysisId to client

2. **analyze_quiz** - Async processing
   - Rule-based skin analysis algorithm
   - Generates personalized product recommendations
   - Updates DynamoDB with results

3. **get_result** - GET /result/{id} endpoint
   - Returns analysis results
   - Returns 202 (pending) if analysis not complete
   - Returns 200 with recommendations when ready

## Prerequisites

- AWS CLI installed and configured
- Python 3.11+
- Bash shell (Git Bash on Windows)
- AWS account with appropriate permissions

## Deployment

### Quick Deploy

```bash
cd aws-backend
chmod +x deploy.sh
./deploy.sh
```

The script will:
1. Create DynamoDB table (SkinAnalysis)
2. Create IAM role with necessary permissions
3. Package and deploy 3 Lambda functions
4. Create HTTP API Gateway with routes
5. Configure CORS for frontend access
6. Output your API endpoint URL

### Manual Deploy Steps

If the automated script doesn't work, follow these manual steps:

#### 1. Create DynamoDB Table

```bash
aws dynamodb create-table \
    --table-name SkinAnalysis \
    --attribute-definitions AttributeName=analysisId,AttributeType=S \
    --key-schema AttributeName=analysisId,KeyType=HASH \
    --billing-mode PAY_PER_REQUEST \
    --region us-east-1
```

#### 2. Create IAM Role

Create trust policy file:
```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": {"Service": "lambda.amazonaws.com"},
    "Action": "sts:AssumeRole"
  }]
}
```

Create role:
```bash
aws iam create-role \
    --role-name SkinAnalyzerLambdaRole \
    --assume-role-policy-document file://trust-policy.json
```

Attach policies for DynamoDB, Lambda invoke, and CloudWatch Logs (see deploy.sh for full policy).

#### 3. Package Lambda Functions

For each function (quiz_handler, analyze_quiz, get_result):
```bash
cd <function_name>
pip install -r requirements.txt -t ./package
cd package
zip -r ../function.zip .
cd ..
zip -g function.zip app.py
```

#### 4. Deploy Lambda Functions

```bash
aws lambda create-function \
    --function-name skin-analyzer-quiz-handler \
    --runtime python3.11 \
    --role arn:aws:iam::ACCOUNT_ID:role/SkinAnalyzerLambdaRole \
    --handler app.lambda_handler \
    --zip-file fileb://quiz_handler.zip \
    --timeout 30 \
    --environment Variables="{DYNAMODB_TABLE=SkinAnalysis,ANALYZE_FUNCTION_NAME=skin-analyzer-analyze-quiz}"
```

Repeat for other functions.

#### 5. Create API Gateway

```bash
# Create API
aws apigatewayv2 create-api \
    --name skin-analyzer-api \
    --protocol-type HTTP \
    --cors-configuration AllowOrigins="*",AllowMethods="GET,POST,OPTIONS",AllowHeaders="Content-Type"

# Create integrations and routes (see deploy.sh)
```

## Configuration

### Environment Variables

Lambda functions use these environment variables:
- `DYNAMODB_TABLE`: Table name (default: SkinAnalysis)
- `ANALYZE_FUNCTION_NAME`: Name of analyze function (quiz_handler only)

### CORS Configuration

Default CORS allows all origins (`*`). For production:

```bash
aws apigatewayv2 update-api \
    --api-id YOUR_API_ID \
    --cors-configuration AllowOrigins="https://yourdomain.com",AllowMethods="GET,POST,OPTIONS",AllowHeaders="Content-Type"
```

## Testing

### Test POST /submit-quiz

```bash
curl -X POST https://YOUR_API_ID.execute-api.us-east-1.amazonaws.com/prod/submit-quiz \
  -H "Content-Type: application/json" \
  -d '{
    "userId": "guest",
    "answers": {
      "skin-type": "oily",
      "concerns": "acne",
      "routine": "moderate",
      "budget": "mid"
    }
  }'
```

Expected response:
```json
{
  "analysisId": "123e4567-e89b-12d3-a456-426614174000"
}
```

### Test GET /result/{id}

```bash
# Immediately after submit (should return pending)
curl https://YOUR_API_ID.execute-api.us-east-1.amazonaws.com/prod/result/YOUR_ANALYSIS_ID

# After a few seconds (should return results)
curl https://YOUR_API_ID.execute-api.us-east-1.amazonaws.com/prod/result/YOUR_ANALYSIS_ID
```

## Monitoring

### CloudWatch Logs

View logs for each function:
```bash
aws logs tail /aws/lambda/skin-analyzer-quiz-handler --follow
aws logs tail /aws/lambda/skin-analyzer-analyze-quiz --follow
aws logs tail /aws/lambda/skin-analyzer-get-result --follow
```

### DynamoDB Console

View stored analyses:
```bash
aws dynamodb scan --table-name SkinAnalysis
```

## Cleanup

To remove all AWS resources:

```bash
chmod +x cleanup.sh
./cleanup.sh
```

This will delete:
- API Gateway
- Lambda functions
- IAM role and policies
- DynamoDB table
- Local package files

## Cost Estimation

Free Tier eligible:
- Lambda: 1M requests/month free
- DynamoDB: 25 GB storage + 25 WCU/RCU free
- API Gateway: 1M requests/month free (12 months)

Expected costs with moderate usage:
- ~$0-5/month within Free Tier
- No fixed costs (serverless)

## Troubleshooting

### Lambda timeout
- Check CloudWatch logs for errors
- Increase timeout in Lambda configuration

### CORS errors
- Verify API Gateway CORS configuration
- Check browser console for specific error

### DynamoDB errors
- Verify IAM role has DynamoDB permissions
- Check table exists and is active

### Async invoke fails
- Verify analyze_quiz function name matches env var
- Check IAM role has lambda:InvokeFunction permission

## Security Notes

- ⚠️ Default CORS allows all origins (`*`) - restrict for production
- No API authentication implemented - add API keys or Cognito for production
- No rate limiting - consider adding throttling via AWS WAF
- Input validation is basic - add comprehensive sanitization for production
- No secrets in code - use AWS Secrets Manager for sensitive config

### Production Security Checklist

```bash
# 1. Restrict CORS to your domain
aws apigatewayv2 update-api \
  --api-id YOUR_API_ID \
  --cors-configuration AllowOrigins="https://yourdomain.com",AllowMethods="GET,POST,OPTIONS",AllowHeaders="Content-Type"

# 2. Enable CloudWatch alarms
aws cloudwatch put-metric-alarm \
  --alarm-name skin-analyzer-errors \
  --metric-name Errors \
  --namespace AWS/Lambda \
  --statistic Sum \
  --period 300 \
  --threshold 10 \
  --comparison-operator GreaterThanThreshold

# 3. Enable DynamoDB point-in-time recovery
aws dynamodb update-continuous-backups \
  --table-name SkinAnalysis \
  --point-in-time-recovery-specification PointInTimeRecoveryEnabled=true
```

## Next Steps

1. Add API authentication (API Gateway + Cognito)
2. Implement rate limiting (AWS WAF)
3. Add comprehensive error handling
4. Set up CloudWatch alarms for errors/latency
5. Implement data retention policies
6. Add request validation schemas
7. Set up CI/CD pipeline
