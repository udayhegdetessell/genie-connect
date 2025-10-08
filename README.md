# Genie Connect

Complete automation suite for downloading connection packages and establishing SSH connections to Genie compute resources.

## 🚀 Quick Start

```bash
sudo kubefwd svc -n <tenant-tenant-id> -n ops -n nats -n argo
```

```bash
./download_compute_resource.sh <computeResourceId>
```

**Example:**
```bash
./download_compute_resource.sh cea28075-ad39-4561-970e-a8b42569addc
```

This single command will:
1. ✅ Request and enable access via Genie API
2. ✅ Wait for approval (auto-polling every 5 seconds)
3. ✅ Download connection package as zip file
4. ✅ Extract files automatically
5. ✅ Launch SSH connection via `genie_autorun.sh`
6. ✅ Connect you to the remote machine

---

## 📦 What's Included

| Script | Purpose | Usage |
|--------|---------|-------|
| **download_compute_resource.sh** | Main automation - ID to SSH in one command | `./download_compute_resource.sh <id>` |
| **extract_and_connect.sh** | Extract existing zip and connect | `./extract_and_connect.sh <zip_file>` |
| **cleanup_downloads.sh** | Manage and cleanup old downloads | `./cleanup_downloads.sh --list` |
| **test_scripts.sh** | Verify everything works | `./test_scripts.sh` |

---

## ✅ Installation & Verification

### 1. Make Scripts Executable

```bash
chmod +x *.sh
```

### 2. Verify Installation

```bash
./test_scripts.sh
```

All tests should pass ✓

### 3. Check Dependencies

Required commands (usually pre-installed):
- `curl` - For API calls
- `unzip` - For extracting zip files
- `bash` - Shell interpreter

**Install if missing:**
```bash
# macOS
brew install curl unzip

# Ubuntu/Debian
sudo apt-get install curl unzip

# RHEL/CentOS
sudo yum install curl unzip
```

---

## 📖 Usage Guide

### Option 1: Complete Automation (Recommended)

Download, extract, and connect in one command:

```bash
./download_compute_resource.sh <computeResourceId>
```

**With custom user and ticket:**
```bash
./download_compute_resource.sh <computeResourceId> user@example.com TS-12345
```

**What happens:**
```
[INFO] Step 1/6: Requesting access...
[SUCCESS] Access requested successfully. Request ID: 7bd11b3e-9f0e-42c2-a325-00034c6c4fd9

[INFO] Step 2/6: Enabling access...
[SUCCESS] Enable request submitted. Status: ENABLING

[INFO] Step 3/6: Waiting for access to be enabled...
[INFO] Status check 1/60: ENABLING
[INFO] Status check 2/60: ENABLED
[SUCCESS] Access enabled successfully!

[INFO] Step 4/6: Downloading connection details...
[SUCCESS] Download completed successfully!

[INFO] Step 5/6: Extracting zip file...
[SUCCESS] Zip file extracted successfully!

[INFO] Step 6/6: Starting SSH connection...

Starting the frpc process on port 22704...
Connected to Frpc server successfully!
Starting ssh session...

Are you sure you want to continue connecting (yes/no)? yes

Welcome to Ubuntu 22.04.5 LTS
azureuser@sourceadaptervm:~$ 
```

**When prompted:** Type `yes` and press Enter (first time only)

### Option 2: Extract Existing Zip

If you already have a downloaded zip file:

```bash
./extract_and_connect.sh downloads/connection_details_*.zip
```

### Option 3: Cleanup Old Files

```bash
# List all downloads
./cleanup_downloads.sh --list

# Remove files older than 7 days
./cleanup_downloads.sh --old 7

# Remove everything (with confirmation)
./cleanup_downloads.sh --all

# Remove everything (no confirmation)
./cleanup_downloads.sh --all --yes

# Remove only zip files
./cleanup_downloads.sh --zip-only

# Remove only extracted directories
./cleanup_downloads.sh --extracted
```

---

## 🔧 Configuration

### Default Settings

| Setting | Default Value | Description |
|---------|---------------|-------------|
| `GENIE_HOST` | `genie:80` | Genie server address |
| `TENANT_ID` | `395e772d-dce0-4d37-9008-1cdc5b4fdc99` | Your tenant ID |
| `MAX_STATUS_CHECKS` | `60` | Max polling attempts (5 minutes) |
| `STATUS_CHECK_INTERVAL` | `5` | Seconds between status checks |
| User | `uday.hegde@tessell.com` | Default user email |
| Ticket ID | `TS-28692` | Default ticket ID |

### Customize via Environment Variables

```bash
# Use different Genie server
GENIE_HOST="genie.prod.com:8080" ./download_compute_resource.sh <id>

# Use different tenant
TENANT_ID="your-tenant-id" ./download_compute_resource.sh <id>

# Increase timeout to 10 minutes
MAX_STATUS_CHECKS=120 ./download_compute_resource.sh <id>

# Check status every 2 seconds
STATUS_CHECK_INTERVAL=2 ./download_compute_resource.sh <id>

# Combine multiple settings
GENIE_HOST="genie.prod.com:8080" \
TENANT_ID="your-tenant-id" \
MAX_STATUS_CHECKS=120 \
./download_compute_resource.sh <id> user@example.com TS-12345
```

---

## 📁 File Structure

