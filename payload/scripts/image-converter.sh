#!/usr/bin/env bash

# ── Dracula Palette (ANSI) ─────────────────────────
DR_BG="\e[48;2;40;42;54m"
DR_FG="\e[38;2;248;248;242m"
DR_COMMENT="\e[38;2;98;114;164m"
DR_PURPLE="\e[38;2;189;147;249m"
DR_PINK="\e[38;2;255;121;198m"
DR_CYAN="\e[38;2;139;233;253m"
DR_GREEN="\e[38;2;80;250;123m"
DR_YELLOW="\e[38;2;241;250;140m"
DR_ORANGE="\e[38;2;255;184;108m"
DR_RED="\e[38;2;255;85;85m"
DR_RESET="\e[0m"
DR_BOLD="\e[1m"

# ── Status Icons ───────────────────────────────────
ICON_OK="${DR_GREEN}[  OK  ]${DR_RESET}"
ICON_FAIL="${DR_RED}[FAILED]${DR_RESET}"
ICON_CONV="${DR_CYAN}[CONV..]${DR_RESET}"
ICON_DUP="${DR_ORANGE}[ DUP  ]${DR_RESET}"
ICON_SKIP="${DR_COMMENT}[ SKIP ]${DR_RESET}"

# ── Internal State ─────────────────────────────────
START_TIME=$(date +%s)
declare -A TYPE_STATS
TOTAL_OLD_BYTES=0
TOTAL_NEW_BYTES=0
CONVERTED=0
FAILED=0
DUPLICATES=0
SKIPPED=0
BANNER_HEIGHT=10

# ── Terminal Management ────────────────────────────
update_dimensions() {
    TERM_ROWS=$(tput lines)
    TERM_COLS=$(tput cols)
    # Set scrolling region: 
    # Starts after banner (BANNER_HEIGHT + 1)
    # Ends before progress bar (TERM_ROWS - 1)
    if [[ $TERM_ROWS -gt $((BANNER_HEIGHT + 5)) ]]; then
        printf "\e[$((BANNER_HEIGHT + 1));$((TERM_ROWS - 1))r"
        # Only move the cursor to the scrolling region if we are in the processing phase
        if [[ "$PROCESSING_PHASE" == "true" ]]; then
            printf "\e[$((BANNER_HEIGHT + 1));0H"
        fi
    fi
}

cleanup() {
    printf "\e[r" # Reset scrolling region
    rows=$(tput lines)
    printf "\e[${rows};0H\e[K" # Clear bottom bar
    tput cnorm # Show cursor
}

trap 'update_dimensions' SIGWINCH
trap 'cleanup; exit' SIGINT SIGTERM EXIT

tput civis # Hide cursor

# ── UI Helpers ─────────────────────────────────────
banner() {
    clear
    # BANNER_HEIGHT is 10 lines
    echo -e "${DR_PURPLE}" # Line 1
    cat << "EOF"           # Lines 2-6
    ▄▄▄· ▄▄▄▄▄      • ▄▌▄▄▄ . ▄▄· 
   ▐█ ▀█ •██  ▪     █▌▐█▀▄.▀·▐█ ▌▪
   ▄█▀▀█  ▐█.▪ ▄█▀▄ ▐█▐▐▌▐▀▀▪▄██ ▄▄
  ▐█ ▪▐▌  ▐█▌·▐█▌.▐▌██▐█▌▐█▄▄▌▐███▌
   ▀  ▀   ▀▀▀  ▀█▄▀▪▀▀ █▪ ▀▀▀ ·▀▀▀ 
EOF
    echo -e "  ${DR_PINK}${DR_BOLD}ATOMIC IMAGE CONVERTER${DR_RESET} ${DR_COMMENT}· Dracula Edition${DR_RESET}" # Line 7
    echo -e "  ${DR_COMMENT}Premium Lossless Standardization Tool${DR_RESET}" # Line 8
    echo "" # Line 9
    echo "" # Line 10 (Total 10 lines)
}

section() {
    echo -e "${DR_PINK}${DR_BOLD}${2:-""}  ${1}${DR_RESET}"
}

