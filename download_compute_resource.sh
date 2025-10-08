#!/bin/bash

# Script to automate downloading zip file for a compute resource
# Usage: ./download_compute_resource.sh <computeResourceId> [user] [ticketId]

set -e  # Exit on error

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
GENIE_HOST="${GENIE_HOST:-genie:80}"
TENANT_ID="${TENANT_ID:-395e772d-dce0-4d37-9008-1cdc5b4fdc99}"
MAX_STATUS_CHECKS="${MAX_STATUS_CHECKS:-60}"  # Maximum number of status checks
STATUS_CHECK_INTERVAL="${STATUS_CHECK_INTERVAL:-5}"  # Seconds between status checks

# Function to print colored messages
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

# Function to display usage
usage() {
    echo "Usage: $0 <computeResourceId> [user] [ticketId]"
    echo ""
    echo "Arguments:"
    echo "  computeResourceId  (required) The compute resource ID to download"
    echo "  user              (optional) User email (default: uday.hegde@tessell.com)"
    echo "  ticketId          (optional) Ticket ID (default: TS-28692)"
    echo ""
    echo "Environment Variables:"
    echo "  GENIE_HOST        Genie server host (default: genie:80)"
    echo "  TENANT_ID         Tenant ID (default: 395e772d-dce0-4d37-9008-1cdc5b4fdc99)"
    echo "  MAX_STATUS_CHECKS Maximum status check attempts (default: 60)"
    echo "  STATUS_CHECK_INTERVAL Seconds between status checks (default: 5)"
    echo ""
    echo "Example:"
    echo "  $0 cea28075-ad39-4561-970e-a8b42569addc"
    echo "  $0 cea28075-ad39-4561-970e-a8b42569addc user@example.com TS-12345"
    exit 1
}

