import json
import boto3
import os
from datetime import datetime
from decimal import Decimal

dynamodb = boto3.resource('dynamodb')
TABLE_NAME = os.environ.get('DYNAMODB_TABLE', 'SkinAnalysis')

# Rule-based scoring and recommendation logic
SKIN_TYPE_MAPPING = {
    'oily': {
        'description': 'Kulit berminyak',
        'characteristics': ['pori besar', 'produksi sebum berlebih', 'rawan jerawat']
    },
    'dry': {
        'description': 'Kulit kering',
        'characteristics': ['kulit kencang', 'bersisik', 'dehidrasi']
    },
    'combination': {
        'description': 'Kulit kombinasi',
        'characteristics': ['T-zone berminyak', 'pipi kering', 'pori tidak merata']
    },
    'normal': {
        'description': 'Kulit normal',
        'characteristics': ['seimbang', 'tekstur halus', 'sedikit masalah']
    }
}

CONCERNS_PRODUCTS = {
    'acne': {
        'key_ingredient': 'Salicylic Acid',
        'product': 'BHA Exfoliating Serum',
        'description': 'Membersihkan pori dan mengurangi jerawat'
    },
    'aging': {
        'key_ingredient': 'Retinol',
        'product': 'Retinol Renewal Serum',
        'description': 'Merangsang regenerasi sel untuk kulit awet muda'
    },
    'pigmentation': {
        'key_ingredient': 'Vitamin C',
        'product': 'Vitamin C Brightening Serum',
        'description': 'Mencerahkan dan meratakan warna kulit'
    },
    'sensitivity': {
        'key_ingredient': 'Centella Asiatica',
        'product': 'Calming Relief Serum',
        'description': 'Menenangkan kemerahan dan iritasi'
    }
}

def calculate_score(answers):
    """Calculate skin score based on answers"""
    score = {
        'hydration': 50,
        'oil_control': 50,
        'sensitivity': 50,
        'aging_prevention': 50
    }
    
    skin_type = answers.get('skin-type', 'normal')
    concerns = answers.get('concerns', 'acne')
    
    # Adjust scores based on skin type
    if skin_type == 'oily':
        score['oil_control'] = 30
        score['hydration'] = 60
    elif skin_type == 'dry':
        score['oil_control'] = 70
        score['hydration'] = 30
    elif skin_type == 'combination':
        score['oil_control'] = 45
        score['hydration'] = 45
    
    # Adjust based on concerns
    if concerns == 'aging':
        score['aging_prevention'] = 30
    elif concerns == 'sensitivity':
        score['sensitivity'] = 30
    
    return score

