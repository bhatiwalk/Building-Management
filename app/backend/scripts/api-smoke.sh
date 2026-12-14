#!/usr/bin/env bash
# Quick check of every API group. Usage: BASE=http://127.0.0.1:4100 bash scripts/api-smoke.sh
set -u
BASE="${BASE:-http://127.0.0.1:4100}"
pass=0
fail=0

check() {
  local label="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then
    pass=$((pass + 1)); printf 'ok   %-38s %s\n' "$label" "$actual"
  else
    fail=$((fail + 1)); printf 'FAIL %-38s got %s want %s\n' "$label" "$actual" "$expected"
  fi
}

code() { curl -s -o /dev/null -w '%{http_code}' "$@"; }
body() { curl -s "$@"; }

TOKEN=$(body -X POST "$BASE/api/auth/admin/login" -H 'content-type: application/json' \
  -d '{"email":"admin@sadguru.local","password":"Admin@123"}' | node -e 'let d="";process.stdin.on("data",c=>d+=c).on("end",()=>{try{console.log(JSON.parse(d).token||"")}catch{console.log("")}})')
[ -n "$TOKEN" ] && echo "admin token: yes" || echo "admin token: NO"

AUTH=(-H "authorization: Bearer $TOKEN")
check "admin login (bad password)" 401 "$(code -X POST "$BASE/api/auth/admin/login" -H 'content-type: application/json' -d '{"email":"admin@sadguru.local","password":"nope"}')"
check "admin token refused on member app" 401 "$(code -X POST "$BASE/api/auth/tenant/login" -H 'content-type: application/json' -d '{"email":"admin@sadguru.local","password":"Admin@123"}')"

check "GET /api/admin/summary" 200 "$(code "$BASE/api/admin/summary" "${AUTH[@]}")"
check "GET /api/admin/options" 200 "$(code "$BASE/api/admin/options" "${AUTH[@]}")"
check "GET /api/admin/flats" 200 "$(code "$BASE/api/admin/flats" "${AUTH[@]}")"
check "GET /api/admin/tenants" 200 "$(code "$BASE/api/admin/tenants" "${AUTH[@]}")"
check "GET /api/admin/staff" 200 "$(code "$BASE/api/admin/staff" "${AUTH[@]}")"
check "GET /api/admin/owners" 200 "$(code "$BASE/api/admin/owners" "${AUTH[@]}")"
check "GET /api/admin/rent" 200 "$(code "$BASE/api/admin/rent" "${AUTH[@]}")"
check "GET /api/admin/complaints" 200 "$(code "$BASE/api/admin/complaints" "${AUTH[@]}")"
check "GET /api/admin/notices" 200 "$(code "$BASE/api/admin/notices" "${AUTH[@]}")"
check "GET /api/admin/visitors" 200 "$(code "$BASE/api/admin/visitors" "${AUTH[@]}")"
check "GET /api/admin/tankers" 200 "$(code "$BASE/api/admin/tankers" "${AUTH[@]}")"
check "GET /api/admin/reports" 200 "$(code "$BASE/api/admin/reports?year=2026" "${AUTH[@]}")"
check "admin route without token" 401 "$(code "$BASE/api/admin/summary")"

# Flats CRUD
NEW_FLAT=$(body -X POST "$BASE/api/admin/flats" "${AUTH[@]}" -H 'content-type: application/json' \
  -d '{"flatNumber":"701","flatType":"3 BHK","status":"Vacant","monthlyRent":21000,"securityDeposit":40000}')
FLAT_ID=$(printf '%s' "$NEW_FLAT" | node -e 'let d="";process.stdin.on("data",c=>d+=c).on("end",()=>{try{console.log(JSON.parse(d).flat.id||"")}catch{console.log("")}})')
check "POST /api/admin/flats" 201 "$([ -n "$FLAT_ID" ] && echo 201 || echo 000)"
check "PUT /api/admin/flats/:id" 200 "$(code -X PUT "$BASE/api/admin/flats/$FLAT_ID" "${AUTH[@]}" -H 'content-type: application/json' -d '{"status":"Vacant","monthlyRent":22000}')"
check "duplicate flat number refused" 400 "$(code -X POST "$BASE/api/admin/flats" "${AUTH[@]}" -H 'content-type: application/json' -d '{"flatNumber":"701","flatType":"3 BHK"}')"

# Staff with caretaker login
STAFF=$(body -X POST "$BASE/api/admin/staff" "${AUTH[@]}" -H 'content-type: application/json' \
  -d '{"name":"Test Caretaker","role":"Cleaner","phone":"9000011122","monthlySalary":8000,"employmentType":"PartTime","email":"testcare@sadguru.local","password":"Care@1234"}')
STAFF_ID=$(printf '%s' "$STAFF" | node -e 'let d="";process.stdin.on("data",c=>d+=c).on("end",()=>{try{console.log(JSON.parse(d).staff.id||"")}catch{console.log("")}})')
check "POST /api/admin/staff (+login)" 201 "$([ -n "$STAFF_ID" ] && echo 201 || echo 000)"
check "new caretaker can log in" 200 "$(code -X POST "$BASE/api/auth/caretaker/login" -H 'content-type: application/json' -d '{"email":"testcare@sadguru.local","password":"Care@1234"}')"

