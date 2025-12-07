# Skin Analyzer - Quiz-Based Skin Analysis App

A full-stack serverless application that provides personalized skincare recommendations based on a quiz. Built with React (frontend) and AWS serverless architecture (backend).

## 🏗️ Architecture Overview

```
┌─────────────────┐
│  React Frontend │ (Vite + TypeScript + shadcn/ui)
│  (Static S3)    │
└────────┬────────┘
         │ HTTPS
         ▼
┌─────────────────┐
│  API Gateway    │ (HTTP API v2)
│  (CORS enabled) │
└────────┬────────┘
         │
    ┌────┴─────┬──────────────┬─────────────┐
    ▼          ▼              ▼             ▼
┌────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐
│ POST   │ │ Lambda   │ │ Lambda   │ │ GET      │
│/submit │ │  Quiz    │ │ Analyze  │ │/result   │
│ -quiz  │ │ Handler  │ │  Quiz    │ │ /{id}    │
└────────┘ └─────┬────┘ └────┬─────┘ └────┬─────┘
                 │           │            │
                 └───────────┴────────────┘
                             ▼
                    ┌─────────────────┐
                    │   DynamoDB      │
                    │  SkinAnalysis   │
                    └─────────────────┘
```

## ✨ Features

- **Interactive Quiz**: 4-question quiz covering skin type, concerns, routine, and budget
- **Serverless Backend**: AWS Lambda + API Gateway + DynamoDB (Free Tier friendly)
- **Async Processing**: Non-blocking analysis with polling mechanism
- **Mock Mode**: Run frontend locally without AWS backend
- **Rule-Based Recommendations**: Smart product suggestions based on quiz answers
- **Responsive UI**: Beautiful design with animations using shadcn/ui
- **TypeScript**: Full type safety across the stack

## 🚀 Quick Start

### Prerequisites

- Node.js 18+ and npm
- AWS CLI configured (for backend deployment)
- Git

### 1. Clone Repository

```bash
git clone <repository-url>
cd skin-analyzer-magic-main
```

### 2. Install Dependencies

```bash
npm install
```

### 3. Run in Mock Mode (No AWS Required)

```bash
# Copy environment template
cp .env.example .env

# Start development server
npm run dev
```

Open http://localhost:8080 and complete the quiz. Results will use client-side mock recommendations.

### 4. Deploy Backend (Optional - for Full Integration)

```bash
cd aws-backend
chmod +x deploy.sh
./deploy.sh
```

The script will output your API Gateway URL. Copy it and update `.env`:

```bash
# .env
VITE_API_BASE=https://abc123.execute-api.us-east-1.amazonaws.com/prod
```

Restart your dev server:

```bash
npm run dev
```

Now the app will use the real AWS backend!

## 📁 Project Structure

```
skin-analyzer-magic-main/
├── src/
│   ├── pages/
│   │   ├── Index.tsx          # Landing page
│   │   ├── Quiz.tsx           # Quiz flow with API integration
│   │   └── Results.tsx        # Results with polling logic
│   ├── lib/
│   │   ├── api.ts             # API client + mock functions
│   │   └── utils.ts           # Utility functions
│   └── components/            # Reusable UI components
│
├── aws-backend/
│   ├── quiz_handler/          # POST /submit-quiz Lambda
│   │   ├── app.py
│   │   └── requirements.txt
│   ├── analyze_quiz/          # Async analysis Lambda
│   │   ├── app.py
│   │   └── requirements.txt
│   ├── get_result/            # GET /result/{id} Lambda
│   │   ├── app.py
│   │   └── requirements.txt
│   ├── deploy.sh              # Automated deployment
│   ├── cleanup.sh             # Resource cleanup
│   └── README.md              # Backend documentation
│
├── tests/
│   └── manual_test_plan.md    # API test cases with curl
│
├── .env.example               # Environment template
├── package.json
└── README.md                  # This file
```

## 🔧 Configuration

### Environment Variables

Create `.env` file:

```bash
# Leave empty for mock mode (client-only)
VITE_API_BASE=

# Or set to your deployed API Gateway URL
VITE_API_BASE=https://YOUR_API_ID.execute-api.us-east-1.amazonaws.com/prod
```

### Mock Mode vs Backend Mode

**Mock Mode** (VITE_API_BASE not set):
- All processing happens client-side
- Instant results
- Basic recommendations based on answers
- No persistence

**Backend Mode** (VITE_API_BASE set):
- Quiz submitted to AWS
- Async processing with polling
- Smart rule-based recommendations
- Results stored in DynamoDB
- Scalable and production-ready

## 📚 API Documentation

### POST /submit-quiz

Submit quiz answers for analysis.

**Request:**
```json
{
  "userId": "guest",
  "answers": {
    "skin-type": "oily",
    "concerns": "acne",
    "routine": "moderate",
    "budget": "mid"
  }
}
```

**Response:**
```json
{
  "analysisId": "123e4567-e89b-12d3-a456-426614174000"
}
```

### GET /result/{analysisId}

Get analysis results (poll until ready).

**Pending Response (202):**
```json
{
  "status": "pending",
  "message": "Analysis in progress"
}
```