get_path() {
    local prompt_text="$1"
    local default_val="$2"
    local result=""
    echo -ne "  ${DR_CYAN}${prompt_text}${DR_RESET} " >&2
    read -e -i "$default_val" result
    echo "$result"
}

format_size() {
    local bytes=$1
    local abs_bytes=${bytes#-}
    local sign=""
    [[ $bytes == -* ]] && sign="-"
    
    if [[ $abs_bytes -lt 1024 ]]; then
        echo "${sign}${abs_bytes}B"
    elif [[ $abs_bytes -lt 1048576 ]]; then
        echo "${sign}$(awk "BEGIN {printf \"%.2f\", $abs_bytes/1024}")KB"
    else
        echo "${sign}$(awk "BEGIN {printf \"%.2f\", $abs_bytes/1048576}")MB"
    fi
}

# ── Start ──────────────────────────────────────────
banner

# ── 1. Source ──────────────────────────────────────
section "Source Configuration" "󰉖"
SOURCE_DIR=$(get_path "Enter Source Directory:" "$(pwd)")
SOURCE_DIR="${SOURCE_DIR/#\~/$HOME}"
[[ ! -d "$SOURCE_DIR" ]] && { echo -e "  ${DR_RED}Error: Dir not found.${DR_RESET}"; exit 1; }
cd "$SOURCE_DIR" || exit 1
echo ""

# ── 2. Output ──────────────────────────────────────
section "Output Configuration" "󰋊"
OUTPUT_MODE=$(gum choose --cursor.foreground "#bd93f9" "󰉖  Save to a new directory" "󰛔  Overwrite originals in-place")
OVERWRITE_MODE=false
[[ "$OUTPUT_MODE" == *"Overwrite"* ]] && OVERWRITE_MODE=true

if [[ "$OVERWRITE_MODE" == false ]]; then
    DEFAULT_DEST="$HOME/Pictures/$(basename "$SOURCE_DIR")_lossless"
    DEST_DIR=$(get_path "Enter Destination Directory:" "$DEFAULT_DEST")
    DEST_DIR="${DEST_DIR/#\~/$HOME}"
    KEEP_ORIGINALS=true
    gum confirm --prompt.foreground "#bd93f9" "Delete originals after conversion?" && KEEP_ORIGINALS=false
else
    DEST_DIR="$SOURCE_DIR"
    KEEP_ORIGINALS=false
fi
echo ""

# ── 3. Options ─────────────────────────────────────
section "Process Options" "󰒓"
INCLUDE_GIF=false
gum confirm "Include .gif files?" && INCLUDE_GIF=true

RENAME_FILES=false
PROMPT_RENAME=false
if gum confirm "Sanitize filenames?"; then
    RENAME_FILES=true
    gum confirm "Prompt for custom names on long files (> 15 chars)?" && PROMPT_RENAME=true
fi
echo ""

# ── 4. Discovery & Preparation ─────────────────────
section "Preparation" "󰒓"
FIND_ARGS=( -type f \( -iname '*.webp' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' )
[[ "$INCLUDE_GIF" == true ]] && FIND_ARGS+=( -o -iname '*.gif' )
FIND_ARGS+=( \) )

mapfile -d '' FILES < <(find . "${FIND_ARGS[@]}" -print0 | sort -z)
TOTAL_FILES=${#FILES[@]}

if [[ $TOTAL_FILES -eq 0 ]]; then
    echo -e "  ${DR_YELLOW}No images found.${DR_RESET}"; exit 0
fi

declare -a TARGET_PATHS
declare -a TARGET_NAMES
declare -A PATH_COLLISIONS

echo -e "  ${DR_CYAN}Analyzing files and resolving names...${DR_RESET}"

for i in "${!FILES[@]}"; do
    file="${FILES[i]}"
    filename=$(basename "$file")
    base="${filename%.*}"
    rel_path="${file#./}"
    sub_dir=$(dirname "$rel_path")
    
    size=$(stat -c%s "$file")
    ((TOTAL_OLD_BYTES += size))

    if [[ "$RENAME_FILES" == true ]]; then
        t_base=$(printf '%s' "$base" | tr '[:upper:]' '[:lower:]' | tr ' _' '-' | tr -cd '[:alnum:]-' | sed -E 's/-{2,}/-/g' | sed -E 's/^-+|-+$//g')
        if [[ "$PROMPT_RENAME" == true && ${#t_base} -gt 30 ]]; then
            echo -e "  ${DR_YELLOW}Long name (${#t_base}ch):${DR_RESET} $t_base"
            new_name=$(gum input --placeholder "New name for: $filename" --value "$t_base" --prompt "  ▸ " --prompt.foreground "#bd93f9")
            t_base="${new_name:-$t_base}"
        fi
        t_name="${t_base:-converted}.png"
    else
        t_name="${base}.png"
    fi

    out_dir="$([[ "$OVERWRITE_MODE" == true ]] && echo "$SOURCE_DIR" || echo "$DEST_DIR")/$sub_dir"
    mkdir -p "$out_dir"
    t_path="$out_dir/$t_name"
    
    count=0
    orig_t_path="$t_path"
    orig_t_name="$t_name"
    while [[ -n "${PATH_COLLISIONS["$t_path"]}" || ( -f "$t_path" && ! "$file" -ef "$t_path" ) ]]; do
        ((count++))
        t_name="${orig_t_name%.*}-duplicate$count.png"
        t_path="$out_dir/$t_name"
        ((DUPLICATES++))
    done
    
    PATH_COLLISIONS["$t_path"]=1
    TARGET_PATHS[$i]="$t_path"
    TARGET_NAMES[$i]="$t_name"
done

echo -e "  ${DR_CYAN}󰄬  Preparation complete: ${DR_BOLD}${TOTAL_FILES}${DR_RESET} images (${DR_YELLOW}$(format_size $TOTAL_OLD_BYTES)${DR_RESET})."
echo ""
gum confirm "󰁨  Execute conversion?" || exit 0

# ── 5. Processing Phase Setup ──────────────────────
PROCESSING_PHASE="true"
banner
update_dimensions

current=0
# Calculate widths
if [[ $TERM_COLS -gt 110 ]]; then T_WIDTH=110; else T_WIDTH=$TERM_COLS; fi
[[ $T_WIDTH -lt 80 ]] && T_WIDTH=80

COL_STATUS=10
COL_ARROW=3
COL_EXT=6
COL_TYPE=8
COL_TIME=9
REMAINING=$(( T_WIDTH - COL_STATUS - COL_ARROW - COL_EXT - COL_TYPE - COL_TIME - 10 ))
COL_FILE=$(( REMAINING / 2 ))

# Draw Header
printf "  ${DR_PURPLE}${DR_BOLD}%-${COL_STATUS}s %-${COL_FILE}s %-${COL_ARROW}s %-${COL_FILE}s %-${COL_EXT}s %-${COL_TYPE}s %-${COL_TIME}s${DR_RESET}\n" \
    "STATUS" "ORIGINAL" "" "TARGET" "EXT" "TYPE" "TIME"
echo -e "  ${DR_COMMENT}$(printf '%.0s─' $(seq 1 $((T_WIDTH-4))))${DR_RESET}"

trunc() {
    local str="$1"
    local max="$2"
    if [[ ${#str} -gt $max ]]; then
        echo "${str:0:$((max-3))}..."
    else
        printf "%-${max}s" "$str"
    fi
}

for i in "${!FILES[@]}"; do
    ((current++))
    item_start=$(date +%s%3N)
    
    file="${FILES[i]}"
    target_path="${TARGET_PATHS[i]}"
    target_name="${TARGET_NAMES[i]}"
    
    filename=$(basename "$file")
    ext="${filename##*.}"
    ext_lower=$(echo "$ext" | tr '[:upper:]' '[:lower:]' | sed 's/jpeg/jpg/')
    ((TYPE_STATS["$ext_lower"]++))

    img_type=$(identify -format "%m" "$file" 2>/dev/null | head -n1 || echo "${ext_lower^^}")
    img_type="${img_type:0:6}"

    # Execution
    FINAL_ICON="$ICON_OK"
    [[ "$target_name" == *"-duplicate"* ]] && FINAL_ICON="$ICON_DUP"
    
    if [[ "$file" -ef "$target_path" && "$img_type" == "PNG" ]]; then
        FINAL_ICON="$ICON_SKIP"
        ((SKIPPED++))
        TOTAL_NEW_BYTES=$(( TOTAL_NEW_BYTES + $(stat -c%s "$file") ))
    else
        if magick "$file" "$target_path" 2>/dev/null; then
            ((CONVERTED++))
            TOTAL_NEW_BYTES=$(( TOTAL_NEW_BYTES + $(stat -c%s "$target_path") ))
            [[ "$KEEP_ORIGINALS" == false && ! "$file" -ef "$target_path" ]] && rm -f "$file"
        else
            ((FAILED++))
            FINAL_ICON="$ICON_FAIL"
        fi
    fi

    item_end=$(date +%s%3N)
    item_dur=$(( item_end - item_start ))

    # Print Row (Will stay inside lines 11 to TERM_ROWS-1)
    printf "  %b %-${COL_FILE}s ${DR_PINK}󰁔 ${DR_FG}%-${COL_FILE}s ${DR_COMMENT}.%-4s %-7s %6dms${DR_RESET}\n" \
        "$FINAL_ICON" "$(trunc "$filename" $COL_FILE)" "$(trunc "$target_name" $COL_FILE)" "${ext_lower:0:4}" "$img_type" "$item_dur"

    # Global Progress Bar (Fixed on very last line)
    pct=$(( current * 100 / TOTAL_FILES ))
    bar_w=$(( TERM_COLS - 25 ))
    [[ $bar_w -lt 20 ]] && bar_w=20
    fill=$(( current * bar_w / TOTAL_FILES ))
    empty=$(( bar_w - fill ))
    bar_f=""; [[ $fill -gt 0 ]] && bar_f=$(printf '█%.0s' $(seq 1 $fill))
    bar_e=""; [[ $empty -gt 0 ]] && bar_e=$(printf '░%.0s' $(seq 1 $empty))
    
    printf "\e[s\e[${TERM_ROWS};0H\e[K  ${DR_COMMENT}Progress: ${DR_PURPLE}%s${DR_COMMENT}%s ${DR_CYAN}%3d%% ${DR_RESET}\e[u" "$bar_f" "$bar_e" "$pct"
done

# ── 6. Finalization ────────────────────────────────
PROCESSING_PHASE="false"
cleanup

echo ""
END_TIME=$(date +%s)
DURATION=$(( END_TIME - START_TIME ))
SIZE_DIFF=$(( TOTAL_NEW_BYTES - TOTAL_OLD_BYTES ))
PCT_CHANGE=$(awk -v old="$TOTAL_OLD_BYTES" -v diff="$SIZE_DIFF" 'BEGIN { if (old > 0) printf "%.2f", (diff / old) * 100; else printf "0.00" }')

section "Final Analysis" "󰒔"
(
    echo -e "${DR_BOLD}Time & Volume${DR_RESET}"
    echo "  Duration         : ${DURATION}s"
    echo "  Total Processed  : $TOTAL_FILES images"
    echo "  Summary          : $CONVERTED OK / $SKIPPED Skipped / $FAILED Fail"
    echo "  Duplicates       : $DUPLICATES (Auto-Resolved)"
    echo ""
    echo -e "${DR_BOLD}Disk Impact${DR_RESET}"
    echo "  Previous Size    : $(format_size $TOTAL_OLD_BYTES)"
    echo "  Current Size     : $(format_size $TOTAL_NEW_BYTES)"
    echo "  Net Change       : $(format_size $SIZE_DIFF) (${PCT_CHANGE}%)"
    echo ""
    echo -e "${DR_BOLD}Original Formats${DR_RESET}"
    for t in "${!TYPE_STATS[@]}"; do printf "  %-16s : %s\n" ".$t" "${TYPE_STATS[$t]}"; done
) | gum style --foreground "#f8f8f2" --border rounded --border-foreground "#bd93f9" --padding "0 2" --margin "1 2"

echo -e "  ${DR_COMMENT}Process Finished · Optimized for Atomicity${DR_RESET}"
echo ""
