#!/bin/bash

# Script to clean up downloaded files and extracted directories
# Usage: ./cleanup_downloads.sh [options]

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
    echo "Usage: $0 [options]"
    echo ""
    echo "Options:"
    echo "  -a, --all           Remove all downloads (zip files and extracted directories)"
    echo "  -z, --zip-only      Remove only zip files, keep extracted directories"
    echo "  -e, --extracted     Remove only extracted directories, keep zip files"
    echo "  -o, --old DAYS      Remove files older than DAYS days (default: 7)"
    echo "  -l, --list          List files without deleting"
    echo "  -y, --yes           Skip confirmation prompt"
    echo "  -h, --help          Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 --list                    # List all downloads"
    echo "  $0 --all                     # Remove everything (with confirmation)"
    echo "  $0 --all --yes               # Remove everything (no confirmation)"
    echo "  $0 --old 3                   # Remove files older than 3 days"
    echo "  $0 --zip-only                # Remove only zip files"
    exit 0
}

# Default values
DOWNLOAD_DIR="./downloads"
REMOVE_ALL=false
REMOVE_ZIP=false
REMOVE_EXTRACTED=false
LIST_ONLY=false
SKIP_CONFIRM=false
OLD_DAYS=0

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -a|--all)
            REMOVE_ALL=true
            shift
            ;;
        -z|--zip-only)
            REMOVE_ZIP=true
            shift
            ;;
        -e|--extracted)
            REMOVE_EXTRACTED=true
            shift
            ;;
        -o|--old)
            OLD_DAYS="$2"
            shift 2
            ;;
        -l|--list)
            LIST_ONLY=true
            shift
            ;;
        -y|--yes)
            SKIP_CONFIRM=true
            shift
            ;;
        -h|--help)
            usage
            ;;
        *)
            print_error "Unknown option: $1"
            usage
            ;;
    esac
done

# Check if downloads directory exists
if [ ! -d "$DOWNLOAD_DIR" ]; then
    print_warning "Downloads directory not found: $DOWNLOAD_DIR"
    exit 0
fi

# Function to get file age in days
get_file_age_days() {
    local file="$1"
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS
        local file_time=$(stat -f %m "$file")
    else
        # Linux
        local file_time=$(stat -c %Y "$file")
    fi
    local current_time=$(date +%s)
    local age_seconds=$((current_time - file_time))
    local age_days=$((age_seconds / 86400))
    echo "$age_days"
}

# Function to format file size
format_size() {
    local size=$1
    if command -v numfmt &> /dev/null; then
        numfmt --to=iec-i --suffix=B "$size"
    else
        echo "${size}B"
    fi
}

# Collect files to process
ZIP_FILES=()
EXTRACTED_DIRS=()

# Find zip files
while IFS= read -r -d '' file; do
    if [ $OLD_DAYS -gt 0 ]; then
        age=$(get_file_age_days "$file")
        if [ "$age" -ge "$OLD_DAYS" ]; then
            ZIP_FILES+=("$file")
        fi
    else
        ZIP_FILES+=("$file")
    fi
done < <(find "$DOWNLOAD_DIR" -maxdepth 1 -name "connection_details_*.zip" -type f -print0 2>/dev/null)

# Find extracted directories
while IFS= read -r -d '' dir; do
    if [ $OLD_DAYS -gt 0 ]; then
        age=$(get_file_age_days "$dir")
        if [ "$age" -ge "$OLD_DAYS" ]; then
            EXTRACTED_DIRS+=("$dir")
        fi
    else
        EXTRACTED_DIRS+=("$dir")
    fi
done < <(find "$DOWNLOAD_DIR" -maxdepth 1 -name "genie_*" -type d -print0 2>/dev/null)

