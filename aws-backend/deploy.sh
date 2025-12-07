#!/bin/bash

# AWS Deployment Script for Skin Analyzer
# Prerequisites: AWS CLI configured with appropriate credentials

set -e

# Configuration
REGION="ap-southeast-1"
TABLE_NAME="SkinAnalysis"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
ROLE_NAME="SkinAnalyzerLambdaRole"
API_NAME="skin-analyzer-api"

echo "================================================"
echo "Deploying Skin Analyzer to AWS"
echo "Region: $REGION"
echo "Account ID: $ACCOUNT_ID"
echo "================================================"

# Step 1: Create DynamoDB Table
echo ""
echo "[1/7] Creating DynamoDB table: $TABLE_NAME"
if aws dynamodb describe-table --table-name $TABLE_NAME --region $REGION 2>/dev/null; then
    echo "Table already exists, skipping creation"
else
    aws dynamodb create-table \
        --table-name $TABLE_NAME \
        --attribute-definitions AttributeName=analysisId,AttributeType=S \
        --key-schema AttributeName=analysisId,KeyType=HASH \
        --billing-mode PAY_PER_REQUEST \
        --region $REGION
    echo "Waiting for table to be active..."
    aws dynamodb wait table-exists --table-name $TABLE_NAME --region $REGION
    echo "Table created successfully"
fi

# Step 2: Create IAM Role for Lambda
echo ""
echo "[2/7] Creating IAM role: $ROLE_NAME"

# Create trust policy
cat > /tmp/trust-policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "lambda.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
EOF

# Create role
if aws iam get-role --role-name $ROLE_NAME 2>/dev/null; then
    echo "Role already exists"
else
    aws iam create-role \
        --role-name $ROLE_NAME \
        --assume-role-policy-document file:///tmp/trust-policy.json
fi

# Create inline policy for DynamoDB and Lambda invoke
cat > /tmp/lambda-policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "dynamodb:PutItem",
        "dynamodb:GetItem",
        "dynamodb:UpdateItem",
        "dynamodb:Query"
      ],
      "Resource": "arn:aws:dynamodb:${REGION}:${ACCOUNT_ID}:table/${TABLE_NAME}"
    },
    {
      "Effect": "Allow",
      "Action": [
        "lambda:InvokeFunction"
      ],
      "Resource": "arn:aws:lambda:${REGION}:${ACCOUNT_ID}:function:skin-analyzer-*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "logs:CreateLogGroup",
        "logs:CreateLogStream",
        "logs:PutLogEvents"
      ],
      "Resource": "arn:aws:logs:${REGION}:${ACCOUNT_ID}:*"
    }
  ]
}
EOF

aws iam put-role-policy \
    --role-name $ROLE_NAME \
    --policy-name SkinAnalyzerPolicy \
    --policy-document file:///tmp/lambda-policy.json

echo "Waiting for IAM role to propagate..."
sleep 10

ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${ROLE_NAME}"

# Step 3: Package and Deploy Lambda Functions
echo ""
echo "[3/7] Packaging Lambda functions"

# Note: this script assumes you run it from the aws-backend/ directory
# Each lambda folder should contain app.py and requirements.txt

# Package quiz_handler
echo "Packaging quiz_handler..."
if [ -d "quiz_handler" ]; then
  pushd quiz_handler > /dev/null
  # clean old package dir if exists
  rm -rf package
  mkdir -p package
  if [ -f requirements.txt ]; then
    pip install -r requirements.txt -t ./package 2>/dev/null || true
  fi
  pushd package > /dev/null
  zip -r ../quiz_handler.zip . > /dev/null || true
  popd > /dev/null
  # include application code
  zip -g quiz_handler.zip app.py > /dev/null || true
  # remove temporary package folder to keep repo clean
  rm -rf package
  popd > /dev/null
else
  echo "ERROR: quiz_handler folder not found. Aborting."
  exit 1
fi