**Completed Response (200):**
```json
{
  "analysisId": "123e4567-...",
  "inferredSkinType": "oily",
  "recommendations": [
    {
      "name": "Gentle Foam Cleanser",
      "type": "Step 1: Pembersih",
      "description": "Membersihkan kotoran...",
      "time": "both",
      "reason": "Cocok untuk kulit berminyak"
    }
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

## 🧪 Testing

### Frontend Testing

```bash
# Development mode
npm run dev

# Production build
npm run build
npm run preview
```

### Backend Testing

See `tests/manual_test_plan.md` for complete test cases.

Quick test:

```bash
# Submit quiz
curl -X POST https://YOUR_API.execute-api.us-east-1.amazonaws.com/prod/submit-quiz \
  -H "Content-Type: application/json" \
  -d '{"userId":"test","answers":{"skin-type":"oily","concerns":"acne","routine":"moderate","budget":"mid"}}'

# Get result (use analysisId from above)
curl https://YOUR_API.execute-api.us-east-1.amazonaws.com/prod/result/YOUR_ANALYSIS_ID
```

## 📦 Deployment

### Frontend Deployment

#### Option 1: Lovable.dev (Automatic)
Project is integrated with Lovable - changes pushed to repo auto-deploy.

#### Option 2: Vercel/Netlify
```bash
npm run build
# Upload dist/ folder
```

#### Option 3: AWS S3 + CloudFront
```bash
npm run build
aws s3 sync dist/ s3://your-bucket-name
```

### Backend Deployment

See `aws-backend/README.md` for detailed instructions.

```bash
cd aws-backend
./deploy.sh
```

**Post-deployment:**
1. Copy API Gateway URL from output
2. Update `.env` with `VITE_API_BASE`
3. Redeploy frontend

## 💰 Cost Estimation

### AWS Free Tier (12 months)
- Lambda: 1M requests/month free
- DynamoDB: 25GB storage + 25 WCU/RCU free  
- API Gateway: 1M requests/month free

**Expected costs:**
- Within Free Tier: $0/month
- Light usage beyond Free Tier: ~$1-5/month
- No fixed costs - pay only for what you use

## 🔒 Security Considerations

Current implementation (development):
- ✅ HTTPS via API Gateway
- ✅ CORS enabled for frontend
- ⚠️ No authentication (public access)
- ⚠️ CORS allows all origins (`*`)
- ⚠️ No rate limiting
- ⚠️ Basic input validation only

**For Production:**
1. Add API Gateway API keys or AWS Cognito auth
2. Restrict CORS to your domain only
3. Implement rate limiting (AWS WAF)
4. Add comprehensive input sanitization
5. Enable CloudWatch alarms
6. Set up DynamoDB point-in-time recovery
7. Use Secrets Manager for sensitive config

## 🛠️ Development

### Frontend Commands

```bash
npm run dev          # Start dev server (port 8080)
npm run build        # Production build
npm run preview      # Preview production build
npm run lint         # Run ESLint
```

### Backend Commands

```bash
cd aws-backend

# Deploy all resources
./deploy.sh

# Remove all resources
./cleanup.sh

# View logs
aws logs tail /aws/lambda/skin-analyzer-quiz-handler --follow

# Update single function
cd quiz_handler
zip -r function.zip .
aws lambda update-function-code \
  --function-name skin-analyzer-quiz-handler \
  --zip-file fileb://function.zip
```

## 🐛 Troubleshooting

### Frontend Issues

**Issue:** "Failed to submit quiz"
- Check if VITE_API_BASE is set correctly
- Verify API Gateway URL is accessible
- Check browser console for CORS errors

**Issue:** Results stuck on "Analyzing..."
- Check backend CloudWatch logs
- Verify Lambda function completed successfully
- Try increasing polling timeout in Results.tsx

### Backend Issues

**Issue:** Lambda timeout
- Check CloudWatch logs for errors
- Increase timeout in Lambda configuration
- Verify DynamoDB is accessible

**Issue:** CORS errors
```bash
# Update CORS configuration
aws apigatewayv2 update-api \
  --api-id YOUR_API_ID \
  --cors-configuration AllowOrigins="*",AllowMethods="GET,POST,OPTIONS"
```

**Issue:** 500 errors
- Check CloudWatch logs for stack traces
- Verify IAM role has necessary permissions
- Test Lambda functions individually in AWS Console

### Common Fixes

```bash
# Restart dev server
npm run dev

# Clear build cache
rm -rf dist/ node_modules/.vite

# Reinstall dependencies
rm -rf node_modules package-lock.json
npm install

# Redeploy backend
cd aws-backend
./cleanup.sh
./deploy.sh
```

## 📖 Additional Documentation

- [Backend Architecture](aws-backend/README.md) - Detailed AWS setup
- [API Test Plan](tests/manual_test_plan.md) - Manual testing guide
- [Component Documentation](src/components/README.md) - UI components

## 🤝 Contributing

1. Fork the repository
2. Create feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open Pull Request

## 📄 License

This project is licensed under the MIT License.

## 🙏 Acknowledgments

- Built with [Vite](https://vitejs.dev/)
- UI components from [shadcn/ui](https://ui.shadcn.com/)
- Icons from [Lucide](https://lucide.dev/)
- AWS Serverless architecture

---

**Questions or Issues?**

Check [Troubleshooting](#-troubleshooting) section or open an issue on GitHub.