def generate_recommendations(answers):
    """Generate product recommendations based on quiz answers"""
    skin_type = answers.get('skin-type', 'normal')
    concerns = answers.get('concerns', 'acne')
    routine = answers.get('routine', 'moderate')
    budget = answers.get('budget', 'mid')
    
    recommendations = []
    
    # Step 1: Cleanser (always included)
    cleanser_type = "Foam" if skin_type in ['oily', 'combination'] else "Cream"
    recommendations.append({
        'name': f'Gentle {cleanser_type} Cleanser',
        'type': 'Step 1: Pembersih',
        'description': f'Membersihkan kotoran tanpa menghilangkan kelembaban alami',
        'time': 'both',
        'reason': f'Cocok untuk kulit {SKIN_TYPE_MAPPING[skin_type]["description"].lower()}'
    })
    
    # Step 2: Toner
    toner_type = "Hydrating" if skin_type in ['dry', 'normal'] else "Balancing"
    recommendations.append({
        'name': f'{toner_type} Essence Toner',
        'type': 'Step 2: Toner',
        'description': 'Menyeimbangkan pH dan mempersiapkan kulit menyerap produk',
        'time': 'both',
        'reason': 'Meningkatkan efektivitas produk berikutnya'
    })
    
    # Step 3: Treatment serum based on concerns
    concern_product = CONCERNS_PRODUCTS.get(concerns, CONCERNS_PRODUCTS['acne'])
    serum_time = 'evening' if concerns == 'aging' else 'morning'
    recommendations.append({
        'name': concern_product['product'],
        'type': 'Step 3: Serum Treatment',
        'description': concern_product['description'],
        'time': serum_time,
        'reason': f'Mengatasi masalah {concerns} dengan {concern_product["key_ingredient"]}'
    })
    
    # Step 4: Moisturizer
    if routine in ['moderate', 'extensive']:
        moisturizer_type = "Rich Cream" if skin_type == 'dry' else "Lightweight Gel"
        recommendations.append({
            'name': f'{moisturizer_type} Moisturizer',
            'type': 'Step 4: Pelembab',
            'description': 'Mengunci hidrasi dan memperkuat skin barrier',
            'time': 'both',
            'reason': f'Tekstur {moisturizer_type.lower()} sesuai kulit Anda'
        })
    
    # Step 5: Sunscreen (always for morning)
    if routine in ['moderate', 'extensive']:
        recommendations.append({
            'name': 'Invisible Shield SPF 50+ PA++++',
            'type': 'Step 5: Sunscreen',
            'description': 'Perlindungan broad spectrum tanpa white cast',
            'time': 'morning',
            'reason': 'Proteksi UV sangat penting untuk mencegah penuaan dan hiperpigmentasi'
        })
    
    # Optional: Night treatment for extensive routine
    if routine == 'extensive' and concerns in ['aging', 'pigmentation']:
        recommendations.append({
            'name': 'Overnight Recovery Mask',
            'type': 'Step Extra: Night Treatment',
            'description': 'Intensive repair saat tidur untuk hasil maksimal',
            'time': 'evening',
            'reason': 'Tambahan perawatan intensif untuk hasil optimal'
        })
    
    return recommendations

def lambda_handler(event, context):
    """
    Analyze quiz Lambda - invoked async by quiz_handler
    Performs rule-based analysis and updates DynamoDB
    """
    try:
        # Parse input
        if isinstance(event, str):
            event = json.loads(event)
        
        analysis_id = event.get('analysisId')
        answers = event.get('answers', {})
        
        if not analysis_id or not answers:
            print(f"Invalid event: {event}")
            return {'statusCode': 400, 'body': 'Invalid input'}
        
        print(f"Analyzing quiz for analysisId: {analysis_id}")
        
        # Calculate score
        score = calculate_score(answers)
        
        # Determine inferred skin type (could be different from self-reported)
        inferred_skin_type = answers.get('skin-type', 'normal')
        
        # Generate recommendations
        recommendations = generate_recommendations(answers)
        
        # Update DynamoDB
        table = dynamodb.Table(TABLE_NAME)
        timestamp = datetime.utcnow().isoformat()
        
        table.update_item(
            Key={'analysisId': analysis_id},
            UpdateExpression='SET score = :score, inferredSkinType = :skinType, recommendations = :recs, #status = :status, updatedAt = :updated',
            ExpressionAttributeNames={
                '#status': 'status'
            },
            ExpressionAttributeValues={
                ':score': score,
                ':skinType': inferred_skin_type,
                ':recs': recommendations,
                ':status': 'completed',
                ':updated': timestamp
            }
        )
        
        print(f"Analysis completed for {analysis_id}: {inferred_skin_type}, {len(recommendations)} recommendations")
        
        return {
            'statusCode': 200,
            'body': json.dumps({
                'analysisId': analysis_id,
                'status': 'completed'
            })
        }
        
    except Exception as e:
        print(f"Error in analyze_quiz: {str(e)}")
        # Try to mark as failed in DB
        try:
            if 'analysis_id' in locals():
                table = dynamodb.Table(TABLE_NAME)
                table.update_item(
                    Key={'analysisId': analysis_id},
                    UpdateExpression='SET #status = :status, errorMessage = :error',
                    ExpressionAttributeNames={'#status': 'status'},
                    ExpressionAttributeValues={
                        ':status': 'failed',
                        ':error': str(e)
                    }
                )
        except:
            pass
        
        return {
            'statusCode': 500,
            'body': json.dumps({'error': str(e)})
        }
