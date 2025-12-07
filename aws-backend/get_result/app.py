import json
import boto3
import os
from decimal import Decimal

dynamodb = boto3.resource('dynamodb')
TABLE_NAME = os.environ.get('DYNAMODB_TABLE', 'SkinAnalysis')

# Helper to convert Decimal to native types
def decimal_default(obj):
    if isinstance(obj, Decimal):
        return float(obj)
    raise TypeError

def lambda_handler(event, context):
    """
    GET /result/{analysisId} handler
    Returns analysis results or pending status
    """
    try:
        # Extract analysisId from path parameters
        path_params = event.get('pathParameters', {})
        analysis_id = path_params.get('id')
        
        if not analysis_id:
            return {
                'statusCode': 400,
                'headers': {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*',
                    'Access-Control-Allow-Headers': 'Content-Type',
                    'Access-Control-Allow-Methods': 'GET, OPTIONS'
                },
                'body': json.dumps({
                    'error': 'Missing analysisId parameter'
                })
            }
        
        # Query DynamoDB
        table = dynamodb.Table(TABLE_NAME)
        response = table.get_item(
            Key={'analysisId': analysis_id}
        )
        
        if 'Item' not in response:
            return {
                'statusCode': 404,
                'headers': {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*',
                    'Access-Control-Allow-Headers': 'Content-Type',
                    'Access-Control-Allow-Methods': 'GET, OPTIONS'
                },
                'body': json.dumps({
                    'error': 'Analysis not found'
                })
            }
        
        item = response['Item']
        status = item.get('status', 'pending')
        
        # If still pending, return 202 Accepted
        if status == 'pending' or 'inferredSkinType' not in item:
            return {
                'statusCode': 202,
                'headers': {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*',
                    'Access-Control-Allow-Headers': 'Content-Type',
                    'Access-Control-Allow-Methods': 'GET, OPTIONS'
                },
                'body': json.dumps({
                    'status': 'pending',
                    'message': 'Analysis in progress'
                })
            }
        
        # Return completed results
        result = {
            'analysisId': item['analysisId'],
            'inferredSkinType': item.get('inferredSkinType'),
            'recommendations': item.get('recommendations', []),
            'score': item.get('score', {}),
            'timestamp': item.get('updatedAt', item.get('createdAt')),
            'status': status
        }
        
        return {
            'statusCode': 200,
            'headers': {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Headers': 'Content-Type',
                'Access-Control-Allow-Methods': 'GET, OPTIONS'
            },
            'body': json.dumps(result, default=decimal_default)
        }
        
    except Exception as e:
        print(f"Error in get_result: {str(e)}")
        return {
            'statusCode': 500,
            'headers': {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Headers': 'Content-Type',
                'Access-Control-Allow-Methods': 'GET, OPTIONS'
            },
            'body': json.dumps({
                'error': 'Internal server error',
                'message': str(e)
            })
        }