# Check if required argument is provided
if [ $# -lt 1 ]; then
    print_error "Missing required argument: computeResourceId"
    usage
fi

# Parse arguments
COMPUTE_RESOURCE_ID="$1"
USER="${2:-uday.hegde@tessell.com}"
TICKET_ID="${3:-TS-28692}"

# Validate computeResourceId format (basic UUID validation)
if ! [[ "$COMPUTE_RESOURCE_ID" =~ ^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$ ]]; then
    print_error "Invalid computeResourceId format. Expected UUID format."
    exit 1
fi

print_info "Starting download process for compute resource: $COMPUTE_RESOURCE_ID"
print_info "User: $USER"
print_info "Ticket ID: $TICKET_ID"
echo ""

# Step 1: Request Access
print_info "Step 1/4: Requesting access..."
REQUEST_RESPONSE=$(curl -s --location "${GENIE_HOST}/tessell-ops/request-access" \
    --header "tenant-id: ${TENANT_ID}" \
    --header 'Content-Type: application/json' \
    --data-raw "{
        \"computeResourceIds\": [\"${COMPUTE_RESOURCE_ID}\"],
        \"user\": \"${USER}\",
        \"ticketId\": \"${TICKET_ID}\"
    }")

# Check if request was successful
if [ -z "$REQUEST_RESPONSE" ]; then
    print_error "Failed to get response from request-access endpoint"
    exit 1
fi

# Extract requestId from response
REQUEST_ID=$(echo "$REQUEST_RESPONSE" | grep -o '"requestId":"[^"]*"' | head -1 | cut -d'"' -f4)

if [ -z "$REQUEST_ID" ]; then
    print_error "Failed to extract requestId from response"
    echo "Response: $REQUEST_RESPONSE"
    exit 1
fi

print_success "Access requested successfully. Request ID: $REQUEST_ID"
echo ""

# Step 2: Enable the request
print_info "Step 2/4: Enabling access..."
ENABLE_RESPONSE=$(curl -s --location "${GENIE_HOST}/tessell-ops/enable" \
    --header "tenant-id: ${TENANT_ID}" \
    --header 'Content-Type: application/json' \
    --data-raw "{
        \"requestId\": \"${REQUEST_ID}\",
        \"user\": \"${USER}\",
        \"ticketId\": \"${TICKET_ID}\"
    }")

# Check if enable was successful
if [ -z "$ENABLE_RESPONSE" ]; then
    print_error "Failed to get response from enable endpoint"
    exit 1
fi

ENABLE_STATUS=$(echo "$ENABLE_RESPONSE" | grep -o '"status":"[^"]*"' | head -1 | cut -d'"' -f4)
print_success "Enable request submitted. Status: $ENABLE_STATUS"
echo ""

# Step 3: Poll status until ENABLED
print_info "Step 3/4: Waiting for access to be enabled..."
CURRENT_STATUS=""
CHECK_COUNT=0

while [ "$CURRENT_STATUS" != "ENABLED" ] && [ $CHECK_COUNT -lt $MAX_STATUS_CHECKS ]; do
    sleep $STATUS_CHECK_INTERVAL
    CHECK_COUNT=$((CHECK_COUNT + 1))
    
    STATUS_RESPONSE=$(curl -s --location "${GENIE_HOST}/tessell-ops/status?requestId=${REQUEST_ID}" \
        --header "tenant-id: ${TENANT_ID}")
    
    CURRENT_STATUS=$(echo "$STATUS_RESPONSE" | grep -o '"status":"[^"]*"' | head -1 | cut -d'"' -f4)
    
    if [ -z "$CURRENT_STATUS" ]; then
        print_warning "Failed to get status (attempt $CHECK_COUNT/$MAX_STATUS_CHECKS)"
        continue
    fi
    
    print_info "Status check $CHECK_COUNT/$MAX_STATUS_CHECKS: $CURRENT_STATUS"
    
    if [ "$CURRENT_STATUS" = "ENABLED" ]; then
        print_success "Access enabled successfully!"
        break
    elif [ "$CURRENT_STATUS" = "FAILED" ] || [ "$CURRENT_STATUS" = "ERROR" ]; then
        print_error "Access enabling failed with status: $CURRENT_STATUS"
        echo "Response: $STATUS_RESPONSE"
        exit 1
    fi
done

if [ "$CURRENT_STATUS" != "ENABLED" ]; then
    print_error "Timeout waiting for access to be enabled after $((CHECK_COUNT * STATUS_CHECK_INTERVAL)) seconds"
    exit 1
fi

echo ""

# Step 4: Download the connection details zip file
print_info "Step 4/6: Downloading connection details..."

# Create downloads directory if it doesn't exist
DOWNLOAD_DIR="./downloads"
mkdir -p "$DOWNLOAD_DIR"

# Generate filename with timestamp
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
OUTPUT_FILE="${DOWNLOAD_DIR}/connection_details_${COMPUTE_RESOURCE_ID}_${TIMESTAMP}.zip"

# Download the file
HTTP_CODE=$(curl -s -w "%{http_code}" --location \
    "${GENIE_HOST}/tessell-ops/download/connection-details?requestId=${REQUEST_ID}&computeResourceId=${COMPUTE_RESOURCE_ID}" \
    --header "tenant-id: ${TENANT_ID}" \
    -o "$OUTPUT_FILE")

if [ "$HTTP_CODE" -eq 200 ]; then
    # Verify the file was downloaded and has content
    if [ -f "$OUTPUT_FILE" ] && [ -s "$OUTPUT_FILE" ]; then
        FILE_SIZE=$(ls -lh "$OUTPUT_FILE" | awk '{print $5}')
        print_success "Download completed successfully!"
        echo ""
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo -e "${GREEN}File saved to:${NC} $OUTPUT_FILE"
        echo -e "${GREEN}File size:${NC} $FILE_SIZE"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo ""
    else
        print_error "Download failed - file is empty or doesn't exist"
        rm -f "$OUTPUT_FILE"
        exit 1
    fi
else
    print_error "Download failed with HTTP code: $HTTP_CODE"
    rm -f "$OUTPUT_FILE"
    exit 1
fi

# Step 5: Extract the zip file
print_info "Step 5/6: Extracting zip file..."

# Check if unzip is available
if ! command -v unzip &> /dev/null; then
    print_error "unzip command not found. Please install unzip to continue."
    exit 1
fi

# Create extraction directory
EXTRACT_DIR="${DOWNLOAD_DIR}/genie_${COMPUTE_RESOURCE_ID}"
mkdir -p "$EXTRACT_DIR"

# Extract the zip file
if unzip -q -o "$OUTPUT_FILE" -d "$EXTRACT_DIR"; then
    print_success "Zip file extracted successfully to: $EXTRACT_DIR"

    # List extracted contents
    print_info "Extracted files:"
    ls -lh "$EXTRACT_DIR"
    echo ""
else
    print_error "Failed to extract zip file"
    exit 1
fi

# Step 6: Run genie_autorun.sh
print_info "Step 6/6: Starting SSH connection via genie_autorun.sh..."

# Find the genie_autorun.sh script
AUTORUN_SCRIPT=$(find "$EXTRACT_DIR" -name "genie_autorun.sh" -type f | head -1)

if [ -z "$AUTORUN_SCRIPT" ]; then
    print_error "genie_autorun.sh not found in extracted files"
    print_info "Extracted directory: $EXTRACT_DIR"
    print_info "Available files:"
    find "$EXTRACT_DIR" -type f
    exit 1
fi

print_success "Found autorun script: $AUTORUN_SCRIPT"

# Make the script executable
chmod +x "$AUTORUN_SCRIPT"

# Get the directory containing the autorun script
AUTORUN_DIR=$(dirname "$AUTORUN_SCRIPT")

# Change to the directory containing the autorun script
cd "$AUTORUN_DIR"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo -e "${GREEN}Starting SSH connection...${NC}"
echo -e "${YELLOW}Note: You may be prompted to accept the host key${NC}"
echo -e "${YELLOW}Type 'yes' when asked about host authenticity${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Run the autorun script (use basename since we're in the same directory)
bash "$(basename "$AUTORUN_SCRIPT")"

