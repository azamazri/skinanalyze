# Quick Start Guide - Skin Analyzer

Get the Skin Analyzer app running in 5 minutes!

## 🚀 Option 1: Local Development (Mock Mode)

No AWS account needed. Perfect for testing frontend.

```bash
# 1. Clone and install
git clone <repo-url>
cd skin-analyzer-magic-main
npm install

# 2. Run dev server
npm run dev

# 3. Open browser
# Visit: http://localhost:8080
# Complete the quiz and see mock recommendations!
```

✅ **Done!** The app runs entirely client-side with mock data.

---

## ☁️ Option 2: Full Stack with AWS Backend

Get personalized, rule-based recommendations stored in DynamoDB.

### Prerequisites
- AWS account (Free Tier eligible)
- AWS CLI configured (`aws configure`)
- Node.js 18+ installed

### Steps

```bash
# 1. Install frontend dependencies
npm install

# 2. Deploy backend to AWS
cd aws-backend
chmod +x deploy.sh
./deploy.sh

# Wait ~2 minutes for deployment...
# Script will output your API URL like:
# API Endpoint: https://abc123xyz.execute-api.us-east-1.amazonaws.com/prod

# 3. Configure frontend
cd ..
nano .env  # or use your text editor

# Add this line (replace with your actual API URL):
VITE_API_BASE=https://YOUR_API_ID.execute-api.us-east-1.amazonaws.com/prod

# 4. Start frontend
npm run dev

# 5. Test!
# Visit: http://localhost:8080
# Submit quiz → Results come from AWS backend!
```

### Verify Backend Works

```bash
# Test POST endpoint
curl -X POST "https://YOUR_API_ID.execute-api.us-east-1.amazonaws.com/prod/submit-quiz" \
  -H "Content-Type: application/json" \
  -d '{"userId":"test","answers":{"skin-type":"oily","concerns":"acne","routine":"moderate","budget":"mid"}}'

# Should return: {"analysisId":"<uuid>"}

# Test GET endpoint (use analysisId from above)
curl "https://YOUR_API_ID.execute-api.us-east-1.amazonaws.com/prod/result/<analysisId>"

# Should return recommendations after 2-3 seconds
```

---

## 🛠️ Troubleshooting

### Frontend shows "Failed to submit quiz"
- Check `.env` has correct `VITE_API_BASE` URL
- Restart dev server: `npm run dev`
- Check browser console for errors

### Backend deployment fails
- Verify AWS CLI is configured: `aws sts get-caller-identity`
- Check you have necessary IAM permissions
- Try manual cleanup: `cd aws-backend && ./cleanup.sh`
- Then redeploy: `./deploy.sh`

### Results stuck on "Analyzing..."
- Check Lambda logs: `aws logs tail /aws/lambda/skin-analyzer-analyze-quiz --follow`
- Verify all 3 Lambda functions exist in AWS Console
- Test analyze function completed successfully

---

## 📋 What's Next?

- Read full [README.md](../README.md) for detailed architecture
- Review [test plan](../tests/manual_test_plan.md) for API testing
- Check [aws-backend/README.md](aws-backend/README.md) for deployment details
- Deploy to production (Vercel/Netlify for frontend)

---

## 🧹 Cleanup AWS Resources

When done testing:

```bash
cd aws-backend
./cleanup.sh
# Confirm with 'yes' to delete all AWS resources
```

This removes:
- API Gateway
- Lambda functions (3)
- IAM role
- DynamoDB table

**Cost:** $0 within AWS Free Tier limits!

---

## 💡 Tips

1. **Free Tier Friendly:** Whole setup uses ~$0-1/month with light usage
2. **Mock Mode First:** Always test frontend in mock mode before deploying backend
3. **Check Logs:** Use CloudWatch logs for debugging backend issues
4. **CORS Issues:** If frontend can't reach backend, check CORS config in API Gateway
5. **Production Deploy:** Remember to restrict CORS from `*` to your actual domain

---

Need help? Check the troubleshooting sections in main README.md!
