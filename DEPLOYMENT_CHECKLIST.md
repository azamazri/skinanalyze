# Deployment Checklist

Use this checklist to ensure proper deployment of the Skin Analyzer application.

## Pre-Deployment

### AWS Account Setup
- [ ] AWS account created
- [ ] AWS CLI installed and configured (`aws configure`)
- [ ] IAM user has necessary permissions (Lambda, API Gateway, DynamoDB, IAM)
- [ ] Verify AWS credentials: `aws sts get-caller-identity`

### Local Development
- [ ] Node.js 18+ installed
- [ ] Repository cloned
- [ ] Dependencies installed: `npm install`
- [ ] Frontend works in mock mode: `npm run dev`
- [ ] Quiz completes and shows results

## Backend Deployment

### Deploy Infrastructure
- [ ] Navigate to backend: `cd aws-backend`
- [ ] Make deploy script executable: `chmod +x deploy.sh`
- [ ] Run deployment: `./deploy.sh`
- [ ] Deployment completed without errors
- [ ] API Gateway URL captured from output

### Verify Backend Resources
- [ ] DynamoDB table `SkinAnalysis` created
- [ ] IAM role `SkinAnalyzerLambdaRole` created
- [ ] Lambda function `skin-analyzer-quiz-handler` deployed
- [ ] Lambda function `skin-analyzer-analyze-quiz` deployed
- [ ] Lambda function `skin-analyzer-get-result` deployed
- [ ] API Gateway `skin-analyzer-api` created
- [ ] API stage `prod` deployed

### Test Backend
- [ ] Run E2E test: `cd ../tests && chmod +x e2e-test.sh && ./e2e-test.sh <API_URL>`
- [ ] All E2E tests passed
- [ ] Manual curl test successful (see `tests/manual_test_plan.md`)
- [ ] CloudWatch logs show no errors

## Frontend Configuration

### Update Environment
- [ ] Copy API URL from backend deployment
- [ ] Update `.env` file with `VITE_API_BASE=<API_URL>`
- [ ] Restart development server
- [ ] Test full flow: Quiz → Submit → Results with real recommendations

### Build Frontend
- [ ] Production build successful: `npm run build`
- [ ] Preview build works: `npm run preview`
- [ ] No TypeScript errors
- [ ] No console errors in browser

## Production Deployment

### Frontend Hosting (Choose One)

#### Option A: Vercel
- [ ] Connect GitHub repository to Vercel
- [ ] Add environment variable `VITE_API_BASE`
- [ ] Deploy and verify

#### Option B: Netlify
- [ ] Connect repository or upload `dist/` folder
- [ ] Configure environment variables
- [ ] Deploy and verify

#### Option C: AWS S3 + CloudFront
- [ ] Create S3 bucket
- [ ] Configure bucket for static website hosting
- [ ] Upload `dist/` folder: `aws s3 sync dist/ s3://bucket-name`
- [ ] Create CloudFront distribution (optional)
- [ ] Update DNS

### Security Hardening
- [ ] Restrict CORS to production domain only
- [ ] Enable CloudWatch alarms for Lambda errors
- [ ] Enable DynamoDB point-in-time recovery
- [ ] Review IAM role permissions (principle of least privilege)
- [ ] Consider adding API Gateway API keys or AWS Cognito
- [ ] Set up AWS WAF for rate limiting (optional)

## Post-Deployment Verification

### Functionality Testing
- [ ] Visit production URL
- [ ] Complete quiz from start to finish
- [ ] Verify recommendations load correctly
- [ ] Test with multiple skin types
- [ ] Test on mobile device
- [ ] Test on different browsers (Chrome, Firefox, Safari)

### Performance Testing
- [ ] Page load time < 3 seconds
- [ ] Quiz submission response < 1 second
- [ ] Analysis completion < 5 seconds
- [ ] No console errors or warnings

### Monitoring Setup
- [ ] CloudWatch logs accessible
- [ ] Lambda metrics dashboard created
- [ ] DynamoDB metrics monitored
- [ ] API Gateway metrics reviewed

## Documentation

- [ ] README.md updated with production URL
- [ ] Team members have access to AWS console
- [ ] CloudWatch log groups documented
- [ ] Deployment process documented
- [ ] Rollback procedure documented

## Cost Optimization

- [ ] Verify resources within Free Tier limits
- [ ] Set up AWS Budget alerts
- [ ] Review Lambda timeout settings (shorter = cheaper)
- [ ] Consider Lambda reserved concurrency if needed
- [ ] DynamoDB on-demand pricing appropriate for usage

## Rollback Plan

### If Issues Occur:
- [ ] Frontend: Revert to previous Vercel/Netlify deployment
- [ ] Backend: Run `./cleanup.sh` then redeploy from known good commit
- [ ] Database: Restore from DynamoDB backup if needed

## Optional Enhancements

- [ ] Add Google Analytics or similar
- [ ] Implement user authentication
- [ ] Add email notifications for completed analyses
- [ ] Set up CI/CD pipeline (GitHub Actions)
- [ ] Add A/B testing for quiz questions
- [ ] Implement product recommendation ranking algorithm
- [ ] Add user feedback mechanism
- [ ] Create admin dashboard

---

## Deployment Complete! 🎉

**Frontend URL:** ________________________

**Backend API URL:** ________________________

**Deployed by:** ________________________

**Date:** ________________________

**Notes:**
_________________________________________________________________
_________________________________________________________________
_________________________________________________________________

