#!/bin/bash

# Setup script for mitgliederverwaltung iOS app
# This script helps set up the Firebase configuration file

set -e

PLIST_PATH="mitgliederverwaltung/GoogleService-Info.plist"
EXAMPLE_PATH="mitgliederverwaltung/GoogleService-Info.plist.example"
PROJECT_ID="mitgliederverwaltung-app"

echo "[Setup] Mitgliederverwaltung Setup"
echo "=============================="
echo ""

# Check if GoogleService-Info.plist already exists
if [ -f "$PLIST_PATH" ]; then
    echo "[OK] GoogleService-Info.plist already exists at: $PLIST_PATH"
    echo ""
    read -p "Do you want to overwrite it? (y/N): " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Skipping setup. Your existing configuration is preserved."
        exit 0
    fi
    echo ""
fi

# Check if Firebase CLI is installed
if command -v firebase &> /dev/null; then
    echo "[OK] Firebase CLI found"
    echo ""
    echo "Attempting to download GoogleService-Info.plist from Firebase..."
    echo ""

    # Check if user is logged in
    if firebase projects:list &> /dev/null; then
        echo "[OK] Firebase authentication verified"
        echo ""

        # List iOS apps
        echo "Fetching iOS apps for project: $PROJECT_ID"
        echo ""

        # Try to download the config
        if firebase apps:sdkconfig IOS --project "$PROJECT_ID" -o "$PLIST_PATH" 2>/dev/null; then
            echo ""
            echo "[OK] Successfully downloaded GoogleService-Info.plist!"
            echo "   Location: $PLIST_PATH"
            echo ""
            echo "[Success] Setup complete! You can now build and run the app."
            exit 0
        else
            echo "[Warning] Could not automatically download the config file."
            echo "   This might be because:"
            echo "   - You don't have access to the Firebase project"
            echo "   - Multiple iOS apps exist (ambiguous selection)"
            echo "   - The project ID is incorrect"
            echo ""
        fi
    else
        echo "[Warning] Not logged in to Firebase CLI"
        echo ""
        echo "To login, run: firebase login"
        echo ""
    fi
else
    echo "[Info] Firebase CLI not found"
    echo ""
    echo "To install Firebase CLI, run:"
    echo "  npm install -g firebase-tools"
    echo ""
fi

# Fallback: Copy from example
echo "[Note] Using example template as fallback..."
echo ""

if [ ! -f "$EXAMPLE_PATH" ]; then
    echo "[Error] Example file not found at: $EXAMPLE_PATH"
    exit 1
fi

cp "$EXAMPLE_PATH" "$PLIST_PATH"
echo "[OK] Copied GoogleService-Info.plist.example to GoogleService-Info.plist"
echo ""

# Instructions for manual configuration
echo "[!] IMPORTANT: You need to manually configure the Firebase credentials!"
echo ""
echo "Steps to complete setup:"
echo ""
echo "1. Go to Firebase Console: https://console.firebase.google.com/"
echo "2. Select your project (or create a new one)"
echo "3. Go to Project Settings → Your apps"
echo "4. Add or select iOS app with Bundle ID: de.hsos.ma.mitgliederverwaltung"
echo "5. Either:"
echo "   a) Download GoogleService-Info.plist and replace: $PLIST_PATH"
echo "   OR"
echo "   b) Copy the values from Firebase Console and edit: $PLIST_PATH"
echo ""
echo "Replace these placeholders in $PLIST_PATH:"
echo "  - YOUR_API_KEY_HERE"
echo "  - YOUR_GCM_SENDER_ID"
echo "  - YOUR_PROJECT_ID"
echo "  - YOUR_GOOGLE_APP_ID"
echo ""
echo "Once configured, you can build the app with:"
echo "  xcodebuild -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung build"
echo ""
