#!/usr/bin/env bash

set -eou pipefail

# Constants
readonly TOTAL_SECONDS_IN_DAY=86400
readonly DEFAULT_TRANSITION_DURATION="5.0"
readonly GENERIC_LOCATION_STRING="__LOCATION__"


# Usage intructions and exit with an error code.
usage() {
    # Send all usage text to stderr
    exec >&2
    echo "Error: Invalid arguments."
    echo ""
    echo "Usage (generates one file, prints to stdout):"
    echo "  $0 --type=timed <THEME> <DIR> [DURATION] > /path/to/timed.xml"
    echo "  $0 --type=properties <THEME> > /path/to/properties.xml"
    echo ""
    echo "Usage (generates one file, writes directly):"
    echo "  $0 --type=timed <THEME> <DIR> [DURATION] --output /path/to/timed.xml"
    echo "  $0 --type=properties <THEME> --output /path/to/properties.xml"
    echo ""
    echo "Usage (generates both files in the current directory):"
    echo "  $0 --type=all <THEME> <DIR> [DURATION]"
    exit 1
}

# Escapes special characters in a string for safe XML inclusion.
xml_escape() {
    sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g; s/"/\&quot;/g; s/'"'"'/\&#39;/g' <<< "$1"
}

# Generates the timed XML with transitions from an image directory.
generate_timed_xml() {
    if [[ $# -ne 2 && $# -ne 3 ]]; then
        echo "Error (timed): THEME_NAME and IMAGE_DIR are required." >&2
        usage
    fi
    
    local THEME_NAME="$1"
    local IMAGE_DIR="$2"
    local TRANSITION_DURATION="${3:-$DEFAULT_TRANSITION_DURATION}"

    if [[ ! -d "$IMAGE_DIR" ]]; then
        echo "Error: directory'$IMAGE_DIR' does not exist." >&2
        exit 1
    fi

    declare -a image_files
    readarray -t image_files < <(find "$IMAGE_DIR" -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \) | sort)
    local num_images=${#image_files[@]}

    if [[ $num_images -eq 0 ]]; then
        echo "Error: No images found in '$IMAGE_DIR'." >&2
        exit 1
    fi

    local total_transition_time=$(awk -v n="$num_images" -v t="$TRANSITION_DURATION" 'BEGIN { print n * t }')
    local static_duration=$(awk -v total_sec="$TOTAL_SECONDS_IN_DAY" -v trans_time="$total_transition_time" -v n="$num_images" 'BEGIN { print (total_sec - trans_time) / n }')
    local is_duration_invalid=$(awk -v s="$static_duration" 'BEGIN { print (s <= 0) }')

    if [[ "$is_duration_invalid" -eq 1 ]]; then
        echo "Error: Transition duration is too long for $num_images images." >&2
        exit 1
    fi

    {
        echo "<background>"
        echo "  <starttime>"
        echo "    <year>2020</year><month>01</month><day>01</day>"
        echo "    <hour>00</hour><minute>00</minute><second>00</second>"
        echo "  </starttime>"
        for (( i=0; i<$num_images; i++ )); do
            local next_index=$(( (i + 1) % num_images ))
            local img_from_name=$(basename "${image_files[$i]}")
            local img_to_name=$(basename "${image_files[$next_index]}")
            
            local path_from="${GENERIC_LOCATION_STRING}/backgrounds/gnome/${THEME_NAME}-timed/$(xml_escape "$img_from_name")"
            local path_to="${GENERIC_LOCATION_STRING}/backgrounds/gnome/${THEME_NAME}-timed/$(xml_escape "$img_to_name")"

            printf "  <static>\n    <file>%s</file>\n    <duration>%.1f</duration>\n  </static>\n" "$path_from" "$static_duration"
            printf "  <transition type=\"overlay\">\n    <duration>%.1f</duration>\n    <from>%s</from>\n    <to>%s</to>\n  </transition>\n" "$TRANSITION_DURATION" "$path_from" "$path_to"
        done
        echo "</background>"
    }
}

# Generates the properties XML to register 
generate_properties_xml() {
    if [[ $# -ne 1 ]]; then
        echo "Error (properties): THEME_NAME is required." >&2
        usage
    fi
    
    local THEME_NAME="$1"
    local THEME_NAME_ESCAPED=$(xml_escape "$THEME_NAME")
    local TIMED_XML_PATH="${GENERIC_LOCATION_STRING}/backgrounds/gnome/${THEME_NAME}-timed.xml"
    
    {
        echo "<?xml version=\"1.0\" encoding=\"UTF-8\"?>"
        echo "<!DOCTYPE wallpapers SYSTEM \"gnome-wp-list.dtd\">"
        echo "<wallpapers>"
        echo "  <wallpaper>"
        echo "    <name>${THEME_NAME_ESCAPED}</name>"
        echo "    <filename>$(xml_escape "$TIMED_XML_PATH")</filename>"
        echo "    <options>zoom</options>"
        echo "  </wallpaper>"
        echo "</wallpapers>"
    }
}

if [[ $# -eq 0 ]]; then
    usage
fi

# Parse arguments to find --output
OUTPUT_FILE=""
declare -a ARGS=()

while [[ $# -gt 0 ]]; do
    case "$1" in
        --output)
            if [[ -z "$2" ]]; then
                echo "Error: --output flag requires a file path." >&2
                usage
            fi
            OUTPUT_FILE="$2"
            shift 
            shift 
            ;;
        *)
            ARGS+=("$1") 
            shift 
            ;;
    esac
done

# Define the main function to capture output
run_main() {
    if [[ ${#ARGS[@]} -eq 0 ]]; then
        echo "Error: No --type argument provided." >&2
        usage
    fi

    local TYPE_ARG="${ARGS[0]}"
    local -a PARAMS=("${ARGS[@]:1}")

    case "$TYPE_ARG" in
        --type=timed)
            generate_timed_xml "${PARAMS[@]}"
            ;;
            
        --type=properties)
            generate_properties_xml "${PARAMS[@]}"
            ;;

        --type=all)
            if [[ -n "$OUTPUT_FILE" ]]; then
                echo "Warning: --output flag is ignored when using --type=all." >&2
            fi
            
            if [[ ${#PARAMS[@]} -ne 2 && ${#PARAMS[@]} -ne 3 ]]; then
                 echo "Error (--type=all): Requires <THEME>, <DIR>, and [DURATION]." >&2
                 usage
            fi

            local THEME_NAME="${PARAMS[0]}"
            local TIMED_FILE_OUTPUT="${THEME_NAME}-timed.xml"
            local PROPS_FILE_OUTPUT="${THEME_NAME}.xml"

            echo "Generating timed XML -> ${TIMED_FILE_OUTPUT}..." >&2
            generate_timed_xml "${PARAMS[@]}" > "$TIMED_FILE_OUTPUT"

            echo "Generating properties XML -> ${PROPS_FILE_OUTPUT}..." >&2
            generate_properties_xml "$THEME_NAME" > "$PROPS_FILE_OUTPUT"
            
            echo "Done." >&2
            ;;

        *)
            echo "Error: Unknown argument '$TYPE_ARG'." >&2
            usage
            ;;
    esac
}

# Execute and redirect output if --output was used
# Note: The --type=all case handles its own output, so this
# block will only run (and correctly redirect) for --type=timed and --type=properties.
if [[ -n "$OUTPUT_FILE" ]]; then
    run_main > "$OUTPUT_FILE"
else
    run_main
fi