# Display summary
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo -e "${BLUE}Download Cleanup Summary${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# List zip files
if [ ${#ZIP_FILES[@]} -gt 0 ]; then
    print_info "Zip Files (${#ZIP_FILES[@]}):"
    total_zip_size=0
    for file in "${ZIP_FILES[@]}"; do
        size=$(stat -f %z "$file" 2>/dev/null || stat -c %s "$file" 2>/dev/null)
        total_zip_size=$((total_zip_size + size))
        age=$(get_file_age_days "$file")
        echo "  - $(basename "$file") ($(format_size $size), ${age} days old)"
    done
    echo "  Total: $(format_size $total_zip_size)"
    echo ""
else
    print_info "No zip files found"
    echo ""
fi

# List extracted directories
if [ ${#EXTRACTED_DIRS[@]} -gt 0 ]; then
    print_info "Extracted Directories (${#EXTRACTED_DIRS[@]}):"
    total_dir_size=0
    for dir in "${EXTRACTED_DIRS[@]}"; do
        size=$(du -sk "$dir" 2>/dev/null | cut -f1)
        size=$((size * 1024))
        total_dir_size=$((total_dir_size + size))
        age=$(get_file_age_days "$dir")
        echo "  - $(basename "$dir") ($(format_size $size), ${age} days old)"
    done
    echo "  Total: $(format_size $total_dir_size)"
    echo ""
else
    print_info "No extracted directories found"
    echo ""
fi

# If list only, exit here
if [ "$LIST_ONLY" = true ]; then
    exit 0
fi

# Determine what to delete
FILES_TO_DELETE=()
DIRS_TO_DELETE=()

if [ "$REMOVE_ALL" = true ]; then
    FILES_TO_DELETE=("${ZIP_FILES[@]}")
    DIRS_TO_DELETE=("${EXTRACTED_DIRS[@]}")
elif [ "$REMOVE_ZIP" = true ]; then
    FILES_TO_DELETE=("${ZIP_FILES[@]}")
elif [ "$REMOVE_EXTRACTED" = true ]; then
    DIRS_TO_DELETE=("${EXTRACTED_DIRS[@]}")
else
    # Default: remove all if no specific option given
    FILES_TO_DELETE=("${ZIP_FILES[@]}")
    DIRS_TO_DELETE=("${EXTRACTED_DIRS[@]}")
fi

# Check if there's anything to delete
if [ ${#FILES_TO_DELETE[@]} -eq 0 ] && [ ${#DIRS_TO_DELETE[@]} -eq 0 ]; then
    print_info "Nothing to delete"
    exit 0
fi

# Confirmation prompt
if [ "$SKIP_CONFIRM" = false ]; then
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    print_warning "This will delete:"
    [ ${#FILES_TO_DELETE[@]} -gt 0 ] && echo "  - ${#FILES_TO_DELETE[@]} zip file(s)"
    [ ${#DIRS_TO_DELETE[@]} -gt 0 ] && echo "  - ${#DIRS_TO_DELETE[@]} extracted director(ies)"
    echo ""
    read -p "Are you sure you want to continue? (yes/no): " confirm
    if [ "$confirm" != "yes" ]; then
        print_info "Cleanup cancelled"
        exit 0
    fi
fi

# Delete files
deleted_files=0
deleted_dirs=0

for file in "${FILES_TO_DELETE[@]}"; do
    if rm -f "$file" 2>/dev/null; then
        print_success "Deleted: $(basename "$file")"
        deleted_files=$((deleted_files + 1))
    else
        print_error "Failed to delete: $(basename "$file")"
    fi
done

for dir in "${DIRS_TO_DELETE[@]}"; do
    if rm -rf "$dir" 2>/dev/null; then
        print_success "Deleted: $(basename "$dir")"
        deleted_dirs=$((deleted_dirs + 1))
    else
        print_error "Failed to delete: $(basename "$dir")"
    fi
done

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
print_success "Cleanup completed!"
echo "  - Deleted $deleted_files zip file(s)"
echo "  - Deleted $deleted_dirs director(ies)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

