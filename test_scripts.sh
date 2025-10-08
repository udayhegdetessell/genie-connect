#!/bin/bash

# Test script to verify the automation scripts work correctly
# This creates a mock zip file structure for testing

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_info() {
    echo -e "${BLUE}[TEST]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[PASS]${NC} $1"
}

print_error() {
    echo -e "${RED}[FAIL]${NC} $1"
}

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Testing Genie Automation Scripts"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Test 1: Check if scripts exist and are executable
print_info "Test 1: Checking script files..."
SCRIPTS=("download_compute_resource.sh" "extract_and_connect.sh" "cleanup_downloads.sh")
for script in "${SCRIPTS[@]}"; do
    if [ -f "$script" ]; then
        if [ -x "$script" ]; then
            print_success "$script exists and is executable"
        else
            print_error "$script exists but is not executable"
            echo "  Run: chmod +x $script"
        fi
    else
        print_error "$script not found"
    fi
done
echo ""

# Test 2: Check script help/usage
print_info "Test 2: Checking script help messages..."
if ./download_compute_resource.sh 2>&1 | grep -q "Usage:"; then
    print_success "download_compute_resource.sh shows usage when no args"
else
    print_error "download_compute_resource.sh doesn't show usage"
fi

if ./extract_and_connect.sh 2>&1 | grep -q "Usage:"; then
    print_success "extract_and_connect.sh shows usage when no args"
else
    print_error "extract_and_connect.sh doesn't show usage"
fi

if ./cleanup_downloads.sh --help 2>&1 | grep -q "Usage:"; then
    print_success "cleanup_downloads.sh shows help"
else
    print_error "cleanup_downloads.sh doesn't show help"
fi
echo ""

# Test 3: Create mock structure for testing extract_and_connect.sh
print_info "Test 3: Creating mock zip file structure..."
TEST_DIR="test_mock_genie"
TEST_COMPUTE_ID="test-1234-5678-90ab-cdef12345678"
TEST_ZIP="test_connection_details.zip"

# Clean up any existing genie-connect files
rm -rf "$TEST_DIR" "$TEST_ZIP" 2>/dev/null || true

# Create mock directory structure (mimicking real genie zip structure)
mkdir -p "$TEST_DIR/genie_${TEST_COMPUTE_ID}/genie_entities/test-vm_${TEST_COMPUTE_ID}"

# Create mock genie_autorun.sh
cat > "$TEST_DIR/genie_${TEST_COMPUTE_ID}/genie_autorun.sh" << 'EOF'
#!/bin/bash
echo "Mock genie_autorun.sh executed successfully!"
echo "This is a test - no actual SSH connection will be made."
echo "In production, this would:"
echo "  1. Start frpc process"
echo "  2. Connect to frpc server"
echo "  3. Establish SSH tunnel"
echo "  4. Launch SSH session"
echo ""
echo "Test completed successfully!"
EOF

chmod +x "$TEST_DIR/genie_${TEST_COMPUTE_ID}/genie_autorun.sh"

# Create mock config files
echo "mock_config=true" > "$TEST_DIR/genie_${TEST_COMPUTE_ID}/genie_entities/test-vm_${TEST_COMPUTE_ID}/genie_instance.config"
echo "mock_template" > "$TEST_DIR/genie_${TEST_COMPUTE_ID}/genie_entities/test-vm_${TEST_COMPUTE_ID}/frpc_test.tpl"

# Create zip file
if command -v zip &> /dev/null; then
    (cd "$TEST_DIR" && zip -r "../$TEST_ZIP" . > /dev/null 2>&1)
    print_success "Created mock zip file: $TEST_ZIP"
else
    print_error "zip command not found - skipping zip creation test"
fi
echo ""

# Test 4: Test extract_and_connect.sh with mock zip
if [ -f "$TEST_ZIP" ]; then
    print_info "Test 4: Testing extract_and_connect.sh with mock zip..."
    
    # This will extract and try to run the mock script
    if ./extract_and_connect.sh "$TEST_ZIP" 2>&1 | grep -q "Mock genie_autorun.sh executed successfully"; then
        print_success "extract_and_connect.sh works correctly with nested directory structure"
    else
        print_error "extract_and_connect.sh failed with mock zip"
    fi
    echo ""
else
    print_info "Test 4: Skipped (no zip file created)"
    echo ""
fi

# Test 5: Test cleanup script
print_info "Test 5: Testing cleanup_downloads.sh..."
if ./cleanup_downloads.sh --list > /dev/null 2>&1; then
    print_success "cleanup_downloads.sh --list works"
else
    print_error "cleanup_downloads.sh --list failed"
fi
echo ""

# Test 6: Check for required commands
print_info "Test 6: Checking required system commands..."
REQUIRED_CMDS=("curl" "unzip" "grep" "find")
for cmd in "${REQUIRED_CMDS[@]}"; do
    if command -v "$cmd" &> /dev/null; then
        print_success "$cmd is installed"
    else
        print_error "$cmd is NOT installed (required)"
    fi
done
echo ""

# Cleanup genie-connect files
print_info "Cleaning up test files..."
rm -rf "$TEST_DIR" "$TEST_ZIP" "genie_${TEST_COMPUTE_ID}" 2>/dev/null || true
print_success "Test files cleaned up"
echo ""

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Test Summary"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "All basic tests completed!"
echo ""
echo "To test with real compute resource:"
echo "  ./download_compute_resource.sh <your-compute-resource-id>"
echo ""