# Package analyze_quiz
echo "Packaging analyze_quiz..."
if [ -d "analyze_quiz" ]; then
  pushd analyze_quiz > /dev/null
  rm -rf package
  mkdir -p package
  if [ -f requirements.txt ]; then
    pip install -r requirements.txt -t ./package 2>/dev/null || true
  fi
  pushd package > /dev/null
  zip -r ../analyze_quiz.zip . > /dev/null || true
  popd > /dev/null
  zip -g analyze_quiz.zip app.py > /dev/null || true
  rm -rf package
  popd > /dev/null
else
  echo "ERROR: analyze_quiz folder not found. Aborting."
  exit 1
fi

# Package get_result
echo "Packaging get_result..."
if [ -d "get_result" ]; then
  pushd get_result > /dev/null
  rm -rf package
  mkdir -p package
  if [ -f requirements.txt ]; then
    pip install -r requirements.txt -t ./package 2>/dev/null || true
  fi
  pushd package > /dev/null
  zip -r ../get_result.zip . > /dev/null || true
  popd > /dev/null
  zip -g get_result.zip app.py > /dev/null || true
  rm -rf package
  popd > /dev/null
else
  echo "ERROR: get_result folder not found. Aborting."
  exit 1
fi

echo "Lambda packages created"

# Step 4: Deploy Lambda Functions
echo ""
echo "[4/7] Deploying Lambda functions"

# Deploy quiz_handler
if aws lambda get-function --function-name skin-analyzer-quiz-handler --region $REGION 2>/dev/null; then
    echo "Updating quiz_handler..."
    aws lambda update-function-code \
        --function-name skin-analyzer-quiz-handler \
        --zip-file fileb://quiz_handler/quiz_handler.zip \
        --region $REGION
else
    echo "Creating quiz_handler..."
    aws lambda create-function \
        --function-name skin-analyzer-quiz-handler \
        --runtime python3.11 \
        --role $ROLE_ARN \
        --handler app.lambda_handler \
        --zip-file fileb://quiz_handler/quiz_handler.zip \
        --timeout 30 \
        --environment Variables="{DYNAMODB_TABLE=$TABLE_NAME,ANALYZE_FUNCTION_NAME=skin-analyzer-analyze-quiz}" \
        --region $REGION
fi

# Deploy analyze_quiz
if aws lambda get-function --function-name skin-analyzer-analyze-quiz --region $REGION 2>/dev/null; then
    echo "Updating analyze_quiz..."
    aws lambda update-function-code \
        --function-name skin-analyzer-analyze-quiz \
        --zip-file fileb://analyze_quiz/analyze_quiz.zip \
        --region $REGION
else
    echo "Creating analyze_quiz..."
    aws lambda create-function \
        --function-name skin-analyzer-analyze-quiz \
        --runtime python3.11 \
        --role $ROLE_ARN \
        --handler app.lambda_handler \
        --zip-file fileb://analyze_quiz/analyze_quiz.zip \
        --timeout 60 \
        --environment Variables="{DYNAMODB_TABLE=$TABLE_NAME}" \
        --region $REGION
fi

# Deploy get_result
if aws lambda get-function --function-name skin-analyzer-get-result --region $REGION 2>/dev/null; then
    echo "Updating get_result..."
    aws lambda update-function-code \
        --function-name skin-analyzer-get-result \
        --zip-file fileb://get_result/get_result.zip \
        --region $REGION
else
    echo "Creating get_result..."
    aws lambda create-function \
        --function-name skin-analyzer-get-result \
        --runtime python3.11 \
        --role $ROLE_ARN \
        --handler app.lambda_handler \
        --zip-file fileb://get_result/get_result.zip \
        --timeout 30 \
        --environment Variables="{DYNAMODB_TABLE=$TABLE_NAME}" \
        --region $REGION
fi

echo "Lambda functions deployed"

# Step 5: Create API Gateway HTTP API
echo ""
echo "[5/7] Creating API Gateway"

# Check if API exists
API_ID=$(aws apigatewayv2 get-apis --region $REGION --query "Items[?Name=='$API_NAME'].ApiId" --output text)

