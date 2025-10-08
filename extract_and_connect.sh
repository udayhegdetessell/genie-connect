#!/bin/bash

# Script to extract a genie zip file and establish SSH connection
# Usage: ./extract_and_connect.sh <path_to_zip_file>

set -e  # Exit on error

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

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
    echo "Usage: $0 <path_to_zip_file>"
    echo ""
    echo "Arguments:"
    echo "  path_to_zip_file  (required) Path to the connection details zip file"
    echo ""
    echo "Example:"
    echo "  $0 downloads/connection_details_cea28075-ad39-4561-970e-a8b42569addc_20251007_143052.zip"
    exit 1
}

# Check if required argument is provided
if [ $# -lt 1 ]; then
    print_error "Missing required argument: path_to_zip_file"
    usage
fi

ZIP_FILE="$1"

# Validate zip file exists
if [ ! -f "$ZIP_FILE" ]; then
    print_error "Zip file not found: $ZIP_FILE"
    exit 1
fi

print_info "Processing zip file: $ZIP_FILE"
echo ""

# Check if unzip is available
if ! command -v unzip &> /dev/null; then
    print_error "unzip command not found. Please install unzip to continue."
    exit 1
fi

# Extract compute resource ID from filename if possible
COMPUTE_RESOURCE_ID=$(basename "$ZIP_FILE" | grep -o '[0-9a-f]\{8\}-[0-9a-f]\{4\}-[0-9a-f]\{4\}-[0-9a-f]\{4\}-[0-9a-f]\{12\}' | head -1)

if [ -z "$COMPUTE_RESOURCE_ID" ]; then
    print_warning "Could not extract compute resource ID from filename"
    EXTRACT_DIR="./genie_extracted_$(date +%Y%m%d_%H%M%S)"
else
    EXTRACT_DIR="./genie_${COMPUTE_RESOURCE_ID}"
fi

# Create extraction directory
mkdir -p "$EXTRACT_DIR"

# Extract the zip file
print_info "Extracting zip file to: $EXTRACT_DIR"
if unzip -q -o "$ZIP_FILE" -d "$EXTRACT_DIR"; then
    print_success "Zip file extracted successfully!"
    echo ""
    
    # List extracted contents
    print_info "Extracted files:"
    ls -lh "$EXTRACT_DIR"
    echo ""
else
    print_error "Failed to extract zip file"
    exit 1
fi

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

# Change to the extraction directory
cd "$AUTORUN_DIR"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo -e "${GREEN}Starting SSH connection...${NC}"
echo -e "${YELLOW}Note: You may be prompted to accept the host key${NC}"
echo -e "${YELLOW}Type 'yes' when asked about host authenticity${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Run the autorun script
bash "$(basename "$AUTORUN_SCRIPT")"

