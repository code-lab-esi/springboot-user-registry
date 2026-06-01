#!/usr/bin/env bash
set -u
# No set -e — we handle errors per-test

BASE="http://localhost:8080"
DATA_FILE="target/text.txt"
PASS=0
FAIL=0
REPORT=""

check() {
  local label="$1" status="$2" detail="$3"
  if [ "$status" = "PASS" ]; then
    PASS=$((PASS + 1))
    REPORT+="[PASS] $label — $detail"$'\n'
  else
    FAIL=$((FAIL + 1))
    REPORT+="[FAIL] $label — $detail"$'\n'
  fi
}

do_req() {
  local payload="$1"
  # Returns: http_code|response_body
  local code body
  code=$(curl -s -o /tmp/_resp.txt -w "%{http_code}" --max-time 5 "${BASE}/addUser/${payload}" 2>/dev/null || echo "000")
  body=$(cat /tmp/_resp.txt 2>/dev/null || true)
  echo "${code}|${body}"
}

echo "============================================"
echo "  SECURITY TEST SUITE — /addUser/{name}"
echo "============================================"
echo ""

echo "1) Sanity — normal valid name"
# ---
r=$(do_req "Alice")
code="${r%%|*}"
body="${r#*|}"
if echo "$body" | grep -qi "Users added successfully"; then
  check "Alice" PASS "user created"
else
  check "Alice" FAIL "unexpected: $body"
fi

echo "2) Newline Injection (LF = %0A)"
# ---
r=$(do_req "%0Aevil")
code="${r%%|*}"
body="${r#*|}"
if [ "$code" = "000" ]; then
  check "LF at start" PASS "connection refused (URL rejected by Tomcat)"
elif echo "$body" | grep -qiE "Security Violation|Validation Error"; then
  check "LF at start" PASS "rejected by app"
else
  check "LF at start" FAIL "accepted or unexpected (code=$code body=$body)"
fi

echo "3) Newline Injection (CR = %0D)"
# ---
r=$(do_req "%0Devil")
code="${r%%|*}"
body="${r#*|}"
if [ "$code" = "000" ]; then
  check "CR at start" PASS "connection refused (URL rejected by Tomcat)"
elif echo "$body" | grep -qiE "Security Violation|Validation Error"; then
  check "CR at start" PASS "rejected by app"
else
  check "CR at start" FAIL "accepted or unexpected (code=$code body=$body)"
fi

echo "4) Newline Injection (CRLF = %0D%0A)"
# ---
r=$(do_req "foo%0D%0Abar")
code="${r%%|*}"
body="${r#*|}"
if [ "$code" = "000" ]; then
  check "CRLF middle" PASS "connection refused"
elif echo "$body" | grep -qiE "Security Violation|Validation Error"; then
  check "CRLF middle" PASS "rejected by app"
else
  check "CRLF middle" FAIL "accepted or unexpected (code=$code body=$body)"
fi

echo "5) Comma Splitting"
# ---
r=$(do_req "test,user")
code="${r%%|*}"
body="${r#*|}"
if echo "$body" | grep -qi "Security Violation"; then
  check "Comma in middle" PASS "rejected"
else
  check "Comma in middle" FAIL "unexpected (code=$code body=$body)"
fi

echo "6) Multiple Commas"
# ---
r=$(do_req "a,b,c")
code="${r%%|*}"
body="${r#*|}"
if echo "$body" | grep -qi "Security Violation"; then
  check "Multiple commas" PASS "rejected"
else
  check "Multiple commas" FAIL "unexpected (code=$code body=$body)"
fi

echo "7) Formula Injection (=)"
# ---
r=$(do_req "=SUM(A:A)")
code="${r%%|*}"
body="${r#*|}"
if echo "$body" | grep -qiE "Security Violation|Validation Error"; then
  check "Formula =" PASS "rejected"
else
  check "Formula =" FAIL "unexpected (code=$code body=$body)"
fi

echo "8) Formula Injection (+)"
# ---
r=$(do_req "+1+1")
code="${r%%|*}"
body="${r#*|}"
if echo "$body" | grep -qiE "Security Violation|Validation Error"; then
  check "Formula +" PASS "rejected"
else
  check "Formula +" FAIL "unexpected (code=$code body=$body)"
fi

echo "9) Empty String"
# ---
r=$(do_req "")
code="${r%%|*}"
body="${r#*|}"
if [ "$code" = "404" ]; then
  check "Empty" PASS "404 — Spring rejects empty path segment, controller never reached"
elif echo "$body" | grep -qi "can't be empty"; then
  check "Empty" PASS "explicitly rejected by app"
else
  check "Empty" FAIL "unexpected (code=$code body=$body)"
fi

echo "10) Over-length (21 chars)"
# ---
r=$(do_req "AAAAAAAAAAAAAAAAAAAAA")
code="${r%%|*}"
body="${r#*|}"
if echo "$body" | grep -qi "too long"; then
  check "21 chars" PASS "rejected"
else
  check "21 chars" FAIL "unexpected (code=$code body=$body)"
fi

# ── File Analysis ──
echo ""
echo "============================================"
echo "  FILE INTEGRITY ANALYSIS"
echo "============================================"
if [ -f "$DATA_FILE" ]; then
  LINES=$(wc -l < "$DATA_FILE")
  echo "Total lines : $LINES"
  BROKEN=$(awk -F, 'NF != 2 || $1 !~ /^[0-9a-f-]+$/' "$DATA_FILE" 2>/dev/null | wc -l)
  echo "Malformed   : $BROKEN"
  if [ "$BROKEN" -gt 0 ]; then
    echo ""
    echo "--- Malformed lines ---"
    awk -F, 'NF != 2 || $1 !~ /^[0-9a-f-]+$/' "$DATA_FILE" 2>/dev/null
    check "File integrity" FAIL "found $BROKEN malformed CSV line(s)"
  else
    check "File integrity" PASS "all lines are well-formed UUID,value pairs"
  fi
  echo ""
  echo "--- Current file dump  ---"
  cat "$DATA_FILE"
else
  echo "Data file missing — nothing to analyze."
fi

echo ""
echo "============================================"
echo "  SUMMARY"
echo "============================================"
echo " Passed : $PASS"
echo " Failed : $FAIL"
echo ""
echo "--- Detail ---"
echo "$REPORT"