if [ -z "$API_ID" ]; then
    echo "Creating new API..."
    API_ID=$(aws apigatewayv2 create-api \
        --name $API_NAME \
        --protocol-type HTTP \
        --cors-configuration AllowOrigins="*",AllowMethods="GET,POST,OPTIONS",AllowHeaders="Content-Type" \
        --region $REGION \
        --query ApiId --output text)
    echo "API created with ID: $API_ID"
else
    echo "API already exists with ID: $API_ID"
fi

# Step 6: Create Integrations and Routes
echo ""
echo "[6/7] Creating API routes and integrations"

# Create integrations for each Lambda
QUIZ_ARN="arn:aws:lambda:${REGION}:${ACCOUNT_ID}:function:skin-analyzer-quiz-handler"
ANALYZE_ARN="arn:aws:lambda:${REGION}:${ACCOUNT_ID}:function:skin-analyzer-analyze-quiz"
RESULT_ARN="arn:aws:lambda:${REGION}:${ACCOUNT_ID}:function:skin-analyzer-get-result"

# Quiz handler integration
QUIZ_INTEGRATION_ID=$(aws apigatewayv2 create-integration \
    --api-id $API_ID \
    --integration-type AWS_PROXY \
    --integration-uri $QUIZ_ARN \
    --payload-format-version 2.0 \
    --region $REGION \
    --query IntegrationId --output text)

# Get result integration
RESULT_INTEGRATION_ID=$(aws apigatewayv2 create-integration \
    --api-id $API_ID \
    --integration-type AWS_PROXY \
    --integration-uri $RESULT_ARN \
    --payload-format-version 2.0 \
    --region $REGION \
    --query IntegrationId --output text)

# Create routes
aws apigatewayv2 create-route \
    --api-id $API_ID \
    --route-key "POST /submit-quiz" \
    --target integrations/$QUIZ_INTEGRATION_ID \
    --region $REGION || echo "Route already exists"

aws apigatewayv2 create-route \
    --api-id $API_ID \
    --route-key "GET /result/{id}" \
    --target integrations/$RESULT_INTEGRATION_ID \
    --region $REGION || echo "Route already exists"

# Grant API Gateway permission to invoke Lambda
aws lambda add-permission \
    --function-name skin-analyzer-quiz-handler \
    --statement-id apigateway-invoke-quiz \
    --action lambda:InvokeFunction \
    --principal apigateway.amazonaws.com \
    --source-arn "arn:aws:execute-api:${REGION}:${ACCOUNT_ID}:${API_ID}/*/*" \
    --region $REGION 2>/dev/null || echo "Permission already exists"

aws lambda add-permission \
    --function-name skin-analyzer-get-result \
    --statement-id apigateway-invoke-result \
    --action lambda:InvokeFunction \
    --principal apigateway.amazonaws.com \
    --source-arn "arn:aws:execute-api:${REGION}:${ACCOUNT_ID}:${API_ID}/*/*" \
    --region $REGION 2>/dev/null || echo "Permission already exists"

# Step 7: Deploy API stage
echo ""
echo "[7/7] Deploying API stage"

# Create or update stage
STAGE_NAME="prod"
aws apigatewayv2 create-stage \
    --api-id $API_ID \
    --stage-name $STAGE_NAME \
    --auto-deploy \
    --region $REGION 2>/dev/null || echo "Stage already exists"

# Get API endpoint
API_ENDPOINT="https://${API_ID}.execute-api.${REGION}.amazonaws.com/${STAGE_NAME}"

echo ""
echo "================================================"
echo "Deployment Complete!"
echo "================================================"
echo ""
echo "API Endpoint: $API_ENDPOINT"
echo ""
echo "Update your .env file with:"
echo "VITE_API_BASE=$API_ENDPOINT"
echo ""
echo "Test endpoints:"
echo "  POST $API_ENDPOINT/submit-quiz"
echo "  GET  $API_ENDPOINT/result/{analysisId}"
echo ""
echo "Note: CORS is configured for all origins (*)"
echo "For production, update CORS to allow only your domain"
echo "================================================"

# Cleanup temporary files
rm -f /tmp/trust-policy.json /tmp/lambda-policy.json