```
genie-connect/
├── download_compute_resource.sh    # Main automation script
├── extract_and_connect.sh          # Extract & connect utility
├── cleanup_downloads.sh            # Cleanup utility
├── test_scripts.sh                 # Test suite
├── curls.txt                       # Original curl commands (reference)
├── README.md                       # This file
└── downloads/                      # All downloads go here (auto-created)
    ├── connection_details_<id>_<timestamp>.zip
    └── genie_<computeResourceId>/
        └── genie_<computeResourceId>/
            ├── genie_autorun.sh
            └── genie_entities/
                └── <vm-name>_<id>/
                    ├── genie_instance.config
                    ├── frpc_<id>.tpl
                    └── genie_<id>.pem
```

---

## 🔄 Common Workflows

### Workflow 1: Quick One-Time Access

```bash
./download_compute_resource.sh cea28075-ad39-4561-970e-a8b42569addc
# Type 'yes' when prompted
# Do your work on the remote machine
exit
```

### Workflow 2: Multiple Resources

```bash
# Create list of resource IDs
cat > resources.txt << EOF
cea28075-ad39-4561-970e-a8b42569addc
another-resource-id-here
yet-another-resource-id
EOF

# Process all (with 10 second delay between)
while read resource_id; do
    ./download_compute_resource.sh "$resource_id"
    sleep 10
done < resources.txt
```

### Workflow 3: Reconnect Later

```bash
# First time - full download
./download_compute_resource.sh <computeResourceId>
exit

# Later - reconnect from existing zip
./extract_and_connect.sh downloads/connection_details_<id>_*.zip
exit
```

### Workflow 4: Regular Cleanup

```bash
# Weekly cleanup - remove files older than 7 days
./cleanup_downloads.sh --old 7 --yes

# Or add to crontab for automatic cleanup
# 0 2 * * 0 cd /path/to/genie-connect && ./cleanup_downloads.sh --old 7 --yes
```

---

## 🎯 Features

- ✅ **End-to-end automation** - From compute resource ID to SSH session
- ✅ **Colored output** - Easy to read progress indicators
- ✅ **Auto-retry logic** - Polls status until enabled (configurable)
- ✅ **Error handling** - Comprehensive validation and error messages
- ✅ **UUID validation** - Validates compute resource ID format
- ✅ **Configurable timeouts** - Customize polling and intervals
- ✅ **Timestamped files** - Never overwrite existing downloads
- ✅ **Auto-extraction** - Handles nested directory structures
- ✅ **Auto-SSH connection** - Launches SSH automatically
- ✅ **Cleanup utility** - Manage disk space with filtering options
- ✅ **Test suite** - Verify everything works correctly

---

## 🆘 Troubleshooting

### Scripts Not Executable

```bash
chmod +x download_compute_resource.sh extract_and_connect.sh cleanup_downloads.sh test_scripts.sh
```

### Missing Dependencies

```bash
# macOS
brew install curl unzip

# Ubuntu/Debian
sudo apt-get install curl unzip
```

### Connection Timeout

```bash
# Increase timeout to 10 minutes
MAX_STATUS_CHECKS=120 ./download_compute_resource.sh <id>
```

### Invalid Compute Resource ID

Make sure the ID is in UUID format:
```
cea28075-ad39-4561-970e-a8b42569addc
```

### Debug Mode

```bash
# Run with debug output
bash -x ./download_compute_resource.sh <id>
```

### "genie_autorun.sh not found"

This usually means the zip extraction failed. Check:
1. The zip file is valid
2. `unzip` command is installed
3. You have write permissions in the downloads directory

### SSH Connection Fails

1. Verify the frpc process started successfully
2. Check network connectivity to the frpc server
3. Ensure the compute resource is in ENABLED state

---

## 💡 Tips & Best Practices

1. **First Connection**: Always type `yes` when prompted about host authenticity
2. **Exit Properly**: Use `exit` command or `Ctrl+D` to close SSH sessions
3. **Regular Cleanup**: Run cleanup script weekly to manage disk space
4. **Test First**: Run `./test_scripts.sh` after any modifications
5. **Keep Zips**: Don't delete zip files if you might need to reconnect
6. **Environment Variables**: Set them in your shell profile for permanent configuration
7. **Batch Processing**: Use a loop with sleep delays between connections
8. **Monitor Disk Space**: Downloads directory can grow over time

---

## 📊 Performance

- **Average time**: 15-30 seconds from command to SSH connection
- **Polling interval**: 5 seconds (configurable)
- **Default timeout**: 5 minutes (configurable)
- **File size**: ~2-3 KB zip files, ~2-3 MB extracted

---

## 🔐 Security

- SSH host keys are verified on first connection
- Credentials are handled by genie_autorun.sh
- Connection is tunneled through frpc server
- No passwords stored in scripts
- Temporary files cleaned up on exit

---

---

## Quick Reference Card

```bash
# Main command
./download_compute_resource.sh <computeResourceId>

# With custom settings
./download_compute_resource.sh <id> <user> <ticket>

# Extract existing zip
./extract_and_connect.sh <zip_file>

# List downloads
./cleanup_downloads.sh --list

# Remove old files
./cleanup_downloads.sh --old 7

# Test everything
./test_scripts.sh

# Get help
./download_compute_resource.sh          # Shows usage
./extract_and_connect.sh                # Shows usage
./cleanup_downloads.sh --help           # Shows help
```

---

**Ready to start?**

```bash
./download_compute_resource.sh <your-compute-resource-id>
```


