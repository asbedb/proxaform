#!/usr/bin/env bash
set -euo pipefail

LOG_DIR="logs/containers"
LOG_FILE="${LOG_DIR}/setup_$(date +%Y%m%d_%H%M%S).log"
ENV_FILE="secrets/.env"
STORAGE="${TEMPLATE_STORAGE:-local}"

mkdir -p "$LOG_DIR"
exec > >(tee -a "$LOG_FILE") 2>&1

read_env_var() {
  local key="$1"
  local file="$2"
  local line val

  line=$(grep -m 1 "^${key}=" "$file" || true)
  val="${line#*=}"
  val="${val%$'\r'}"
  val="${val#\"}"
  val="${val%\"}"
  val="${val#\'}"
  val="${val%\'}"
  printf '%s' "$val"
}

if [[ ! -f "$ENV_FILE" ]]; then
  echo "ERROR: Missing $ENV_FILE" >&2
  exit 1
fi

PROX_USERNAME=$(read_env_var "PROX_USERNAME" "$ENV_FILE")
PROX_TOKEN_ID=$(read_env_var "PROX_TOKEN_ID" "$ENV_FILE")
PROX_API_KEY=$(read_env_var "PROX_API_KEY" "$ENV_FILE")
PROX_IP=$(read_env_var "PROX_IP" "$ENV_FILE")
PROX_NODE_NAME=$(read_env_var "PROX_NODE_NAME" "$ENV_FILE")

for var in PROX_USERNAME PROX_TOKEN_ID PROX_API_KEY PROX_IP PROX_NODE_NAME; do
  if [[ -z "${!var}" ]]; then
    echo "ERROR: $var is not set in $ENV_FILE" >&2
    exit 1
  fi
done

echo "Proxaform is a free proxmox orchestration tool"
echo "Full source code available under MIT License on GitHub https://github.com/asbedb/proxaform"
echo "Contributions are welcome"
echo "=========================================="
echo "      Reviewing Proxmox Containers        "
echo "=========================================="

for cmd in curl jq; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "ERROR: $cmd is required but not installed." >&2
    exit 1
  fi
done

AUTH_HEADER="Authorization: PVEAPIToken=${PROX_USERNAME}!${PROX_TOKEN_ID}=${PROX_API_KEY}"
BASE_URL="https://${PROX_IP}:8006/api2/json/nodes/${PROX_NODE_NAME}"

echo "curl & jq detected - reviewing LXC templates on storage '${STORAGE}'..."

remote_json=$(curl -fsS -k -H "$AUTH_HEADER" "${BASE_URL}/aplinfo")
local_json=$(curl -fsS -k -H "$AUTH_HEADER" "${BASE_URL}/storage/${STORAGE}/content?content=vztmpl")

