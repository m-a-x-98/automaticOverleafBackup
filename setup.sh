#!/bin/bash

# ==============================================================================
# SETUP CONFIGURATION
# ==============================================================================

# Default values (can be left blank to force prompts)
PROJECT_NAME=""       # e.g., "my_thesis"
GIT_URL=""   	      # e.g., "https://github.com/usr/TestLinking.git"
REPO_PATH=""       
DIRECTORY="$(pwd)"
OVERLEAF_URL=""       # e.g., "https://git.overleaf.com/123456"

SYNC_END=""           # e.g., 01.01.1970

# ==============================================================================
# HELPER FUNCTIONS
# ==============================================================================

ask_val() {
    local prompt="$1"
    local var_name="$2"
    local current_val="${!var_name}"
    
    if [ -z "$current_val" ]; then
        read -p "$prompt: " input
        eval $var_name="\$input"
    fi
}

echo "=== STARTING SYNC SETUP ==="

# 1. Check if Git is installed
if ! command -v git &> /dev/null; then
    echo "CRITICAL ERROR: Git is not installed on this server."
    read -p "Press enter to exit..."
    exit 1
fi

# 2. GATHER INFORMATION
ask_val "Enter the GitHub url" GIT_URL
ask_val "Enter your Overleaf Git URL" OVERLEAF_URL

BASENAME=$(basename "$GIT_URL")
FOLDER_NAME=${BASENAME%.git}
REPO_PATH="${DIRECTORY}/${FOLDER_NAME}"


# Get and check end date
ask_val "Enter automatic sync end date (year-month-day)" SYNC_END_STR

SYNC_END=$(date -d "$SYNC_END_STR" +%s 2>/dev/null)
if [ -z "$SYNC_END" ]; then
    echo "Error: Could not parse date."
    read -p "Press enter to exit..."
    exit 1
fi

if [ ! "$SYNC_END" -gt $(date +%s) ]; then
    echo "'$SYNC_END_STR' is in the past choose a date in the future."
    read -p "Press enter to exit..."
    exit 1
fi


# Clone repository
git clone "$GIT_URL" "$REPO_PATH"

# Check that clone worked
if [ ! -d "$REPO_PATH" ]; then
    echo "Error: Clone failed or directory mismatch."
    read -p "Press enter to exit..."
    exit 1
fi


PROJECT_NAME=$(basename "$REPO_PATH" | tr ' ' '_')

SYNC_SCRIPT_NAME="sync_${PROJECT_NAME}.sh"

RUN_SCRIPT_NAME="run.sh"

# 2. VALIDATE ENVIRONMENT
echo "--> Checking repository..."
echo $REPO_PATH
if [ ! -d "$REPO_PATH/.git" ]; then
    echo "Error: $REPO_PATH is not a valid git repository."
    echo "Please clone your repo first or check the path."
    read -p "Press Enter to exit..."
    exit 1
fi

cd "$REPO_PATH" || exit

# 3. CONFIGURE REMOTES
echo "--> Configuring Git Remotes..."

# Check/Add Overleaf Remote
if git remote | grep -q "^overleaf$"; then
    echo "    Remote 'overleaf' already exists. Updating URL..."
    git remote set-url overleaf "$OVERLEAF_URL"
else
    echo "    Adding remote 'overleaf'..."
    git remote add overleaf "$OVERLEAF_URL"
fi

# 4. CONFIGURE CREDENTIALS (Crucial for automation)
echo "--> Configuring Credential Helper..."
git config credential.helper store
echo "    Credential helper set to 'store'. (You must run a manual pull once to save password!)"

# 5. DETECT BRANCH NAMES
BRANCH_GITHUB=$(git rev-parse --abbrev-ref HEAD)
BRANCH_OVERLEAF="master" # Overleaf is almost always master

# ==============================================================================
# GENERATE THE SYNC SCRIPT
# ==============================================================================
echo "Generating $SYNC_SCRIPT_NAME..."





# We use cat <<EOF to write the file. We escape \$ variables we want 
# to evaluate at runtime, and keep normal $ variables for generation time.

cat <<EOF > "../$SYNC_SCRIPT_NAME"
#!/bin/bash

# ================= CONFIGURATION =================
# 1. Your local repo folder
REPO_DIR="$REPO_PATH"

