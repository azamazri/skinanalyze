import json
import boto3
import uuid
import os
from datetime import datetime
from decimal import Decimal

dynamodb = boto3.resource('dynamodb')
lambda_client = boto3.client('lambda')

TABLE_NAME = os.environ.get('DYNAMODB_TABLE', 'SkinAnalysis')
ANALYZE_FUNCTION = os.environ.get('ANALYZE_FUNCTION_NAME', 'skin-analyzer-analyze-quiz')

def lambda_handler(event, context):
    """
    POST /submit-quiz handler
    Validates input, saves initial item to DynamoDB, invokes analyze_quiz async
    """
    try:
        # Parse request body
        if isinstance(event.get('body'), str):
            body = json.loads(event['body'])
        else:
            body = event.get('body', {})
        
        # Validate required fields
        if 'userId' not in body or 'answers' not in body:
            return {
                'statusCode': 400,
                'headers': {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*',
                    'Access-Control-Allow-Headers': 'Content-Type',
                    'Access-Control-Allow-Methods': 'POST, OPTIONS'
                },
                'body': json.dumps({
                    'error': 'Missing required fields: userId and answers'
                })
            }
        
        user_id = body['userId']
        answers = body['answers']
        
        # Validate answers structure
        required_keys = ['skin-type', 'concerns', 'routine', 'budget']
        for key in required_keys:
            if key not in answers:
                return {
                    'statusCode': 400,
                    'headers': {
                        'Content-Type': 'application/json',
                        'Access-Control-Allow-Origin': '*',
                        'Access-Control-Allow-Headers': 'Content-Type',
                        'Access-Control-Allow-Methods': 'POST, OPTIONS'
                    },
                    'body': json.dumps({
                        'error': f'Missing required answer key: {key}'
                    })
                }
        
        # Generate unique analysis ID
        analysis_id = str(uuid.uuid4())
        
        # Save initial item to DynamoDB
        table = dynamodb.Table(TABLE_NAME)
        timestamp = datetime.utcnow().isoformat()
        
        table.put_item(
            Item={
                'analysisId': analysis_id,
                'userId': user_id,
                'quizAnswers': answers,
                'status': 'pending',
                'createdAt': timestamp,
                'updatedAt': timestamp
            }
        )
        
        # Invoke analyze_quiz Lambda asynchronously
        try:
            lambda_client.invoke(
                FunctionName=ANALYZE_FUNCTION,
                InvocationType='Event',  # Async
                Payload=json.dumps({
                    'analysisId': analysis_id,
                    'answers': answers
                })
            )
        except Exception as e:
            print(f"Warning: Failed to invoke analyze function: {str(e)}")
            # Don't fail the request - analysis can be retried
        
        # Return analysis ID to client
        return {
            'statusCode': 200,
            'headers': {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Headers': 'Content-Type',
                'Access-Control-Allow-Methods': 'POST, OPTIONS'
            },
            'body': json.dumps({
                'analysisId': analysis_id
            })
        }
        
    except Exception as e:
        print(f"Error in quiz_handler: {str(e)}")
        return {
            'statusCode': 500,
            'headers': {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Headers': 'Content-Type',
                'Access-Control-Allow-Methods': 'POST, OPTIONS'
            },
            'body': json.dumps({
                'error': 'Internal server error',
                'message': str(e)
            })
        }