show_downloaded_menu() {
  local local_items
  mapfile -t local_items < <(
    printf '%s' "$local_json" \
      | jq -r '
          .data[]?
          | select(.content == "vztmpl" or (.volid // "" | contains(":vztmpl/")))
          | [
              (.volid // "" | sub("^[^:]+:vztmpl/"; "")),
              ((.size // 0) / 1048576 | floor | tostring + "MB"),
              (.volid // "")
            ]
          | @tsv
        ' \
      | sort -u
  )

  echo ""
  echo "=========================================="
  echo "   Downloaded LXC Templates (${STORAGE})"
  echo "=========================================="

  if ((${#local_items[@]} == 0)); then
    echo "No templates downloaded on '${STORAGE}'."
    return 0
  fi

  local i=1
  for row in "${local_items[@]}"; do
    IFS=$'\t' read -r name size volid <<<"$row"
    printf '%3d) %-45s %8s\n' "$i" "$name" "$size"
    ((i++))
  done
  echo ""
}

download_available_menu() {
  local catalog_json total_missing
  catalog_json=$(
    jq -cn \
      --argjson remote "$remote_json" \
      --argjson local "$local_json" '
      ([ $local.data[]?.volid // empty
         | sub("^[^:]+:vztmpl/"; "") ] | unique) as $installed
      | [ $remote.data[]?
          | select(.type == "lxc")
          | .template as $t
          | select(($installed | index($t)) | not)
          | (
              (.os // "")
              | ascii_downcase
              | if . != "" then .
                elif ($t | test("^alma"; "i")) then "almalinux"
                elif ($t | test("^rocky"; "i")) then "rockylinux"
                elif ($t | test("^ubuntu"; "i")) then "ubuntu"
                elif ($t | test("^debian"; "i")) then "debian"
                elif ($t | test("^alpine"; "i")) then "alpine"
                elif ($t | test("^fedora"; "i")) then "fedora"
                elif ($t | test("^centos"; "i")) then "centos"
                else "other"
                end
            ) as $raw_os
          | ($raw_os | gsub("linux$"; "")) as $cat
          | {
              category: (if $cat == "alma" or $raw_os == "almalinux" then "alma" else $cat end),
              template: $t
            }
        ]
    '
  )

  total_missing=$(printf '%s' "$catalog_json" | jq 'length')
  echo "Available to download: ${total_missing}"
  echo "------------------------------------------"

  if (( total_missing == 0 )); then
    echo "All available LXC templates are already downloaded."
    return 0
  fi

  local -a categories
  mapfile -t categories < <(
    printf '%s' "$catalog_json" \
      | jq -r '[.[].category] | unique | .[]'
  )

  echo "Select an OS category:"
  for i in "${!categories[@]}"; do
    local cat count
    cat="${categories[$i]}"
    count=$(printf '%s' "$catalog_json" | jq --arg c "$cat" '[.[] | select(.category == $c)] | length')
    printf '%3d) %-15s (%d available)\n' "$((i + 1))" "$cat" "$count"
  done
  echo "  a) all categories"
  echo "  b) back to main menu"

  local cat_choice
  read -r -p "Category choice: " cat_choice
  [[ "$cat_choice" =~ ^[bB]$ || -z "$cat_choice" ]] && return 0

  local -a filtered_templates
  local selected_label

  if [[ "$cat_choice" =~ ^[aA]$ ]]; then
    mapfile -t filtered_templates < <(printf '%s' "$catalog_json" | jq -r '.[].template' | sort -u)
    selected_label="all"
  else
    if ! [[ "$cat_choice" =~ ^[0-9]+$ ]] || (( cat_choice < 1 || cat_choice > ${#categories[@]} )); then
      echo "Invalid category selection." >&2
      return 1
    fi
    selected_label="${categories[$((cat_choice - 1))]}"
    mapfile -t filtered_templates < <(
      printf '%s' "$catalog_json" \
        | jq -r --arg c "$selected_label" '[.[] | select(.category == $c) | .template] | unique | .[]'
    )
  fi

  echo ""
  echo "Templates in '${selected_label}':"
  for i in "${!filtered_templates[@]}"; do
    printf '%3d) %s\n' "$((i + 1))" "${filtered_templates[$i]}"
  done

  echo ""
  local selection
  read -r -p "Enter numbers to download (space/comma separated, or 'b' to go back): " selection
  [[ "$selection" =~ ^[bB]$ || -z "$selection" ]] && return 0

  selection="${selection//,/ }"
  for idx in $selection; do
    if ! [[ "$idx" =~ ^[0-9]+$ ]] || (( idx < 1 || idx > ${#filtered_templates[@]} )); then
      echo "Skipping invalid selection: $idx" >&2
      continue
    fi

    local tmpl task_upid
    tmpl="${filtered_templates[$((idx - 1))]}"
    echo "Queueing download: ${tmpl} -> ${STORAGE}..."
    task_upid=$(
      curl -fsS -k -X POST -H "$AUTH_HEADER" \
        --data-urlencode "storage=${STORAGE}" \
        --data-urlencode "template=${tmpl}" \
        "${BASE_URL}/aplinfo" \
        | jq -r '.data'
    )
    echo "Started task: ${task_upid}"
  done

  # Refresh local template cache after queueing downloads
  local_json=$(curl -fsS -k -H "$AUTH_HEADER" "${BASE_URL}/storage/${STORAGE}/content?content=vztmpl")
}

while true; do
  local_count=$(printf '%s' "$local_json" | jq '[.data[]?.volid // empty] | unique | length')
  echo ""
  echo "Main Menu (storage: ${STORAGE}, downloaded: ${local_count})"
  echo "  1) Show downloaded LXC templates"
  echo "  2) Browse & download available LXC templates (by OS)"
  echo "  q) Quit"
  read -r -p "Choose an option: " main_choice

  case "${main_choice,,}" in
    1) show_downloaded_menu ;;
    2) download_available_menu ;;
    q|"") exit 0 ;;
    *) echo "Invalid option." >&2 ;;
  esac
done