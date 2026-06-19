#!/bin/bash
# add-to-project.sh — Adds .swift files to the FinanceGenius Xcode project
# Usage: ./scripts/add-to-project.sh <file1.swift> [file2.swift ...]

PROJECT_FILE="FinanceGenius.xcodeproj/project.pbxproj"
SOURCE_DIR="FinanceGenius"

for FILE in "$@"; do
    FILENAME=$(basename "$FILE")
    RELPATH="$SOURCE_DIR/$FILE"

    # Skip if already in project
    if grep -q "$FILENAME" "$PROJECT_FILE" 2>/dev/null; then
        echo "SKIP: $FILENAME already in project"
        continue
    fi

    echo "ADD: $FILENAME"

    # Generate UUIDs for the new file references
    FILE_UUID=$(uuidgen | tr '[:upper:]' '[:lower:]' | tr -d '-')
    BUILD_UUID=$(uuidgen | tr '[:upper:]' '[:lower:]' | tr -d '-')

    # Add PBXFileReference (insert before end of section)
    FILE_REF="\t\t$FILE_UUID /* $FILENAME */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = $FILENAME; sourceTree = \"<group>\"; };\n"
    sed -i '' "s|/\* End PBXFileReference section \*/|$FILE_REF/* End PBXFileReference section */|" "$PROJECT_FILE"

    # Add PBXBuildFile (insert before end of section)
    BUILD_REF="\t\t$BUILD_UUID /* $FILENAME in Sources */ = {isa = PBXBuildFile; fileRef = $FILE_UUID /* $FILENAME */; };\n"
    sed -i '' "s|/\* End PBXBuildFile section \*/|$BUILD_REF/* End PBXBuildFile section */|" "$PROJECT_FILE"

    # Add file to main group's children
    GROUP="2B7469822FE5C9E800EA5AF9"
    CHILD_ENTRY="\t\t\t\t$FILE_UUID /* $FILENAME */,\n"
    sed -i '' "/^[[:space:]]*$GROUP .*= {/,/^[[:space:]]*};/ {
        s|^\([[:space:]]*\));|${CHILD_ENTRY}\1);|
    }" "$PROJECT_FILE"

    # Add to Sources build phase (main app target — FinanceGenius)
    SOURCES_BUILD_PHASE="2B74697C2FE5C9E800EA5AF9"
    FILE_ENTRY="\t\t\t\t$BUILD_UUID /* $FILENAME in Sources */,\n"
    sed -i '' "/^[[:space:]]*$SOURCES_BUILD_PHASE .*= {/,/^[[:space:]]*};/ {
        s|^\([[:space:]]*\));|${FILE_ENTRY}\1);|
    }" "$PROJECT_FILE"

    echo "ADDED: $FILENAME (ref: $FILE_UUID, build: $BUILD_UUID)"
done

echo "Done. Project file updated."