CARE_TOKEN=$(body -X POST "$BASE/api/auth/caretaker/login" -H 'content-type: application/json' \
  -d '{"email":"caretaker@sadguru.local","password":"Care@123"}' | node -e 'let d="";process.stdin.on("data",c=>d+=c).on("end",()=>{try{console.log(JSON.parse(d).token||"")}catch{console.log("")}})')
check "GET /api/caretaker/summary" 200 "$(code "$BASE/api/caretaker/summary" -H "authorization: Bearer $CARE_TOKEN")"
check "GET /api/caretaker/visitors" 200 "$(code "$BASE/api/caretaker/visitors" -H "authorization: Bearer $CARE_TOKEN")"
check "POST /api/caretaker/visitors" 201 "$(code -X POST "$BASE/api/caretaker/visitors" -H "authorization: Bearer $CARE_TOKEN" -H 'content-type: application/json' -d '{"name":"Swiggy","phone":"9000000001","flatNumber":"303","purpose":"Delivery"}')"
check "POST /api/caretaker/tankers" 201 "$(code -X POST "$BASE/api/caretaker/tankers" -H "authorization: Bearer $CARE_TOKEN" -H 'content-type: application/json' -d '{"tankerSize":10000,"supplierName":"Jal Seva","amount":4500,"paymentStatus":"Paid"}')"
check "caretaker on admin route" 403 "$(code "$BASE/api/admin/summary" -H "authorization: Bearer $CARE_TOKEN")"

OWNER_TOKEN=$(body -X POST "$BASE/api/auth/owner/login" -H 'content-type: application/json' \
  -d '{"email":"owner@sadguru.local","password":"Owner@123"}' | node -e 'let d="";process.stdin.on("data",c=>d+=c).on("end",()=>{try{console.log(JSON.parse(d).token||"")}catch{console.log("")}})')
check "GET /api/owner/summary" 200 "$(code "$BASE/api/owner/summary" -H "authorization: Bearer $OWNER_TOKEN")"
check "GET /api/owner/rent" 200 "$(code "$BASE/api/owner/rent?year=2026" -H "authorization: Bearer $OWNER_TOKEN")"
check "GET /api/owner/flats" 200 "$(code "$BASE/api/owner/flats" -H "authorization: Bearer $OWNER_TOKEN")"

# Registration and approval
check "GET /api/public/flats" 200 "$(code "$BASE/api/public/flats")"
REG_EMAIL="newmember$(date +%s)@sadguru.local"
REG=$(body -X POST "$BASE/api/auth/register" -H 'content-type: application/json' \
  -d "{\"fullName\":\"New Member\",\"email\":\"$REG_EMAIL\",\"phone\":\"9876500011\",\"password\":\"Member@123\",\"flatNumber\":\"501\",\"members\":\"2\"}")
REG_ID=$(printf '%s' "$REG" | node -e 'let d="";process.stdin.on("data",c=>d+=c).on("end",()=>{try{console.log(JSON.parse(d).user.id||"")}catch{console.log("")}})')
check "POST /api/auth/register" 201 "$([ -n "$REG_ID" ] && echo 201 || echo 000)"
check "pending login refused" 401 "$(code -X POST "$BASE/api/auth/tenant/login" -H 'content-type: application/json' -d "{\"email\":\"$REG_EMAIL\",\"password\":\"Member@123\"}")"
check "approve member" 200 "$(code -X POST "$BASE/api/admin/tenants/$REG_ID/approve" "${AUTH[@]}")"
check "approved member can log in" 200 "$(code -X POST "$BASE/api/auth/tenant/login" -H 'content-type: application/json' -d "{\"email\":\"$REG_EMAIL\",\"password\":\"Member@123\"}")"

# Rent
check "POST /api/admin/rent/generate" 200 "$(code -X POST "$BASE/api/admin/rent/generate" "${AUTH[@]}" -H 'content-type: application/json' -d '{"period":"2026-01"}')"
RENT_ID=$(body "$BASE/api/admin/rent?period=2026-01" "${AUTH[@]}" | node -e 'let d="";process.stdin.on("data",c=>d+=c).on("end",()=>{try{const p=JSON.parse(d).payments;console.log(p.length?p[0].id:"")}catch{console.log("")}})')
check "PUT rent marked paid" 200 "$(code -X PUT "$BASE/api/admin/rent/$RENT_ID" "${AUTH[@]}" -H 'content-type: application/json' -d '{"status":"Paid","method":"UPI"}')"

# Clean up the test rows
check "DELETE test staff" 200 "$(code -X DELETE "$BASE/api/admin/staff/$STAFF_ID" "${AUTH[@]}")"
check "DELETE test flat" 200 "$(code -X DELETE "$BASE/api/admin/flats/$FLAT_ID" "${AUTH[@]}")"
check "DELETE test member" 200 "$(code -X DELETE "$BASE/api/admin/tenants/$REG_ID" "${AUTH[@]}")"
check "DELETE test rent row" 200 "$(code -X DELETE "$BASE/api/admin/rent/$RENT_ID" "${AUTH[@]}")"

# Pages
check "GET /admin/" 200 "$(code "$BASE/admin/")"
check "GET /admin/panel.html" 200 "$(code "$BASE/admin/panel.html")"
check "GET /admin/assets/panel.js" 200 "$(code "$BASE/admin/assets/panel.js")"
check "GET / (member app)" 200 "$(code "$BASE/")"

echo
echo "passed: $pass   failed: $fail"
[ "$fail" -eq 0 ]