# 2. Settings
REMOTE_OVERLEAF="overleaf"
REMOTE_GITHUB="origin"
BRANCH_OVERLEAF="master"  # Overleaf is usually master
BRANCH_GITHUB="main"      # GitHub is usually main (check via 'git branch')
LOG_FILE="$(realpath ..)/debug_log.txt"
# =================================================

# --- SETUP DEBUGGING ---
# Save all output to a log file AND print to screen
exec >> "\$LOG_FILE" 2>&1

echo "=== STARTING SYNC: \$(date) ==="

# 1. Try to move to the directory
cd "\$REPO_DIR" || { echo "CRITICAL ERROR: Could not find folder '\$REPO_DIR'. Check the path!"; exit 1; }


# 2. Fetch Overleaf
#git fetch \$REMOTE_OVERLEAF --verbose


# 3. Attempt Pull (and capture specific error)
if git pull \$REMOTE_OVERLEAF \$BRANCH_OVERLEAF --allow-unrelated-histories --no-edit; then
    echo "Pull successful."
else
    # Force resolve using 'theirs' (Overleaf)
    git checkout --theirs .
    git add .
    # Only commit if there are actually staged changes
    if ! git diff --cached --quiet; then
        git commit -m "DEBUG: Force resolve conflicts from Overleaf"
    fi
fi

# 4. Attempt Push
git push \$REMOTE_GITHUB HEAD:\$BRANCH_GITHUB --verbose
echo "=== Sucsessful SYNC: \$(date) ==="
echo ""
EOF


echo " Sync script created sucsessfully at '$(realpath ..)/$SYNC_SCRIPT_NAME'"

RUN_SCRIPT_PATH="$(realpath ..)/$RUN_SCRIPT_NAME"



# Add the run script to the startup folder
WIN_USER=$(whoami) 

# Path to Windows Startup Folder (Standard Windows Path)
STARTUP_DIR="/c/Users/$WIN_USER/AppData/Roaming/Microsoft/Windows/Start Menu/Programs/Startup"
BAT_FILENAME="Overleaf_${SYNC_SCRIPT_NAME}.bat"

BAT_FILE_PATH="$STARTUP_DIR/$BAT_FILENAME"



# Write automatic run script

cat <<EOF > "$RUN_SCRIPT_PATH"
#!/bin/bash

# === CONFIGURATION ===

SCRIPT_TO_RUN="$(realpath ..)/$SYNC_SCRIPT_NAME" 
LOG_FILE="$(realpath ..)/debug_log.txt"
INTERVAL=300 # 300 seconds = 5 minutes
BAT_FILE_PATH="$BAT_FILE_PATH"
SYNC_END="$SYNC_END"

# =====================

# --- PART 1: WORKER MODE ---
# If the script is called with "--worker", it enters the background loop.
if [ "\$1" == "--worker" ]; then
    exec >> "\$LOG_FILE" 2>&1
    
    echo "--- Background Worker Started (PID: \$\$) ---"
    
    while [ \$(date +%s) -lt \$SYNC_END ]; do 
        echo "[Heartbeat] Checking..."
        bash "\$SCRIPT_TO_RUN"
        sleep \$INTERVAL 
    done

    if [ -f "\$BAT_FILE_PATH" ]; then
        rm "\$BAT_FILE_PATH"
    fi

    exit 0
fi

# --- PART 2: LAUNCHER MODE ---
# If we are here, the user just clicked the file. We need to start the background job.

CURRENT_SCRIPT_PATH="\$(realpath "\$0")"

echo "Launching background worker..."

# We tell Windows to run THIS script again, but hidden, and with the "--worker" flag.
powershell -Command "Start-Process 'C:\Program Files\Git\bin\bash.exe' -ArgumentList \"'\$CURRENT_SCRIPT_PATH' --worker\" -WindowStyle Hidden"

exit 0

EOF


echo "Created run script at $RUN_SCRIPT_PATH"



if [ ! -f "$RUN_SCRIPT_PATH" ]; then
    echo "Error: Could not find $TARGET_SCRIPT in this folder."
    read -p "Press Enter to exit..."
    exit 1
fi

cat <<EOF > "$BAT_FILE_PATH"
@echo off
:: Auto-generated launcher for Overleaf Sync
"C:\Program Files\Git\bin\bash.exe" -c "'$RUN_SCRIPT_PATH'"
EOF


# Start the run script service
bash "$RUN_SCRIPT_PATH" 


echo "Success! All done!"
read -p "Press Enter to exit..."