#!/bin/bash

# AWS Cleanup Script for Skin Analyzer
# WARNING: This will delete all resources created by deploy.sh

set -e

REGION="us-east-1"
TABLE_NAME="SkinAnalysis"
ROLE_NAME="SkinAnalyzerLambdaRole"
API_NAME="skin-analyzer-api"

echo "================================================"
echo "Cleaning up Skin Analyzer AWS Resources"
echo "WARNING: This will delete all resources!"
echo "================================================"

read -p "Are you sure you want to continue? (yes/no): " confirm
if [ "$confirm" != "yes" ]; then
    echo "Cleanup cancelled"
    exit 0
fi

# Delete API Gateway
echo ""
echo "[1/5] Deleting API Gateway"
API_ID=$(aws apigatewayv2 get-apis --region $REGION --query "Items[?Name=='$API_NAME'].ApiId" --output text)
if [ ! -z "$API_ID" ]; then
    aws apigatewayv2 delete-api --api-id $API_ID --region $REGION
    echo "API Gateway deleted"
else
    echo "API Gateway not found"
fi

# Delete Lambda functions
echo ""
echo "[2/5] Deleting Lambda functions"
aws lambda delete-function --function-name skin-analyzer-quiz-handler --region $REGION 2>/dev/null || echo "quiz-handler not found"
aws lambda delete-function --function-name skin-analyzer-analyze-quiz --region $REGION 2>/dev/null || echo "analyze-quiz not found"
aws lambda delete-function --function-name skin-analyzer-get-result --region $REGION 2>/dev/null || echo "get-result not found"
echo "Lambda functions deleted"

# Delete IAM role and policy
echo ""
echo "[3/5] Deleting IAM role"
aws iam delete-role-policy --role-name $ROLE_NAME --policy-name SkinAnalyzerPolicy 2>/dev/null || true
aws iam delete-role --role-name $ROLE_NAME 2>/dev/null || echo "Role not found"
echo "IAM role deleted"

# Delete DynamoDB table
echo ""
echo "[4/5] Deleting DynamoDB table"
aws dynamodb delete-table --table-name $TABLE_NAME --region $REGION 2>/dev/null || echo "Table not found"
echo "DynamoDB table deleted"

# Cleanup local files
echo ""
echo "[5/5] Cleaning up local files"
rm -rf quiz_handler/package quiz_handler/quiz_handler.zip
rm -rf analyze_quiz/package analyze_quiz/analyze_quiz.zip
rm -rf get_result/package get_result/get_result.zip
echo "Local cleanup complete"

echo ""
echo "================================================"
echo "Cleanup Complete!"
echo "================================================"
