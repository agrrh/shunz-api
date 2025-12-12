#!/bin/bash
# shunz.sh - Simple ZIP extraction API

# DEBUG
# set -x

TEMP_DIR_PATTERN=${TEMP_DIR_PATTERN:-/tmp/tmp.shunz_XXXXXX}
MAX_REQUEST_SIZE=${MAX_REQUEST_SIZE:-10485760}
MAX_FILE_SIZE_FOR_DATA=${MAX_FILE_SIZE_FOR_DATA:-1048576}

TEMP_DIR=$(mktemp -d ${TEMP_DIR_PATTERN})

trap 'rm -rf $TEMP_DIR' EXIT

cd "${TEMP_DIR}" || exit

# Read HTTP request
read -r first_line
first_line="${first_line%$'\r'}"
method="${first_line%% *}"
path="${first_line#* }"
path="${path%% *}"

# DEBUG
# echo "method ${method}" 1>&2
# echo "path ${path}" 1>&2

function response_error() {
  code="${1}"
  error="${2}"

  printf "HTTP/1.1 %s\r\nContent-Type: application/json\r\n\r\n" "${code}"
  printf '{"success":false,"errors":["%s"],"files":[]}' "$error"
}

# Check method and path
if [[ "$method" != "POST" && "$method" != "OPTIONS" ]]; then
  if [[ "$path" != "/unzip" ]]; then
    response_error "404 Not Found" "Unknown request path"
    exit 0
  fi

  response_error "404 Not Found" "Unknown request method"
  exit 0
fi

# Read headers until empty line
while IFS= read -r line; do
    line="${line%$'\r'}"
    [[ -z "$line" ]] && break

    case "$line" in
        Content-Length:*)
            content_length="${line#Content-Length: }"
            ;;
        X-Password:*)
            password="${line#X-Password: }"
            ;;
    esac
done

# DEBUG
# echo "content_length ${content_length}" 1>&2
# echo "password ${password}" 1>&2

# Check if we have content
if [[ "${content_length}" -eq 0 ]]; then
  response_error "400 Bad Request" "No data received"
  exit 0
fi

# Check size
if [[ "${content_length}" -gt "${MAX_REQUEST_SIZE}" ]]; then
    response_error "413 Payload Too Large" "Payload bigger than ${MAX_REQUEST_SIZE} bytes"
    exit 0
fi

# Read the body
dd bs=1 count=${content_length} 2>/dev/null | munpack -f -q > ./munpack.log
mv *.zip ./archive.zip  # expecting 1 archive only

# Extract
if [[ -z "${password}" ]]; then
  unzip -qq archive.zip -d extract/
  extract_check=$?

  # DEBUG
  # echo "extract_check ${extract_check}" 1>&2

  if [[ ${extract_check} -eq 5 ]]; then
    response_error "401 Authorization Required" "Archive seems password-protected, add X-Password header"
    exit 0
  fi
else
  unzip -qq -P"${password}" archive.zip -d extract/
  extract_check=$?

  # DEBUG
  # echo "extract_check ${extract_check}" 1>&2

  if [[ ${extract_check} -eq 82 ]]; then
    response_error "401 Authorization Required" "Wrong password"
    exit 0
  fi
fi

if [[ ${extract_check} -ne 1 ]]; then
  response_error "422 Unprocessable Content" "Invalid or malformed archive"
  exit 0
fi

# Encode files
json_files=""
for file in $(find extract/ -type f); do
  path=$(echo -n ${file} | sed 's|^extract/||g')
  name="$(basename ${file})"
  size="$(stat --format '%s' ${file})"

  if [[ ${size} -le ${MAX_FILE_SIZE_FOR_DATA} ]]; then
    data=$(base64 -w0 ${file})
  else
    data="SKIPPED: file too large"
  fi

  json_files="${json_files},{\"path\": \"${path}\", \"name\": \"${name}\", \"size\": ${size}, \"base64\": \"${data}\"}"
done

json_files="${json_files:1}"

# Send response
printf "HTTP/1.1 200 OK\r\n\r\n"
printf '{"success":true,"errors":[],"files":[%s]}' "${json_files}"

exit 0
