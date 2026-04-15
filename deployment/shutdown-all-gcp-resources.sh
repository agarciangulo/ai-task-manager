#!/bin/bash

# ============================================================
# EMERGENCY SHUTDOWN: Stop ALL Google Cloud resources to halt billing
# Project: ai-task-manager-prod
# Region: us-central1
# ============================================================
#
# This script will delete/stop every GCP resource deployed by
# this project's deployment scripts. Run each section one at a
# time if you prefer, or run the whole script at once.
#
# PREREQUISITE: Install gcloud CLI first if not installed:
#   https://cloud.google.com/sdk/docs/install
#   Then run: gcloud auth login
# ============================================================

set -e

PROJECT_ID="${PROJECT_ID:?Set PROJECT_ID to your GCP project ID before running}"
REGION="us-central1"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${RED}🛑 EMERGENCY GCP RESOURCE SHUTDOWN${NC}"
echo "========================================"
echo "Project: $PROJECT_ID"
echo "Region:  $REGION"
echo ""
echo "This will DELETE all billable GCP resources for this project."
echo "Press Enter to continue or Ctrl+C to cancel..."
read

# Set project
gcloud config set project $PROJECT_ID

# -------------------------------------------------------
# 1. CLOUD SCHEDULER JOBS (these trigger Cloud Run services)
#    Cost: ~$0.10/job/month, but they CAUSE Cloud Run charges
# -------------------------------------------------------
echo -e "\n${YELLOW}[1/7] Deleting Cloud Scheduler jobs...${NC}"
gcloud scheduler jobs delete gmail-processor-scheduler --location=$REGION --quiet 2>/dev/null && echo "  ✅ Deleted gmail-processor-scheduler" || echo "  ⏭️  gmail-processor-scheduler not found"
gcloud scheduler jobs delete gmail-processor-scheduler-safe --location=$REGION --quiet 2>/dev/null && echo "  ✅ Deleted gmail-processor-scheduler-safe" || echo "  ⏭️  gmail-processor-scheduler-safe not found"

# -------------------------------------------------------
# 2. CLOUD RUN SERVICES
#    Cost: per-request + CPU/memory time (triggered by scheduler)
# -------------------------------------------------------
echo -e "\n${YELLOW}[2/7] Deleting Cloud Run services...${NC}"
gcloud run services delete ai-team-support --region=$REGION --platform=managed --quiet 2>/dev/null && echo "  ✅ Deleted ai-team-support" || echo "  ⏭️  ai-team-support not found"
gcloud run services delete gmail-processor --region=$REGION --platform=managed --quiet 2>/dev/null && echo "  ✅ Deleted gmail-processor" || echo "  ⏭️  gmail-processor not found"
gcloud run services delete gmail-processor-safe --region=$REGION --platform=managed --quiet 2>/dev/null && echo "  ✅ Deleted gmail-processor-safe" || echo "  ⏭️  gmail-processor-safe not found"
gcloud run services delete ai-team-support-worker --region=$REGION --platform=managed --quiet 2>/dev/null && echo "  ✅ Deleted ai-team-support-worker" || echo "  ⏭️  ai-team-support-worker not found"
gcloud run services delete ai-team-support-beat --region=$REGION --platform=managed --quiet 2>/dev/null && echo "  ✅ Deleted ai-team-support-beat" || echo "  ⏭️  ai-team-support-beat not found"

# -------------------------------------------------------
# 3. CLOUD SQL INSTANCE (PostgreSQL) *** LIKELY BIGGEST COST ***
#    Cost: $7-50+/month depending on tier, charges 24/7 even idle
# -------------------------------------------------------
echo -e "\n${YELLOW}[3/7] Deleting Cloud SQL instances...${NC}"
echo -e "  ${RED}⚠️  Cloud SQL charges 24/7 even when idle - this is likely your biggest expense${NC}"
gcloud sql instances delete ai-task-manager --quiet 2>/dev/null && echo "  ✅ Deleted ai-task-manager" || echo "  ⏭️  ai-task-manager not found"
gcloud sql instances delete ai-team-support-db --quiet 2>/dev/null && echo "  ✅ Deleted ai-team-support-db" || echo "  ⏭️  ai-team-support-db not found"

# -------------------------------------------------------
# 4. MEMORYSTORE REDIS INSTANCE *** ALSO CHARGES 24/7 ***
#    Cost: ~$35-50/month for 1GB basic tier, charges 24/7
# -------------------------------------------------------
echo -e "\n${YELLOW}[4/7] Deleting Memorystore Redis instances...${NC}"
echo -e "  ${RED}⚠️  Redis charges ~$35-50/month continuously${NC}"
gcloud redis instances delete ai-team-support-redis --region=$REGION --quiet 2>/dev/null && echo "  ✅ Deleted ai-team-support-redis" || echo "  ⏭️  ai-team-support-redis not found"

# -------------------------------------------------------
# 5. VPC SERVERLESS CONNECTOR (needed for Redis access)
#    Cost: ~$9/month (runs 2 e2-micro instances)
# -------------------------------------------------------
echo -e "\n${YELLOW}[5/7] Deleting VPC Serverless Connectors...${NC}"
gcloud compute networks vpc-access connectors delete redis-connector --region=$REGION --quiet 2>/dev/null && echo "  ✅ Deleted redis-connector" || echo "  ⏭️  redis-connector not found"

# -------------------------------------------------------
# 6. PUB/SUB TOPICS
#    Cost: minimal, but clean up anyway
# -------------------------------------------------------
echo -e "\n${YELLOW}[6/7] Deleting Pub/Sub topics...${NC}"
gcloud pubsub topics delete gmail-processor-trigger --quiet 2>/dev/null && echo "  ✅ Deleted gmail-processor-trigger" || echo "  ⏭️  gmail-processor-trigger not found"
gcloud pubsub topics delete gmail-processor-trigger-safe --quiet 2>/dev/null && echo "  ✅ Deleted gmail-processor-trigger-safe" || echo "  ⏭️  gmail-processor-trigger-safe not found"

# -------------------------------------------------------
# 7. CONTAINER IMAGES IN GCR (storage costs, usually small)
# -------------------------------------------------------
echo -e "\n${YELLOW}[7/7] Listing container images (delete manually if desired)...${NC}"
echo "  Run these commands to delete stored container images:"
echo "    gcloud container images delete gcr.io/$PROJECT_ID/ai-team-support --force-delete-tags --quiet"
echo "    gcloud container images delete gcr.io/$PROJECT_ID/gmail-processor --force-delete-tags --quiet"

# -------------------------------------------------------
# VERIFICATION
# -------------------------------------------------------
echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}✅ SHUTDOWN COMPLETE${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "To verify everything is gone, run:"
echo "  gcloud run services list --region=$REGION"
echo "  gcloud sql instances list"
echo "  gcloud redis instances list --region=$REGION"
echo "  gcloud scheduler jobs list --location=$REGION"
echo "  gcloud compute networks vpc-access connectors list --region=$REGION"
echo ""
echo "To check billing and see if charges stop:"
echo "  https://console.cloud.google.com/billing"
echo ""
echo "NUCLEAR OPTION — To delete the ENTIRE project (removes everything):"
echo "  gcloud projects delete $PROJECT_ID"
echo ""


