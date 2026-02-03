#!/bin/bash

# Create submission ZIP for exam
# Uses git ls-files to respect .gitignore, excludes .claude and CLAUDE.md

set -e

ZIP_NAME="Topic-5_Philipp_Schroeer_Sync-Conflict-Resolution.zip"

echo "[Info] Creating submission ZIP: $ZIP_NAME"

# Remove old ZIP if exists
rm -f "$ZIP_NAME"

# Get all git-tracked files, exclude CLAUDE.md and create-submission-zip.sh
git ls-files | grep -v "^CLAUDE.md$" | grep -v "^create-submission-zip.sh$" | zip "$ZIP_NAME" -@

echo "[OK] Created $ZIP_NAME"
echo ""
FILE_COUNT=$(unzip -l "$ZIP_NAME" | grep -c "^  ")
SIZE=$(du -h "$ZIP_NAME" | cut -f1)
echo "Contents: $FILE_COUNT files, $SIZE"
